local L = require("yuna_strings").speech
local Routine = require("yuna_catcoon_routine")
local Progress = require("yuna_catcoon_progress")
local Bond = require("yuna_catcoon_bond")
local FollowRoute = require("yuna_catcoon_follow_route")
local Companion = {}
local COLLAR = "yuna_catcoon_collar"
local PERSONALITIES = { "playful", "hunter", "affectionate", "collector" }
local HABIT_FLOOR = 6
local HABIT_CAP = 20
local GIFTS = { petals = true, pinecone = true, acorn = true, twiggy_nut = true, rocks = true }
-- The vanilla Catcoon hunts smallcreature targets. Keep the companion's
-- safety exclusions and use the same prey tag instead of prey or bird alone.
local PREY = { "smallcreature" }
local DO_NOT_HUNT = { "player", "catcoon", "monster", "hostile", "epic", "companion",
    "wall", "structure", "flight", "INLIMBO", "notarget", "invisible",
    "killer", "scarytoprey", "mosquito", "bird_mutant_rift" }
local MENU_HOLD_SECONDS = 30
local RETREAT_SPEED_KEY = "yuna_catcoon_retreat"
local RETREAT_SPEED_MULT = 2.0
local COMBAT_SPEED_KEY = "yuna_catcoon_combat"
local RECENT_DPS_WINDOW = 4
local SUPPORT_WINDOW = 3
local SUPPORT_RANGE = 8
local FIGHT_WINDOW = 4
local PARTICIPATION_WINDOW = 30
local PLAY_NO_TAGS = { "FX", "NOCLICK", "DECOR", "INLIMBO", "stump", "burnt", "notarget", "flight", "fire", "irreplaceable" }
local MONSTERMEAT_PLAY_COOLDOWN = 30
local BattleTarget, IsBossTarget, BossCanEngage, EvadeTarget, SyncRetreatSpeed, ClearMenuWait, MenuWaitOwner
local ClearCover
local ClearTravel, StepTravel, StartTravel, MoveTravel, SurfaceOrder, StartOpportunity
local IsLivingCompanion, AwardOwnerKill, AwardCompanionFullXP, AwardParticipants, EnsureWorldKillHook

local function GetOwner(cat)
    return cat._yuna_bond and cat._yuna_bond.owner
end

local function Profile(cat)
    local bond = cat._yuna_bond
    return bond and bond.collar
end

local function CombatMode(profile)
    if not profile then return nil end
    if profile.hunt then return "hunt" end
    if profile.mode == "support" then return "support" end
    return "peace"
end

local function CanHuntPrey(profile)
    return CombatMode(profile) == "hunt"
end

local function CanAssistOwner(profile)
    local mode = CombatMode(profile)
    return mode == "hunt" or mode == "support"
end

local function ComputePetHealth(pet)
    if not pet or not pet:IsValid() then return 0, 0 end
    if pet.prefab == "catcoon" then
        local health = pet.components and pet.components.health
        if pet._yuna_companion_death or not health or health:IsDead() then return 0, 0 end
        return math.clamp(math.ceil(health.currenthealth or 0), 0, 65535),
            math.clamp(math.ceil(health.maxhealth or 0), 0, 65535)
    end
    if pet.prefab == "catcoonden" then
        local bond = pet._yuna_bond
        if not bond or (pet._yuna_house and pet._yuna_house.spirit) then return 0, 0 end
        local max = Progress.MaxHealth(bond)
        local cur = max
        if bond.stored_hp ~= nil then
            cur = bond.stored_hp
            if bond.stored_at ~= nil then
                local elapsed = math.max(0, Routine.Now() - bond.stored_at)
                cur = cur + elapsed * (max / TUNING.TOTAL_DAY_TIME)
            end
        end
        cur = math.clamp(cur, 0, max)
        return math.clamp(math.ceil(cur), 0, 65535), math.clamp(math.ceil(max), 0, 65535)
    end
    return 0, 0
end

local function SyncOwnerCatcoonHealth(player, pet)
    if not player or not player._yuna_catcoon_hp or not player._yuna_catcoon_maxhp then return end
    local cur, max = 0, 0
    if not TheWorld:HasTag("cave") and pet and IsLivingCompanion(pet, player.userid) then
        cur, max = ComputePetHealth(pet)
    end
    if player._yuna_catcoon_hp:value() ~= cur then
        player._yuna_catcoon_hp:set(cur)
    end
    if player._yuna_catcoon_maxhp:value() ~= max then
        player._yuna_catcoon_maxhp:set(max)
    end
end

local function SyncOwnerHealthById(owner_id, fallback_pet)
    if not owner_id then return end
    local pet = TheWorld._yuna_companions and TheWorld._yuna_companions[owner_id]
    if pet == nil and fallback_pet ~= nil and GetOwner(fallback_pet) == owner_id then
        pet = fallback_pet
    end
    for _, player in ipairs(AllPlayers) do
        if player.userid == owner_id and Bond.IsYuna(player) then
            SyncOwnerCatcoonHealth(player, pet)
            break
        end
    end
end

Companion.SyncOwnerHealthById = SyncOwnerHealthById

local function SyncOwnerHealthByPet(cat)
    local owner_id = GetOwner(cat) or (cat and cat._yuna_last_owner_id)
    if not owner_id then return end
    if GetOwner(cat) == owner_id then cat._yuna_last_owner_id = owner_id end
    SyncOwnerHealthById(owner_id, cat)
end

local function IsDomesticHomeCreature(target)
    local home = target ~= nil and target.components and target.components.homeseeker
        and target.components.homeseeker.home or nil
    return home ~= nil and home:IsValid() and home:HasAnyTag("beebox", "playerowned")
end

local function IsPreyType(target)
    return target ~= nil and target:HasAnyTag(PREY) and not target:HasAnyTag(DO_NOT_HUNT)
        and not (target.components.follower and target.components.follower:GetLeader())
        and not IsDomesticHomeCreature(target)
end

local function IsPrey(target)
    return target and target:IsValid() and IsPreyType(target)
        and target.components.health and not target.components.health:IsDead()
end

local function NearbyOwner(cat)
    local id = GetOwner(cat)
    for _, player in ipairs(AllPlayers) do
        if player.userid == id and Bond.IsYuna(player) and cat:IsNear(player, 10) then return player end
    end
end

local function FindLivingOwner(cat)
    local id = GetOwner(cat)
    if not id then return nil end
    for _, player in ipairs(AllPlayers) do
        if player ~= nil and player:IsValid() and player.prefab == "yuna"
            and player.userid == id and not player:HasAnyTag("dead", "playerghost", "INLIMBO") then
            return player
        end
    end
end

local function NearOwnerOrHost(ent, owner, radius)
    if not (ent and owner and ent.IsNear) then return false end
    if ent:IsNear(owner, radius) then return true end
    local host = owner._projection and owner._projection.animal
    return host ~= nil and host:IsValid() and (ent == host or ent:IsNear(host, radius))
end

local function DecayHabits(record)
    local habits = record and record.habits
    if not habits then return end
    for _, key in ipairs(PERSONALITIES) do
        if (habits[key] or 0) > HABIT_CAP then
            habits[key] = HABIT_CAP
        end
    end
    local day = TheWorld.state.cycles
    if habits.day == nil then
        habits.day = day
        habits.today = habits.today or {}
        return
    end
    if day == habits.day then return end
    if day < habits.day then
        habits.day = day
        habits.today = {}
        return
    end
    local elapsed = day - habits.day
    local done = habits.today
    for _, key in ipairs(PERSONALITIES) do
        local value = habits[key] or 0
        if value > HABIT_FLOOR then
            local missed = (done and (done[key] or 0) > 0) and (elapsed - 1) or elapsed
            if missed > 0 then
                habits[key] = math.max(HABIT_FLOOR, value - missed)
            end
        end
    end
    habits.day = day
    habits.today = {}
end

local function Personality(record)
    local habits = record and record.habits
    if not habits then return "none" end
    DecayHabits(record)
    local best = habits.personality
    local score = habits[best] or (HABIT_FLOOR - 1)
    for _, key in ipairs(PERSONALITIES) do
        if (habits[key] or 0) > score then
            best, score = key, habits[key]
        end
    end
    habits.personality = best
    return best or "none"
end

local function Train(record, kind)
    record.habits = record.habits or {}
    DecayHabits(record)
    local habits = record.habits
    habits.today = habits.today or {}
    local limit = kind == "playful" and 2 or 1
    local count = habits.today[kind] or 0
    if count >= limit then return false end
    habits.today[kind] = count + 1
    habits[kind] = math.min(HABIT_CAP, (habits[kind] or 0) + 1)
    return true
end

function Companion.Activity(cat, player, record, kind)
    if kind == "fetch" then
        local first = Train(record, "playful")
        if first and Profile(cat) and GetOwner(cat) == player.userid
            and Personality(record) == "playful" and player.components.sanity then
            player.components.sanity:DoDelta(5)
        end
    elseif kind == "pet" or kind == "company" then
        Train(record, "affectionate")
    end
end

function Companion.IsGift(item)
    return item and GIFTS[item.prefab] == true
end

function Companion.GivenGift(cat, player, record)
    if record then Train(record, "collector") end
end

-- Use the game's filtered name on each client. The server only replicates
-- visibility here. A separate local child leaves the animal's own Label free.
local function UpdateLabel(cat)
    local label = cat._yuna_nameplate
    local text = cat._yuna_show_name:value() and cat:GetBasicDisplayName() or nil
    if not text or text == "" then
        if label then label.Label:Enable(false) end
        return
    end
    if not label then
        label = CreateEntity()
        label.entity:AddTransform()
        label.entity:AddLabel()
        label:AddTag("CLASSIFIED")
        label:AddTag("NOCLICK")
        label.persists = false
        label.entity:SetParent(cat.entity)
        label.Label:SetFont(DEFAULTFONT)
        label.Label:SetFontSize(23)
        label.Label:SetColour(1, .91, .72)
        label.Label:SetWorldOffset(0, 1.95, 0)
        label.Label:SetUIOffset(0, 8, 0)
        cat._yuna_nameplate = label
    end
    label.Label:SetText(text)
    label.Label:Enable(true)
end

local function QueueLabel(cat)
    -- Let named_replica finish both the name and its author before filtering.
    cat:DoTaskInTime(0, UpdateLabel)
end

function Companion.InitNameplate(cat)
    cat._yuna_show_name = net_bool(cat.GUID, "yuna_catcoon.showname", "yuna_showname_dirty")
    cat._yuna_owner_ent = net_entity(cat.GUID, "yuna_catcoon.owner")
    if not TheWorld.ismastersim then
        cat:ListenForEvent("yuna_showname_dirty", QueueLabel)
        cat:ListenForEvent("namedirty", QueueLabel)
        cat:ListenForEvent("authordirty", QueueLabel)
        QueueLabel(cat)
    end
end

local function SetVisible(cat, visible)
    cat._yuna_show_name:set(visible)
    if not TheNet:IsDedicated() then UpdateLabel(cat) end
end

local function UpdateVisibility(cat)
    local profile = Profile(cat)
    SetVisible(cat, profile ~= nil and profile.name ~= nil and profile.name ~= ""
        and not cat._yuna_pilot and not cat.components.health:IsDead())
end

local function FindOwnerPlayer(cat)
    local id = GetOwner(cat)
    if not id or not AllPlayers then return nil end
    for _, p in ipairs(AllPlayers) do
        if p ~= nil and p:IsValid() and p.userid == id then
            return p
        end
    end
end

local function SyncOwnerEntity(cat, owner_ent)
    if not (cat and cat._yuna_owner_ent) then return end
    local target = owner_ent ~= nil and owner_ent:IsValid() and owner_ent or nil
    if cat._yuna_owner_ent:value() ~= target then
        cat._yuna_owner_ent:set(target)
    end
end

local function RemoveAdornment(cat)
    cat:RemoveEventCallback("yuna_pilot_changed", UpdateVisibility)
    if cat._yuna_show_name then SetVisible(cat, false) end
    SyncOwnerEntity(cat, nil)
    cat:RemoveTag("yuna_collared")
end

function Companion.Refresh(cat)
    local bond, profile = cat._yuna_bond, Profile(cat)
    if bond and bond.owner then cat._yuna_last_owner_id = bond.owner end
    -- Resume an interrupted trip if the companion was saved outside.
    if not cat._yuna_den_home and (bond and bond.retreating or profile and profile.order == "home") then
        cat.components.follower:StopFollowing()
        cat._yuna_homebound = true
    end
    if not profile then
        if cat._yuna_collar_awake then
            cat._yuna_collar_awake = nil
            cat.entity:SetCanSleep(true)
        end
        RemoveAdornment(cat)
        SyncRetreatSpeed(cat)
        SyncOwnerHealthByPet(cat)
        if Companion.OnRefresh then Companion.OnRefresh(cat) end
        return
    end
    -- Once the engine hibernates a distant resident, a movement order alone
    -- cannot restart its physics and stategraph. Keep collared companions
    -- active so world-wide orders can walk the original entity.
    if cat.entity and cat.entity.SetCanSleep then
        cat._yuna_collar_awake = true
        cat.entity:SetCanSleep(false)
    end
    if profile.called and not cat._yuna_travel then StartTravel(cat, "follow") end
    if TUNING.YUNA_CATCOON_LONG_FOLLOW and profile.order == "home" and not cat._yuna_den_home
        and not cat._yuna_travel then StartTravel(cat, "home") end
    if profile.shelter then
        if profile.x and profile.z then
            if not cat._yuna_travel then
                StartTravel(cat, "spawn", nil, Vector3(profile.x, 0, profile.z))
            end
        else
            -- Heal orphaned shelter flags saved before 2.2.2-rc.3.
            profile.shelter = nil
        end
    end
    if not cat:HasTag("yuna_collared") then
        cat:AddTag("yuna_collared")
        cat:ListenForEvent("yuna_pilot_changed", UpdateVisibility)
    end
    if cat.components.named == nil then cat:AddComponent("named") end
    local named = cat.components.named
    if profile.name then
        local saved_author = named.name == profile.name and named.name_author_netid or nil
        local author = profile.name_author_netid or saved_author or TheNet:GetNetIdForUser(bond.owner)
        if author and author ~= "" then
            profile.name_author_netid = author
            named:OnLoad({ name = profile.name, nameformat = named.nameformat, name_author_netid = author })
        else
            named:SetName(profile.name)
        end
    else
        named:SetName(nil)
        cat.name_author_netid = nil
    end
    SyncOwnerEntity(cat, FindOwnerPlayer(cat))
    UpdateVisibility(cat)
    SyncRetreatSpeed(cat)
    SyncOwnerHealthByPet(cat)
    if Companion.OnRefresh then Companion.OnRefresh(cat) end
end

local function LocalPlayerCanUse(cat, player)
    return Bond.IsYuna(player) and cat and cat:IsValid() and cat.prefab == "catcoon"
        and not cat:HasAnyTag("dead", "INLIMBO", "yuna_possessed")
end

local function CanUse(cat, player, range)
    return LocalPlayerCanUse(cat, player) and GetOwner(cat) == player.userid
        and cat._yuna_den_home == player._yuna_burrow
        and not cat._yuna_pilot and cat.components.health and not cat.components.health:IsDead() and cat:IsNear(player, range or 4)
end

function Companion.CollectFit(item, player, cat, actions, right)
    if right and item.prefab == COLLAR and LocalPlayerCanUse(cat, player)
        and not cat:HasTag("yuna_collared") then
        table.insert(actions, ACTIONS.YUNA_FIT_COLLAR)
    end
end

function Companion.CollectMenu(cat, player, actions, right)
    if right and LocalPlayerCanUse(cat, player) and cat:HasTag("yuna_collared") then
        local is_owner
        if cat._yuna_bond then
            is_owner = cat._yuna_bond.owner == player.userid
        elseif cat._yuna_owner_ent then
            is_owner = cat._yuna_owner_ent:value() == player
        else
            is_owner = player:HasTag("yuna_catcoon_owner")
        end
        if is_owner then
            table.insert(actions, ACTIONS.YUNA_CATCOON_MENU)
        end
    end
end

function Companion.Fit(act)
    local cat, player, item = act.target, act.doer, act.invobject
    if not LocalPlayerCanUse(cat, player) or Profile(cat) or not item or not item:IsValid()
        or item.prefab ~= COLLAR or item.components.inventoryitem:GetGrandOwner() ~= player
        or cat._yuna_den_home ~= player._yuna_burrow or not cat:IsNear(player, 4) then
        return false
    end
    local owner = GetOwner(cat)
    if owner ~= player.userid then
        if player.components.talker then
            if owner ~= nil then
                player.components.talker:Say(L.collar_other_owner)
            else
                local existing = TheWorld._yuna_companions and TheWorld._yuna_companions[player.userid]
                if existing and existing ~= cat and existing:IsValid() then
                    player.components.talker:Say(L.bond_unavailable)
                else
                    local record = Bond.GetRecord(cat, player)
                    local trust = record and record.trust or 0
                    player.components.talker:Say(L.collar_need_trust:format(trust))
                end
            end
        end
        return true
    end
    if not CanUse(cat, player) then return false end
    cat._yuna_bond.collar = { order = "follow", hunt = false }
    local target = cat.components.combat.target
    if target and (target ~= cat.components.combat.lastattacker or target:HasAnyTag("epic", "player")) then
        cat.components.combat:DropTarget()
    end
    item:Remove()
    Companion.Refresh(cat)
    return true
end

function Companion.Menu(act)
    local cat, player = act.target, act.doer
    local profile = cat and Profile(cat)
    if not profile or not CanUse(cat, player) then return false end
    local record = Bond.GetRecord(cat, player)
    local care = Bond.CheckCare(player, record)
    local can_pet = Bond.CanPetGain(cat, record)
    local level, xp, next_xp = Progress.Status(cat._yuna_bond)
    local health = cat.components.health
    local sleeper = cat.components.sleeper
    if not (sleeper and sleeper:IsAsleep()) and not cat._yuna_move
        and not (cat._yuna_bond and cat._yuna_bond.retreating)
        and EvadeTarget(cat) == nil and cat._yuna_duel_target == nil then
        local target = cat.components.combat and cat.components.combat.target
        if not (target and BattleTarget(target)) then
            if target and IsPrey(target) and cat.components.combat.DropTarget then
                cat.components.combat:DropTarget()
            end
            cat._yuna_menu_wait = { player = player, until_time = GetTime() + MENU_HOLD_SECONDS }
            cat._yuna_den_running = nil
            if not (cat.sg and cat.sg:HasStateTag("busy")) and cat.ClearBufferedAction then
                cat:ClearBufferedAction()
            end
            if cat.components.locomotor and cat.components.locomotor.Stop then
                cat.components.locomotor:Stop()
            end
            if cat.ForceFacePoint and player.Transform and player.Transform.GetWorldPosition then
                cat:ForceFacePoint(player.Transform:GetWorldPosition())
            end
        end
    end
    SendModRPCToClient(GetClientModRPC("yuna_catcoon", "menu"), player.userid,
        cat.GUID, record.trust, 0,
        false, Personality(record), profile.name or "", profile.order, CombatMode(profile),
        Bond.Today(record), Bond.LivesLeft(cat), level, xp, next_xp,
        math.ceil(health.currenthealth), health.maxhealth, can_pet)
    return true
end

local function Say(player, text)
    if player.components.talker then player.components.talker:Say(text) end
end

local function CleanName(name)
    if type(name) ~= "string" or #name > 128 then return end
    name = name:gsub("%c", " ")
    name = name:match("^%s*(.-)%s*$")
    local _, length = name:gsub("[^\128-\191]", "")
    if length > 32 then return end
    return name
end

local STANCE_SERVER_COOLDOWN = 0.15

local function SyncPanelMode(player, guid, mode, order)
    if not (player and player.userid and SendModRPCToClient and GetClientModRPC) then return end
    local rpc = GetClientModRPC("yuna_catcoon", "menu_sync")
    if rpc ~= nil then
        SendModRPCToClient(rpc, player.userid, guid, mode, order)
    end
end

function Companion.Command(player, guid, command, text)
    if type(guid) ~= "number" or type(command) ~= "string" then return end
    local cat = Ents[guid]
    if command == "close" then
        if cat and cat._yuna_menu_wait and cat._yuna_menu_wait.player == player then
            ClearMenuWait(cat)
        end
        return
    end
    local is_stance = command == "hunt" or command == "support" or command == "peace"
    if not is_stance and cat and cat._yuna_menu_wait and cat._yuna_menu_wait.player == player then
        ClearMenuWait(cat)
    end
    local profile = cat and Profile(cat)
    if command == "retreat" or (command == "follow" and cat and Bond.IsYuna(player) and not player._yuna_burrow
        and not TheWorld:HasTag("cave")
        and TheWorld._yuna_companions and TheWorld._yuna_companions[player.userid] == cat) then
        return SurfaceOrder(player, command, cat)
    end
    if command == "name" then
        -- The animal keeps wandering while the player types. Never redirect
        -- a stale GUID to a corpse, the stump or a newly returned companion.
        if not Bond.IsYuna(player) then return end
        if not profile or not CanUse(cat, player, 24) or cat._yuna_move or cat._yuna_companion_death then
            Say(player, L.collar_name_retry)
            return
        end
        local name = CleanName(text)
        if not name then Say(player, L.collar_name_invalid) return end
        if profile.name ~= name then profile.name_author_netid = nil end
        profile.name = name ~= "" and name or nil
        Companion.Refresh(cat)
        Say(player, profile.name and L.collar_name_done or L.collar_name_clear)
        return
    end
    if is_stance then
        if not profile or not CanUse(cat, player) or cat._yuna_move then
            if cat and cat._yuna_menu_wait and cat._yuna_menu_wait.player == player then
                ClearMenuWait(cat)
            end
            SyncPanelMode(player, guid, "close")
            return
        end
        if cat._yuna_menu_wait and cat._yuna_menu_wait.player == player then
            cat._yuna_menu_wait.until_time = GetTime() + MENU_HOLD_SECONDS
        end
        local now = GetTime()
        if player._yuna_stance_at and now - player._yuna_stance_at < STANCE_SERVER_COOLDOWN then
            SyncPanelMode(player, guid, CombatMode(profile), profile.order)
            return
        end
        player._yuna_stance_at = now
    end
    if not profile or not CanUse(cat, player) or cat._yuna_move then return end
    if command == "pet" then
        Bond.Pet({ doer = player, target = cat })
        return
    end
    if command == "hunt" or command == "support" or command == "peace" then
        profile.hunt = command == "hunt"
        profile.mode = command == "support" and "support" or nil
        if command == "peace" then
            ClearCover(cat)
            cat._yuna_rally, cat._yuna_rejoined, cat._yuna_retreat_fight = nil, nil, nil
            if cat._yuna_duel_target or IsPrey(cat.components.combat.target) then
                cat._yuna_duel_target = nil
                cat._yuna_duel_owner = nil
                cat._yuna_self_defense = nil
                cat.components.combat:DropTarget()
            end
        elseif command == "support" and cat.components.combat.target ~= nil
            and cat.components.combat.target ~= cat._yuna_duel_target then
            cat._yuna_duel_target = nil
            cat._yuna_duel_owner = nil
            cat._yuna_self_defense = nil
            cat.components.combat:DropTarget()
        end
        SyncPanelMode(player, guid, CombatMode(profile), profile.order)
        return
    end
    if command == "home" then
        if cat._yuna_den_home then return end
        local home = cat.components.homeseeker and cat.components.homeseeker.home
        if not home or not home:IsValid() or home:HasAnyTag("burnt", "fire") then
            Say(player, L.collar_nohome)
            return
        end
        cat.components.follower:StopFollowing()
        cat._yuna_homebound = true
        cat._yuna_den_follow = nil
    elseif command == "free" then
        profile.x, profile.z = nil, nil
        cat._yuna_homebound = nil
        cat._yuna_den_follow = nil
        cat.components.follower:StopFollowing()
        if cat._yuna_den_home then
            Routine.Arrive(cat._yuna_bond)
            cat._yuna_den_home.resident_exit_at = GetTime() + Routine.Wait(cat._yuna_bond)
        elseif profile.order ~= "free" then
            profile.order = "free"
            Routine.Depart(cat._yuna_bond)
        end
    elseif command == "stay" then
        local x, _, z = cat.Transform:GetWorldPosition()
        profile.x, profile.z = x, z
        cat._yuna_homebound = nil
        cat._yuna_den_follow = nil
    elseif command == "follow" then
        profile.x, profile.z = nil, nil
        cat._yuna_homebound = nil
        local den = cat._yuna_den_home
        if den ~= nil and den.visitors ~= nil and den.visitors[player] then
            cat._yuna_den_follow = player
        end
        Bond.MaintainLoyalty(cat, player)
    else
        return
    end
    ClearCover(cat)
    if cat._yuna_travel then ClearTravel(cat) end
    profile.called, profile.shelter = nil, nil
    cat._yuna_retreat_fight, cat._yuna_rally, cat._yuna_rejoined = nil, nil, nil
    cat._yuna_bond.retreating = nil
    cat._yuna_evade_target = nil
    cat._yuna_evade_until = nil
    SyncRetreatSpeed(cat)
    if command == "home" then
        cat._yuna_duel_target = nil
        cat._yuna_self_defense = nil
        cat.components.combat:DropTarget()
    end
    if command ~= "free" then
        cat._yuna_bond.heal_to_full = nil
        cat._yuna_bond.trip_at, cat._yuna_bond.rest_until = nil, nil
        if cat._yuna_den_home then cat._yuna_den_home.resident_exit_at = GetTime() end
    end
    profile.order = command
    local sleeper = cat.components.sleeper
    if sleeper:IsAsleep() then sleeper:WakeUp() end
    if command == "free" then
        Routine.Outside(cat)
    elseif command == "home" and TUNING.YUNA_CATCOON_LONG_FOLLOW and not cat._yuna_den_home
        and not TheWorld:HasTag("cave") then
        StartTravel(cat, "home", player)
    end
end

function Companion.MayFollow(cat)
    local profile = Profile(cat)
    local bond = cat._yuna_bond
    return not cat._yuna_travel and not (bond and bond.retreating)
        and (not profile or (profile.order ~= "home" and profile.order ~= "free" and not profile.shelter))
end

function Companion.GoingHome(cat, bond)
    if cat._yuna_travel then ClearTravel(cat) end
    cat._yuna_retreat_fight, cat._yuna_retreat_owner, cat._yuna_home_detour = nil, nil, nil
    ClearMenuWait(cat)
    cat._yuna_homebound = nil
    cat._yuna_recent_hits = nil
    if cat._yuna_companion_death or cat.prefab ~= "catcoon" then return end
    local profile = bond.collar
    local sent_home = profile ~= nil and profile.order == "home"
    local retreated = bond.retreating == true
    if profile then
        if sent_home or cat._yuna_settling_home or (retreated and profile.order == "follow") then
            profile.order = "free"
            profile.x, profile.z = nil, nil
        end
        if sent_home or cat._yuna_settling_home or retreated or profile.order == "free" then
            profile.hunt = true
            profile.mode = nil
        end
        if profile.order == "free" and not retreated then Routine.Arrive(bond) end
    end
    local recover = sent_home or retreated or bond.heal_to_full
    local health = recover and cat.components.health or nil
    local is_hurt = health and not health:IsDead() and health.IsHurt and health:IsHurt()
    if is_hurt then
        local max = health.maxhealth or 0
        local missing = math.max(0, max - (health.currenthealth or 0))
        if max > 0 and missing > 0 then
            Routine.Recover(bond, math.ceil(missing / max * TUNING.TOTAL_DAY_TIME))
        end
    end
    if retreated then
        bond.retreating = nil
        cat._yuna_den_follow = nil
        Routine.Shelter(bond, is_hurt and 30 or 15)
    end
    SyncRetreatSpeed(cat)
end

local UNSAFE_TARGET = { "epic", "player", "companion", "structure", "wall", "INLIMBO", "notarget" }
local PACK_TAGS = { "hound", "spider", "bee", "frog" }

local function IsDangerousAttacker(target)
    local combat = target and target.components and target.components.combat
    return combat ~= nil and (combat.defaultdamage or 0) > 0
end

local BOSS_FINISH_HP_CAP = 250
local RESCUE_OUTSIDE_RANGE = 32
local RESCUE_STUMP_RANGE = 26
local RESCUE_PURSUER_RANGE = 14

BattleTarget = function(target)
    if not target or not target:IsValid() or not target.components.combat
        or not target.components.health or target.components.health:IsDead()
        or target:HasAnyTag(UNSAFE_TARGET)
        or target._yuna_pilot ~= nil
        or (target._yuna_bond ~= nil and target._yuna_bond.owner ~= nil)
        or target:HasTag("yuna_catcoon_bonding") then
        return false
    end
    local follower = target.components.follower
    local leader = follower and follower:GetLeader()
    return not leader or not leader:HasAnyTag("player", "companion")
end

IsBossTarget = function(target)
    if not target or not target:IsValid() or not target:HasTag("epic")
        or not target.components.combat or not target.components.health or target.components.health:IsDead()
        or target:HasAnyTag("player", "companion", "structure", "wall", "INLIMBO", "notarget")
        or target._yuna_pilot ~= nil then
        return false
    end
    local follower = target.components.follower
    local leader = follower and follower:GetLeader()
    return not leader or not leader:HasAnyTag("player", "companion")
end

local function IsNonOwnerCombatAttacker(inst, bond, attacker)
    if not attacker or not attacker:IsValid() or attacker == inst then return false end
    if attacker.userid ~= nil and attacker.userid == bond.owner then return false end
    return attacker.components ~= nil and attacker.components.combat ~= nil
end

local function RecordRecentDamage(cat, amount)
    if not cat or (amount or 0) <= 0 then return end
    local now = GetTime()
    local hits = cat._yuna_recent_hits or {}
    local kept = {}
    for _, h in ipairs(hits) do
        if now - h.t <= RECENT_DPS_WINDOW then
            table.insert(kept, h)
        end
    end
    table.insert(kept, { t = now, dmg = amount })
    cat._yuna_recent_hits = kept
end

local function RecentDPS(cat)
    local hits = cat and cat._yuna_recent_hits
    if not hits or #hits == 0 then return 0 end
    local now = GetTime()
    local sum, kept = 0, {}
    for _, h in ipairs(hits) do
        if now - h.t <= RECENT_DPS_WINDOW then
            table.insert(kept, h)
            sum = sum + h.dmg
        end
    end
    cat._yuna_recent_hits = #kept > 0 and kept or nil
    if #kept == 0 then return 0 end
    return sum / RECENT_DPS_WINDOW
end

local function CollectThreatPack(cat, enemy, owner)
    local pack = { enemy }
    local seen = { [enemy] = true }
    local pack_tag
    for _, tag in ipairs(PACK_TAGS) do
        if enemy:HasTag(tag) then
            pack_tag = tag
            break
        end
    end
    if not TheSim or not TheSim.FindEntities or not enemy.Transform then
        return pack
    end
    local x, y, z = enemy.Transform:GetWorldPosition()
    for _, mob in ipairs(TheSim:FindEntities(x, y, z, 9, { "_health" }, UNSAFE_TARGET)) do
        if not seen[mob] and mob ~= cat and BattleTarget(mob) and not IsDomesticHomeCreature(mob) then
            local combat = mob.components.combat
            if (pack_tag and mob:HasTag(pack_tag)) or combat.target == cat or (owner ~= nil and combat.target == owner) then
                seen[mob] = true
                table.insert(pack, mob)
            end
        end
    end
    return pack
end

local CAT_SWING_WINDUP = 0.53
local MOB_SWING_WINDUP = 0.40
local NEAR_THREAT_HORIZON = 4.5
local RETREAT_HITS_BUFFER = 3

local function OwnerCanSupport(cat, owner)
    return Bond.IsYuna(owner) and owner.userid == GetOwner(cat) and not owner._yuna_burrow
        and not owner:HasTag("riding") and cat:IsNear(owner, SUPPORT_RANGE)
end

local function RecentSupport(cat, enemy, owner)
    local hits = owner and owner._yuna_support_hits and owner._yuna_support_hits[enemy]
    if not hits or not OwnerCanSupport(cat, owner) or not enemy:IsNear(owner, SUPPORT_RANGE) then return 0 end
    local cutoff, damage = GetTime() - SUPPORT_WINDOW, 0
    for _, hit in ipairs(hits) do
        if hit.time > cutoff then damage = damage + hit.damage end
    end
    return damage / SUPPORT_WINDOW
end

local function OwnerFighting(owner, enemy)
    local last = owner and owner._yuna_active_fight
    return last and last.target == enemy and GetTime() - last.time <= FIGHT_WINDOW
        and Bond.IsYuna(owner) and not owner._yuna_burrow and owner:IsNear(enemy, SUPPORT_RANGE)
end

local function OwnerCanTake(owner, damage)
    local health = owner.components.health
    return health and health.currenthealth and health.maxhealth
        and health.currenthealth - damage > math.max(20, health.maxhealth * .30)
end

-- Native inventory damage uses the highest absorption and divides wear among
-- the equipped armors. Keep a private durability estimate for each horizon.
local function OwnerDamage(owner, entry, hits, remaining)
    local attacker = entry.mob
    local pdp = (attacker and attacker.components and attacker.components.combat
        and attacker.components.combat.playerdamagepercent) or 1
    local inventory = owner.components.inventory
    local equipment = inventory and inventory.equipslots
    if not equipment then return entry.dmg * pdp * hits end
    local dealt = 0
    local weapon = attacker.components.combat.GetWeapon and attacker.components.combat:GetWeapon()
    while hits > 0 do
        local absorption, total, armors = 0, 0, {}
        for _, item in pairs(equipment) do
            local armor = item.components.armor
            if armor then
                if remaining[armor] == nil then remaining[armor] = armor.indestructible and math.huge or armor.condition or 0 end
                local amount = remaining[armor] > 0 and armor:GetAbsorption(attacker, weapon) or 0
                if amount and amount > 0 then
                    armors[armor] = amount
                    absorption, total = math.max(absorption, amount), total + amount
                end
            end
        end
        if total == 0 then return dealt + hits * entry.dmg * pdp end
        local chunk, wear = hits, {}
        for armor, amount in pairs(armors) do
            wear[armor] = entry.dmg * absorption * amount / total + armor:GetBonusDamage(attacker, weapon)
            if wear[armor] > 0 then chunk = math.min(chunk, math.ceil(remaining[armor] / wear[armor])) end
        end
        for armor, amount in pairs(wear) do remaining[armor] = remaining[armor] - chunk * amount end
        dealt, hits = dealt + chunk * entry.dmg * pdp * (1 - absorption), hits - chunk
    end
    return dealt
end

BossCanEngage = function(cat, boss, owner)
    local profile = Profile(cat)
    if not IsBossTarget(boss) or not profile or not CanAssistOwner(profile)
        or cat._yuna_pilot or cat._yuna_move or cat._yuna_den_home
        or not OwnerFighting(owner, boss) or not OwnerCanSupport(cat, owner) then
        return false
    end
    local health = cat.components.health
    local cat_hp = health.currenthealth
    local safety_floor = math.max(15, health.maxhealth * 0.10)
    local cat_combat = cat.components.combat
    local cat_dmg = math.max(1, cat_combat and cat_combat.defaultdamage or TUNING.CATCOON_DAMAGE or 25)
    local cat_period = math.max(0.5, cat_combat and cat_combat.min_attack_period or Progress.AttackPeriod(cat._yuna_bond))
    local cat_cd = (cat_combat and cat_combat.GetCooldown and cat_combat:GetCooldown()) or 0

    local b_hp = math.max(1, boss.components.health.currenthealth)
    local b_combat = boss.components.combat
    local b_dmg = (b_combat and b_combat.defaultdamage) or 0
    local b_cd = (b_combat and b_combat.GetCooldown and b_combat:GetCooldown()) or 0
    local b_attacking = boss.sg ~= nil and boss.sg.HasStateTag ~= nil and boss.sg:HasStateTag("attack") or false

    local yuna_dps = RecentSupport(cat, boss, owner)
    local eff_hit = cat_dmg + math.min(cat_dmg * 1.5, yuna_dps * cat_period)
    local boss_cap = math.min(BOSS_FINISH_HP_CAP, math.max(cat_dmg * 4, eff_hit * 2))
    if b_hp > boss_cap then
        return false
    end

    local extra_burst = 0
    for _, mob in ipairs(CollectThreatPack(cat, boss, owner)) do
        if mob ~= boss and mob:IsValid() and mob.components.health and not mob.components.health:IsDead() then
            local mc = mob.components.combat
            local md = (mc and mc.defaultdamage) or 0
            local mcd = (mc and mc.GetCooldown and mc:GetCooldown()) or 0
            local mr = (mc and (mc.hitrange or mc.attackrange)) or 2.5
            if md > 0 and mcd <= 0.9 and cat:IsNear(mob, mr + 2.5) then
                extra_burst = extra_burst + md
            end
        end
    end

    local lethal_now = b_hp <= cat_dmg and not b_attacking and cat_hp > safety_floor
        and cat_cd + CAT_SWING_WINDUP < b_cd + MOB_SWING_WINDUP
        and extra_burst < cat_hp - safety_floor
    local boss_on_owner = b_combat == nil or b_combat.target == nil or b_combat.target == owner
    if boss_on_owner and not lethal_now and b_dmg > 0
        and not OwnerCanTake(owner, OwnerDamage(owner, { mob = boss, dmg = b_dmg }, 1, {})) then
        return false
    end

    if lethal_now then
        return true
    end
    return cat_hp > b_dmg + extra_burst + safety_floor
end

local function EffectiveMobCycle(mob, is_primary)
    local m_combat = mob.components.combat
    local base = math.max(0.5, m_combat and m_combat.min_attack_period or 2)
    local m_hp = mob.components.health and mob.components.health.maxhealth or 100
    local runspeed = mob.components.locomotor and mob.components.locomotor.runspeed or 0
    local overhead = (m_hp >= 500 or runspeed >= 7) and 0.25 or 0.75
    local cycle = base + overhead
    if mob:HasAnyTag("bee", "mosquito") then
        cycle = cycle + 0.55
    end
    if is_primary and m_hp <= 400 and not mob:HasAnyTag("largecreature", "epic", "chess", "hound", "pig", "merm") then
        cycle = cycle * 1.20
    end
    return cycle
end

local function HasHealthAdvantage(cat, enemy, owner)
    local health = cat.components.health
    if not BattleTarget(enemy) then return false end
    local cat_combat = cat.components.combat
    local cat_dmg = math.max(1, cat_combat and cat_combat.defaultdamage or TUNING.CATCOON_DAMAGE or 25)
    local cat_period = math.max(0.5, cat_combat and cat_combat.min_attack_period or Progress.AttackPeriod(cat._yuna_bond))
    local cat_cd = (cat_combat and cat_combat.GetCooldown and cat_combat:GetCooldown()) or 0
    local owner_health = owner and owner.components.health
    local paired = owner_health and owner_health.currenthealth and owner_health.maxhealth and OwnerCanSupport(cat, owner)
    local entries = {}
    for _, mob in ipairs(CollectThreatPack(cat, enemy, owner)) do
        local m_hp = math.max(1, mob.components.health.currenthealth)
        local m_combat = mob.components.combat
        local m_dmg = m_combat and m_combat.defaultdamage or 0
        local m_cd = (m_combat and m_combat.GetCooldown and m_combat:GetCooldown()) or 0
        local m_hitrange = (m_combat and (m_combat.hitrange or m_combat.attackrange)) or 2.5
        local base_period = math.max(0.5, m_combat and m_combat.min_attack_period or 2)
        local dist = (cat.GetDistanceSqToInst and math.sqrt(cat:GetDistanceSqToInst(mob))) or 2.0
        local attacking = mob.sg ~= nil and mob.sg.HasStateTag ~= nil and mob.sg:HasStateTag("attack") or false
        local cycle_free = EffectiveMobCycle(mob, false)
        local cycle_focus = EffectiveMobCycle(mob, true)
        local dps_est = m_dmg / cycle_free
        local score = dps_est > 0 and (m_hp / dps_est) or math.huge
        table.insert(entries, {
            hp = m_hp, dmg = m_dmg, cd = m_cd, hitrange = m_hitrange, base_period = base_period,
            dist = dist, attacking = attacking, cycle_free = cycle_free, cycle_focus = cycle_focus, score = score,
            mob = mob, support = RecentSupport(cat, mob, owner), focused = m_combat and m_combat.target == cat,
            targeting_owner = paired and m_combat and m_combat.target == owner and mob:IsNear(owner, SUPPORT_RANGE),
        })
    end
    table.sort(entries, function(a, b)
        if a.score ~= b.score then return a.score < b.score end
        return a.hp < b.hp
    end)

    local safety_floor = math.max(15, health.maxhealth * 0.10)

    local function Evaluate(allow_owner_tank)
        -- Layer 1: Checkmate (guaranteed 1-hit kill before the lone enemy can strike).
        local first_on_owner = allow_owner_tank and entries[1].targeting_owner
        if #entries == 1 and health.currenthealth > safety_floor and not entries[1].attacking
            and entries[1].hp <= cat_dmg
            and cat_cd + CAT_SWING_WINDUP < entries[1].cd + MOB_SWING_WINDUP
            and (not first_on_owner or OwnerCanTake(owner, 0)) then
            local can_reach = entries[1].dist <= (cat_combat.attackrange or 2)
            return true, false, can_reach or health.currenthealth > safety_floor + entries[1].dmg
        end

        -- Layer 2: Anti-burst synchronized volley guard (1, 2 or 3 simultaneous hits).
        local burst, owner_burst, max_dmg, focused = 0, 0, 0, 0
        local burst_armor, near_armor, fight_armor = {}, {}, {}
        for _, e in ipairs(entries) do
            local on_owner = allow_owner_tank and e.targeting_owner
            if e.dmg > max_dmg then max_dmg = e.dmg end
            if e.dmg > 0 and e.cd <= 0.9 then
                if on_owner and e.mob:IsNear(owner, e.hitrange + 2.5) then
                    owner_burst = owner_burst + OwnerDamage(owner, e, 1, burst_armor)
                elseif not on_owner and e.dist <= e.hitrange + 2.5 then
                    burst = burst + e.dmg
                end
            end
            if e.dmg > 0 and e.focused and e.dist <= e.hitrange + 2.5 then focused = focused + 1 end
        end
        local escape_buffer = max_dmg * 0.5
        if burst > 0 and health.currenthealth <= burst + escape_buffer + math.max(10, health.maxhealth * 0.06) then
            return false
        end
        if health.currenthealth <= safety_floor then
            return false
        end
        if allow_owner_tank and not OwnerCanTake(owner, owner_burst) and owner_burst > 0 then return false end

        -- Layer 3: Full-fight realistic forecast (base_period) + near-term pack horizon (O(N), zero per-frame cost).
        local elapsed, solo_elapsed, expected, raw_dps, near_dmg = 0, 0, 0, 0, 0
        local owner_expected, owner_near, owner_targeted = 0, 0, false
        for k, e in ipairs(entries) do
            local on_owner = allow_owner_tank and e.targeting_owner
            local prev_elapsed = solo_elapsed
            -- Credit only part of confirmed recent DPS. Leave the near-term danger estimate unassisted.
            local assist = math.min(cat_dmg * .5, e.support * cat_period * .5)
            local windup = k == 1 and (cat_cd + CAT_SWING_WINDUP - cat_period) or .40
            elapsed = elapsed + windup + math.ceil(e.hp / (cat_dmg + assist)) * cat_period
            solo_elapsed = solo_elapsed + windup + math.ceil(e.hp / cat_dmg) * cat_period
            if e.dmg > 0 then
                if not on_owner then raw_dps = raw_dps + (e.dmg / e.base_period) end
                local dist = on_owner and math.sqrt(owner:GetDistanceSqToInst(e.mob)) or e.dist
                local walk_delay = dist > e.hitrange and math.min(1.5, (dist - e.hitrange) / 5.0) or 0
                local first_hit = e.cd + MOB_SWING_WINDUP + walk_delay
                if on_owner then owner_targeted = true end
                if elapsed > first_hit then
                    local n_hits = 1 + math.floor((elapsed - first_hit) / e.base_period)
                    if on_owner then owner_expected = owner_expected + OwnerDamage(owner, e, n_hits, fight_armor)
                    else expected = expected + n_hits * e.dmg end
                end
                local win_t = math.min(solo_elapsed, NEAR_THREAT_HORIZON)
                if win_t > first_hit then
                    local n_near = 1
                    if prev_elapsed > first_hit then
                        local free_end = math.min(prev_elapsed, win_t)
                        local free_hits = math.floor((free_end - first_hit) / e.cycle_free)
                        n_near = n_near + free_hits
                        local next_t = first_hit + (free_hits + 1) * e.cycle_free
                        if win_t > next_t then
                            n_near = n_near + 1 + math.floor((win_t - next_t) / e.cycle_focus)
                        end
                    else
                        n_near = n_near + math.floor((win_t - first_hit) / e.cycle_focus)
                    end
                    if on_owner then owner_near = owner_near + OwnerDamage(owner, e, n_near, near_armor)
                    else near_dmg = near_dmg + n_near * e.dmg end
                end
            end
        end

        -- Layer 4: Adaptive real-DPS calibration (fixed 2-hit fencepost against raw_dps).
        if cat._yuna_recent_hits and #cat._yuna_recent_hits >= 2 and raw_dps > 0 then
            local real_dps = RecentDPS(cat)
            local recent_count = cat._yuna_recent_hits and #cat._yuna_recent_hits or 0
            local normal_two_hit_dps = recent_count == 2 and (2 * max_dmg / RECENT_DPS_WINDOW) or 0
            local dps_ref = math.max(raw_dps, normal_two_hit_dps)
            if real_dps > dps_ref * 1.25 and elapsed > 0 then
                local avg_factor = (#entries + 1) / (2 * #entries)
                local scale = math.min(2.5, real_dps / dps_ref)
                expected = math.max(expected * scale, real_dps * elapsed * avg_factor)
                near_dmg = math.max(near_dmg * scale, real_dps * math.min(elapsed, NEAR_THREAT_HORIZON))
            end
        end

        -- Layer 5: Hybrid decision — stay if realistic win forecast clears safety buffer,
        -- OR while above 3 hits from death and the attacking pack cannot kill Kitty soon.
        if health.currenthealth - expected >= safety_floor + escape_buffer
            and (not owner_targeted or OwnerCanTake(owner, owner_expected)) then
            -- Leave room for a swing redirected to the Catcoon before it can leave.
            return true, nil, health.currenthealth - expected > safety_floor + max_dmg
        end
        return health.currenthealth > max_dmg * RETREAT_HITS_BUFFER
            and health.currenthealth - near_dmg > safety_floor + escape_buffer
            and (not owner_targeted or OwnerCanTake(owner, owner_near)),
            focused < 2 and health.currenthealth > 2 * max_dmg + safety_floor
    end

    if paired and OwnerCanTake(owner, 0) then
        local ok, can_cover, clear = Evaluate(true)
        if ok then return ok, can_cover, clear end
        local ok2, can_cover2, clear2 = Evaluate(false)
        if ok2 then return ok2, can_cover2, clear2 end
        return false, can_cover or can_cover2
    end
    return Evaluate(false)
end

local function TargetFocusScore(mob)
    local m_hp = math.max(1, mob.components.health.currenthealth)
    local m_combat = mob.components.combat
    local m_dmg = m_combat and m_combat.defaultdamage or 0
    local dps = m_dmg / EffectiveMobCycle(mob, false)
    return m_hp / math.max(dps, 1)
end

local function IsOwnerThreat(mob, owner)
    if not owner or not mob or not mob:IsValid() then return false end
    local m_combat = mob.components and mob.components.combat
    return (m_combat ~= nil and m_combat.target == owner) or OwnerFighting(owner, mob)
end

local function ActiveRally(cat)
    local rally = cat._yuna_rally
    if not rally then return nil end
    local target, owner = rally.target, rally.owner
    if not BattleTarget(target) or not Bond.IsYuna(owner) or owner._yuna_burrow
        or not OwnerFighting(owner, target) or not cat:IsNear(owner, 16) then
        cat._yuna_rally = nil
        return nil
    end
    return rally
end

local function PickBestTarget(cat, current, owner)
    if not current or not BattleTarget(current) then return current end
    local combat = cat.components.combat
    local support_mode = CombatMode(Profile(cat)) == "support"
    local best, best_score = current, TargetFocusScore(current)
    for _, mob in ipairs(CollectThreatPack(cat, current, owner)) do
        if mob ~= current and BattleTarget(mob) and IsDangerousAttacker(mob)
            and not IsDomesticHomeCreature(mob)
            and (not combat.CanTarget or combat:CanTarget(mob))
            and (not cat.IsNear or cat:IsNear(mob, 9)) then
            local m_combat = mob.components.combat
            local engaged = support_mode and IsOwnerThreat(mob, owner)
                or (not support_mode and (m_combat.target == cat or (owner ~= nil and m_combat.target == owner)))
            if engaged then
                local score = TargetFocusScore(mob)
                if score < best_score * 0.75 then
                    best, best_score = mob, score
                end
            end
        end
    end
    return best
end

Companion.HasHealthAdvantage = HasHealthAdvantage

local function CombatSpeedMult(cat)
    local bond = cat and cat._yuna_bond
    local level = math.clamp(bond and bond.level or 1, 1, 20)
    return 1.10 + (level - 1) * (0.40 / 19)
end

local GOHOME_INTERRUPT_STATES = {
    hiss = true,
    hit = true,
    electrocute = true,
    knockback = true,
}

local function IsEnteringHome(cat)
    local bond = cat and cat._yuna_bond
    if not cat or not bond or not bond.owner or cat._yuna_pilot or cat._yuna_move then
        return false
    end
    local state = cat.sg and cat.sg.currentstate and cat.sg.currentstate.name
    if state ~= "gohome" and state ~= "gohome_raining" then return false end
    local health = cat.components and cat.components.health
    return not (health and health:IsDead())
end

local function IsPouncing(cat)
    local state = cat.sg and cat.sg.currentstate and cat.sg.currentstate.name
    return state == "pounceattack" or state == "pounceplay"
end

local function IsRetreating(cat)
    local bond = cat and cat._yuna_bond
    if not cat or not cat:IsValid() or not bond or not bond.owner
        or cat._yuna_pilot or cat._yuna_den_home
        or (cat.IsInLimbo and cat:IsInLimbo())
        or (cat.components.health and cat.components.health:IsDead()) then
        return false
    end
    if bond.retreating and cat._yuna_homebound then
        return true
    end
    if cat._yuna_travel and cat._yuna_travel.kind == "spawn" then return true end
    local target = cat._yuna_evade_target
    if target ~= nil and (not target:IsValid() or (cat._yuna_evade_until or 0) <= GetTime()) then
        cat._yuna_evade_target, cat._yuna_evade_until = nil, nil
        return false
    end
    return target ~= nil
end

local function IsInActiveCombat(cat)
    local bond = cat and cat._yuna_bond
    if not cat or not cat:IsValid() or not bond or not bond.owner
        or cat._yuna_pilot or cat._yuna_den_home
        or (cat.IsInLimbo and cat:IsInLimbo())
        or (cat.components.health and cat.components.health:IsDead()) then
        return false
    end
    local combat = cat.components.combat
    return combat ~= nil and combat.target ~= nil
end

SyncRetreatSpeed = function(cat)
    local locomotor = cat and cat.components and cat.components.locomotor
    if not locomotor then return end
    local called = cat._yuna_travel and (cat._yuna_travel.kind == "follow" or cat._yuna_travel.kind == "rescue") and not cat._yuna_pilot
    local covering = cat._yuna_cover ~= nil and not cat._yuna_pilot
    if IsRetreating(cat) or called or covering then
        if locomotor.RemoveExternalSpeedMultiplier then
            locomotor:RemoveExternalSpeedMultiplier(cat, COMBAT_SPEED_KEY)
        end
        if locomotor.SetExternalSpeedMultiplier then
            locomotor:SetExternalSpeedMultiplier(cat, RETREAT_SPEED_KEY, RETREAT_SPEED_MULT)
        end
    else
        if locomotor.RemoveExternalSpeedMultiplier then
            locomotor:RemoveExternalSpeedMultiplier(cat, RETREAT_SPEED_KEY)
        end
        if IsInActiveCombat(cat) then
            if locomotor.SetExternalSpeedMultiplier then
                locomotor:SetExternalSpeedMultiplier(cat, COMBAT_SPEED_KEY, CombatSpeedMult(cat))
            end
        elseif locomotor.RemoveExternalSpeedMultiplier then
            locomotor:RemoveExternalSpeedMultiplier(cat, COMBAT_SPEED_KEY)
        end
    end
end

Companion.SyncRetreatSpeed = SyncRetreatSpeed

EvadeTarget = function(cat)
    local target = cat._yuna_evade_target
    if target and target:IsValid() and (cat._yuna_evade_until or 0) > GetTime() then
        return target
    end
    if cat._yuna_evade_target ~= nil or cat._yuna_evade_until ~= nil then
        cat._yuna_evade_target, cat._yuna_evade_until = nil, nil
        SyncRetreatSpeed(cat)
    end
    return nil
end

ClearMenuWait = function(cat)
    if cat then cat._yuna_menu_wait = nil end
end

MenuWaitOwner = function(cat)
    if not cat or not cat:IsValid() then
        ClearMenuWait(cat)
        return nil
    end
    local wait = cat._yuna_menu_wait
    if not wait then return nil end
    local player = wait.player
    local bond = cat._yuna_bond
    if GetTime() >= wait.until_time
        or not bond or not bond.owner
        or not Bond.IsYuna(player) or bond.owner ~= player.userid
        or cat._yuna_den_home ~= player._yuna_burrow
        or cat._yuna_pilot or cat._yuna_move
        or bond.retreating or EvadeTarget(cat) ~= nil or cat._yuna_duel_target ~= nil
        or cat:IsInLimbo() or (cat.components.health and cat.components.health:IsDead())
        or (cat.components.sleeper and cat.components.sleeper:IsAsleep())
        or not cat:IsNear(player, 8) then
        cat._yuna_menu_wait = nil
        return nil
    end
    local target = cat.components.combat and cat.components.combat.target
    if target and BattleTarget(target) then
        cat._yuna_menu_wait = nil
        return nil
    end
    return player
end

function Companion.IsWaitingForMenu(cat)
    return MenuWaitOwner(cat) ~= nil
end

local function CanContinueDuel(cat, enemy)
    if IsBossTarget(enemy) then
        return BossCanEngage(cat, enemy, cat._yuna_duel_owner or NearbyOwner(cat))
    end
    local profile = Profile(cat)
    local rally = ActiveRally(cat)
    if rally and rally.target == enemy then
        return true
    end
    if not (CanAssistOwner(profile) and not cat._yuna_homebound and not cat._yuna_move
        and not cat._yuna_den_home) then
        return false
    end
    local owner = cat._yuna_duel_owner
    if cat._yuna_rejoined then
        if not OwnerCanSupport(cat, owner) or not OwnerFighting(owner, enemy) then return false end
        local _, _, clear = HasHealthAdvantage(cat, enemy, owner)
        return clear == true
    end
    if cat._yuna_self_defense then
        if not (Bond.IsYuna(owner) and not owner._yuna_burrow and cat:IsNear(owner, 16)) then
            owner = NearbyOwner(cat)
        end
        return HasHealthAdvantage(cat, enemy, owner)
    end
    return Bond.IsYuna(owner) and not owner._yuna_burrow
        and cat:IsNear(owner, 16) and HasHealthAdvantage(cat, enemy, owner)
end

local function Flee(cat, threat, owner, manual)
    ClearCover(cat)
    local bond = cat._yuna_bond
    if not bond or cat.components.health:IsDead() then return end
    local rally = ActiveRally(cat)
    if not manual and rally and CanContinueDuel(cat, rally.target) then return end
    if bond.retreating and not manual then return end
    local home = cat.components.homeseeker and cat.components.homeseeker.home
    owner = owner or cat._yuna_duel_owner or NearbyOwner(cat)
    cat._yuna_retreat_owner = owner
    cat._yuna_rally, cat._yuna_rejoined, cat._yuna_pending_retreat = nil, nil, nil
    cat._yuna_retreat_fight = nil
    ClearTravel(cat)
    cat._yuna_duel_target, cat._yuna_duel_owner = nil, nil
    cat._yuna_self_defense = nil
    cat._yuna_recent_hits = nil
    if home and home:IsValid() and not home:HasAnyTag("burnt", "fire") then
        bond.retreating = true
        cat._yuna_homebound = true
        if not manual and TUNING.YUNA_CATCOON_LONG_FOLLOW and not TheWorld:HasTag("cave") then
            StartTravel(cat, "home", owner)
        end
    elseif not manual then
        cat._yuna_evade_target, cat._yuna_evade_until = threat, GetTime() + 8
        cat:DoTaskInTime(8.1, SyncRetreatSpeed)
    end
    if not manual and CanAssistOwner(Profile(cat)) and BattleTarget(threat) and Bond.IsYuna(owner) then
        StartOpportunity(cat, threat, owner)
    end
    SyncRetreatSpeed(cat)
    cat:PushEvent("yuna_catcoon_retreat")
    cat.components.combat:DropTarget()
    local sleeper = cat.components.sleeper
    if bond.retreating or manual then cat.components.follower:StopFollowing() end
    if sleeper and sleeper:IsAsleep() then sleeper:WakeUp() end
    if cat.sg and cat.sg.currentstate and cat.sg.currentstate.name == "hiss" then
        cat.hiss = false
        cat.sg:GoToState("idle")
    end
end

ClearCover = function(cat)
    if cat._yuna_cover then
        cat._yuna_cover = nil
        cat.components.locomotor:Stop()
        SyncRetreatSpeed(cat)
    end
end

local function SegmentDistanceSq(from, point, obstacle)
    local dx, dz = point.x - from.x, point.z - from.z
    local length = dx * dx + dz * dz
    local mx, mz = obstacle.x - from.x, obstacle.z - from.z
    local along = length > 0 and (dx * mx + dz * mz) / length or 0
    local t = math.clamp(along, 0, 1)
    return (mx - dx * t)^2 + (mz - dz * t)^2, along
end

local function ClearPath(from, to)
    return TheWorld.Pathfinder:IsClear(from.x, from.y, from.z, to.x, to.y, to.z,
        { ignorewalls = false, ignorecreep = true })
end

local function CoverPoint(cat, threat, owner, side)
    local origin, enemy = owner:GetPosition(), threat:GetPosition()
    local dx, dz = origin.x - enemy.x, origin.z - enemy.z
    local length = math.sqrt(dx * dx + dz * dz)
    if length < 1 or not OwnerCanTake(owner, 0) then return end
    dx, dz = dx / length, dz / length
    local pack, from = CollectThreatPack(cat, threat, owner), cat:GetPosition()
    local reserve, armor = 0, {}
    for _, mob in ipairs(pack) do
        local damage = mob.components.combat.defaultdamage or 0
        -- A pursuer can change targets when it gets close to Yuna. Reserve
        -- enough health for a volley even if Kitty currently has the aggro.
        if damage > 0 then reserve = reserve + OwnerDamage(owner, { mob = mob, dmg = damage }, 1, armor) end
    end
    if not OwnerCanTake(owner, reserve) then return end
    local function SidePoint(sign)
        local point = Vector3(origin.x + dx * .85 - sign * dz * 3.5, 0, origin.z + dz * .85 + sign * dx * 3.5)
        local owner_clear, along = SegmentDistanceSq(from, point, origin)
        if (along > 0 and owner_clear < 4) or not TheWorld.Map:IsPassableAtPoint(point:Get()) or not ClearPath(from, point) then return end
        for _, mob in ipairs(pack) do
            local combat = mob.components.combat
            local danger = (combat.hitrange or combat.attackrange or 2.5) + .5
            local distance, intercept = SegmentDistanceSq(from, point, mob:GetPosition())
            if mob:GetDistanceSqToPoint(point) <= danger * danger or (intercept > 0 and distance <= danger * danger) then return end
        end
        return point
    end
    if side then return SidePoint(side), side end
    local left, right = SidePoint(1), SidePoint(-1)
    if left and (not right or cat:GetDistanceSqToPoint(left) <= cat:GetDistanceSqToPoint(right)) then return left, 1 end
    return right, -1
end

local function TryCover(cat, threat, owner)
    local profile = Profile(cat)
    if not CanAssistOwner(profile) or cat._yuna_rejoined or not BattleTarget(threat) then return false end
    if cat._yuna_cover then
        local cover = cat._yuna_cover
        local advantage, can_cover = HasHealthAdvantage(cat, threat, cover.owner)
        return cover.threat == threat and OwnerCanSupport(cat, cover.owner) and OwnerFighting(cover.owner, threat)
            and (advantage or can_cover)
    end
    if cat.components.combat.target ~= threat or GetTime() < (cat._yuna_cover_ready or 0)
        or not OwnerFighting(owner, threat) or RecentSupport(cat, threat, owner) <= 0 then return false end
    local _, can_cover = HasHealthAdvantage(cat, threat, owner)
    if not can_cover then return false end
    local point, side = CoverPoint(cat, threat, owner)
    local locomotor = cat.components.locomotor
    if not point or cat:GetDistanceSqToPoint(point) > (locomotor:GetWalkSpeed() * 2.4)^2 then return false end
    cat._yuna_cover = { owner = owner, threat = threat, side = side, expires = GetTime() + 3 }
    cat._yuna_cover_ready = GetTime() + 6
    SyncRetreatSpeed(cat)
    return true
end

local function FallBack(cat, threat, owner)
    if not TryCover(cat, threat, owner) then Flee(cat, threat, owner) end
end

local function StepCover(cat)
    local cover, profile = cat._yuna_cover, Profile(cat)
    local threat, owner = cover.threat, cover.owner
    if not CanAssistOwner(profile) or cat._yuna_pilot or cat._yuna_move or cat._yuna_homebound
        or cat._yuna_den_home or cat.components.combat.target ~= threat or not BattleTarget(threat) then
        ClearCover(cat)
        return
    end
    if not OwnerCanSupport(cat, owner) or not OwnerFighting(owner, threat) then Flee(cat, threat, owner); return end
    local advantage, can_cover, clear = HasHealthAdvantage(cat, threat, owner)
    if clear then
        cat._yuna_rejoined = true
        ClearCover(cat)
        return
    end
    if (not advantage and not can_cover) or GetTime() >= cover.expires then Flee(cat, threat, owner); return end
    local point, side = CoverPoint(cat, threat, owner, cover.side)
    if not point then point, side = CoverPoint(cat, threat, owner, -cover.side) end
    if not point then Flee(cat, threat); return end
    cover.side = side
    if cat.sg:HasStateTag("busy") then return end
    local locomotor = cat.components.locomotor
    if cat:GetDistanceSqToPoint(point) > 1 then MoveTravel(cat, cover, point)
    else locomotor:Stop(); cover.destination = nil end
end

local function StopRetreat(cat)
    cat._yuna_bond.retreating = nil
    cat._yuna_homebound, cat._yuna_retreat_fight, cat._yuna_home_detour = nil, nil, nil
    cat._yuna_evade_target, cat._yuna_evade_until, cat._yuna_pending_retreat = nil, nil, nil
    if cat._yuna_travel and cat._yuna_travel.kind == "home" then ClearTravel(cat) end
    if cat.ClearBufferedAction then cat:ClearBufferedAction() end
    cat.components.locomotor:Stop()
    SyncRetreatSpeed(cat)
end

local function JoinFight(cat, owner, target, ordered)
    local combat = cat.components.combat
    cat._yuna_duel_target, cat._yuna_duel_owner = target, owner
    cat._yuna_rejoined = not ordered or nil
    cat._yuna_self_defense = nil
    if ordered then cat._yuna_rally = { owner = owner, target = target } end
    combat:SetTarget(target)
    return combat.target == target
end

StartOpportunity = function(cat, threat, owner)
    local fight = { target = threat, owner = owner, ready = GetTime() + .8 }
    cat._yuna_retreat_fight = fight
    local task
    task = cat:DoPeriodicTask(.25, function(inst)
        if inst._yuna_retreat_fight ~= fight or not IsRetreating(inst) or not BattleTarget(threat)
            or not Bond.IsYuna(owner) or inst._yuna_den_home or IsEnteringHome(inst) then
            if inst._yuna_retreat_fight == fight then inst._yuna_retreat_fight = nil end
            task:Cancel()
            return
        end
        if GetTime() < fight.ready or not OwnerCanSupport(inst, owner) or not OwnerFighting(owner, threat)
            or not inst:IsNear(threat, 6) or not inst.components.combat:CanTarget(threat) then return end
        local _, _, clear = HasHealthAdvantage(inst, threat, owner)
        if not clear then return end
        task:Cancel()
        StopRetreat(inst)
        if not JoinFight(inst, owner, threat, false) then Flee(inst, threat, owner) end
    end)
end

local function GetTravelOwner(cat)
    local travel = cat._yuna_travel
    if Bond.IsYuna(travel.owner) and not travel.owner._yuna_burrow then return travel.owner end
    for _, player in ipairs(AllPlayers) do
        if player.userid == GetOwner(cat) and Bond.IsYuna(player) and not player._yuna_burrow then
            travel.owner = player
            return player
        end
    end
end

ClearTravel = function(cat)
    if not cat._yuna_travel then return end
    FollowRoute.Cancel(cat._yuna_travel)
    cat._yuna_travel = nil
    cat.components.locomotor:Stop()
    SyncRetreatSpeed(cat)
end

StartTravel = function(cat, kind, owner, point, forced)
    if cat._yuna_travel then FollowRoute.Cancel(cat._yuna_travel) end
    cat._yuna_travel = { kind = kind, owner = owner, point = point, forced = forced }
    cat.components.follower:StopFollowing()
    local state = cat.sg and cat.sg.currentstate and cat.sg.currentstate.name
    if state and (state == "hiss" or state:sub(1, 8) == "hairball") then
        if cat.ClearBufferedAction then cat:ClearBufferedAction() end
        if state == "hiss" then cat.hiss = false end
        if state:sub(1, 8) == "hairball" then cat.last_hairball_time = GetTime() end
        cat.sg:GoToState("idle")
    end
    local sleeper = cat.components.sleeper
    if sleeper and sleeper:IsAsleep() then sleeper:WakeUp() end
    SyncRetreatSpeed(cat)
end

local function SpawnShelter(cat)
    local portal
    for _, inst in pairs(Ents) do
        if inst:IsValid() and inst:HasTag("multiplayer_portal")
            and (not portal or cat:GetDistanceSqToInst(inst) < cat:GetDistanceSqToInst(portal)) then portal = inst end
    end
    if not portal then return end
    local origin, from = portal:GetPosition(), cat:GetPosition()
    local offset = FindWalkableOffset(origin, math.atan2(origin.z - from.z, from.x - origin.x), 3, 12, true, false)
    return offset and origin + offset or nil
end

local function SetShelter(cat, point)
    local profile = Profile(cat)
    profile.order, profile.shelter, profile.x, profile.z = "stay", true, point.x, point.z
    StartTravel(cat, "spawn", nil, point)
end

MoveTravel = function(cat, travel, point)
    if not travel.destination or travel.destination:DistSq(point) > 1 or GetTime() >= (travel.retry or 0) then
        travel.destination, travel.retry = point, GetTime() + 2
        cat.components.locomotor:GoToPoint(point, nil, true)
    end
end

local AvoidEnemyOnRoute

local function StepRetreatRoute(cat, travel, target)
    FollowRoute.RestrictMovement(cat, travel)
    local point, blocked = FollowRoute.Step(cat, travel, target, true)
    if point then MoveTravel(cat, travel, AvoidEnemyOnRoute(cat, travel, point, true)) end
    local owner = blocked and GetTravelOwner(cat)
    if owner then Say(owner, L.collar_retreat_blocked:format(Profile(cat).name or L.collar_catcoon)) end
end

StepTravel = function(cat)
    local travel = cat._yuna_travel
    if cat.sg:HasStateTag("busy") then return end
    if not travel then cat.components.locomotor:Stop(); return end
    if cat._yuna_den_home then Companion.DepartRoom(cat); return end
    if travel.kind == "spawn" then
        if cat:GetDistanceSqToPoint(travel.point) <= 1.5^2
            and (not TUNING.YUNA_CATCOON_LONG_FOLLOW or FollowRoute.DrySegment(cat:GetPosition(), travel.point, 0)) then
            ClearTravel(cat)
        elseif TUNING.YUNA_CATCOON_LONG_FOLLOW then
            StepRetreatRoute(cat, travel, travel.point)
        else
            MoveTravel(cat, travel, travel.point)
        end
        return
    end
    if travel.kind == "roam" then
        local home = cat.components.homeseeker and cat.components.homeseeker.home
        if not home or not home:IsValid() or home:HasAnyTag("burnt", "fire") or cat:IsNear(home, 14) then
            ClearTravel(cat)
        else
            MoveTravel(cat, travel, home:GetPosition())
        end
        return
    end
    if travel.kind == "home" then
        local home = cat.components.homeseeker and cat.components.homeseeker.home
        if TUNING.YUNA_CATCOON_LONG_FOLLOW and home and home:IsValid() and not home:HasAnyTag("burnt", "fire") then
            local goal = home:GetPosition()
            if cat:IsNear(home, 3.0) and FollowRoute.DrySegment(cat:GetPosition(), goal, 0) then
                FollowRoute.RestrictMovement(cat, travel)
                cat:PushBufferedAction(BufferedAction(cat, home, ACTIONS.GOHOME))
            else
                StepRetreatRoute(cat, travel, home)
            end
            return
        end
        cat._yuna_homebound, cat._yuna_bond.retreating = nil, nil
        local point = SpawnShelter(cat)
        if point then SetShelter(cat, point) else ClearTravel(cat) end
        return
    end
    if travel.kind == "rescue" then
        local owner, target = GetTravelOwner(cat), travel.target
        if not owner or not BattleTarget(target) or not IsOwnerThreat(target, owner)
            or not HasHealthAdvantage(cat, target, owner) then
            ClearTravel(cat)
            if owner and Profile(cat) and Profile(cat).order == "follow" then
                Bond.MaintainLoyalty(cat, owner)
            end
            return
        end
        if cat:IsNear(target, 10) and cat.components.combat:CanTarget(target) then
            ClearTravel(cat)
            cat._yuna_duel_target, cat._yuna_duel_owner = target, owner
            cat._yuna_self_defense = nil
            cat.components.combat:SetTarget(target)
            return
        end
        MoveTravel(cat, travel, target:GetPosition())
        return
    end
    local owner = GetTravelOwner(cat)
    if not owner then
        FollowRoute.Cancel(travel)
        cat.components.locomotor:Stop()
        travel.destination = nil
        return
    end
    local extended_follow = travel.kind == "follow" and TUNING.YUNA_CATCOON_LONG_FOLLOW
    if not cat:IsNear(owner, travel.forced and 6 or 4) or (extended_follow and not FollowRoute.CanArrive(cat, owner)) then
        if extended_follow then
            local point, blocked = FollowRoute.Step(cat, travel, owner)
            if point then MoveTravel(cat, travel, AvoidEnemyOnRoute(cat, travel, point, false)) end
            if blocked and not travel.auto then Say(owner, L.collar_follow_blocked:format(Profile(cat).name or L.collar_catcoon)) end
        else
            MoveTravel(cat, travel, owner:GetPosition())
        end
        return
    end
    Profile(cat).called = nil
    ClearTravel(cat)
    local fight = owner._yuna_active_fight
    local target = fight and fight.target
    if target then
        if travel.forced and BattleTarget(target) and OwnerFighting(owner, target) and cat:IsNear(target, 10)
            and cat.components.combat:CanTarget(target) then
            JoinFight(cat, owner, target, true)
        elseif IsBossTarget(target) and BossCanEngage(cat, target, owner) and cat:IsNear(target, 12)
            and cat.components.combat:CanTarget(target) then
            JoinFight(cat, owner, target, false)
        end
    end
    Bond.MaintainLoyalty(cat, owner)
end

local function DetourHome(cat)
    local home = cat.components.homeseeker and cat.components.homeseeker.home
    local owner = cat._yuna_retreat_owner
    if not cat._yuna_homebound or not home or not home:IsValid() or not Bond.IsYuna(owner)
        or owner._yuna_burrow or not cat:IsNear(owner, 9) then return end
    local from, to, origin = cat:GetPosition(), home:GetPosition(), owner:GetPosition()
    local distance, along = SegmentDistanceSq(from, to, origin)
    local radius = OwnerCanTake(owner, 30) and 1.6 or 3.5
    if along <= 0 or along >= 1 or distance >= radius^2 then return end
    local dx, dz = to.x - from.x, to.z - from.z
    local length = math.sqrt(dx * dx + dz * dz)
    for _, sign in ipairs({ 1, -1 }) do
        local x = from.x - dz / length * (radius + 1) * sign
        local z = from.z + dx / length * (radius + 1) * sign
        local point = Vector3(x, 0, z)
        if TheWorld.Map:IsPassableAtPoint(point:Get()) and ClearPath(from, point)
            and (not TUNING.YUNA_CATCOON_LONG_FOLLOW or not cat._yuna_travel
                or cat._yuna_travel.kind ~= "home" or FollowRoute.DrySegment(from, point)) then return point end
    end
end

AvoidEnemyOnRoute = function(cat, travel, dest, strict)
    if not TUNING.YUNA_CATCOON_LONG_FOLLOW or not dest or not TheSim or not TheSim.FindEntities then
        return dest
    end
    local from = cat:GetPosition()
    local dx, dz = dest.x - from.x, dest.z - from.z
    local length = math.sqrt(dx * dx + dz * dz)
    if length < 1 then return dest end
    local owner = GetTravelOwner(cat)
    local threats = TheSim:FindEntities(from.x, 0, from.z, 8, { "_combat" }, { "INLIMBO", "player", "companion", "FX", "NOCLICK" })
    local best, best_dsq, best_pos, best_radius
    for _, ent in ipairs(threats) do
        if ent ~= cat and ent.IsValid and ent:IsValid()
            and ent.components.health and not ent.components.health:IsDead() then
            local target = ent.components.combat and ent.components.combat.target
            if ent:HasAnyTag("hostile", "monster", "epic") or target == cat or (owner and target == owner) then
                local pos = ent:GetPosition()
                local radius = ent:HasTag("epic") and 5.5 or 4.0
                local distance, along = SegmentDistanceSq(from, dest, pos)
                if along > 0 and along < 1 and distance < radius * radius and cat:IsNear(ent, radius + 3) then
                    local dsq = from:DistSq(pos)
                    if not best_dsq or dsq < best_dsq then
                        best, best_dsq, best_pos, best_radius = ent, dsq, pos, radius
                    end
                end
            end
        end
    end
    if not best then return dest end
    local px, pz = -dz / length, dx / length
    local side = ((best_pos.x - from.x) * px + (best_pos.z - from.z) * pz) >= 0 and -1 or 1
    local step = best_radius + 1.5
    for _, sign in ipairs({ side, -side }) do
        local point = Vector3(from.x + px * step * sign, 0, from.z + pz * step * sign)
        if TheWorld.Map:IsPassableAtPoint(point:Get()) and ClearPath(from, point)
            and (not strict or (TheWorld.Map:IsLandTileAtPoint(point:Get()) and FollowRoute.DrySegment(from, point))) then
            return point
        end
    end
    return dest
end

SurfaceOrder = function(player, command, expected)
    if (command ~= "follow" and command ~= "retreat" and command ~= "free") or not Bond.IsYuna(player) or player._yuna_burrow
        or TheWorld:HasTag("cave") then return end
    local cat = TheWorld._yuna_companions and TheWorld._yuna_companions[player.userid]
    if not IsLivingCompanion(cat, player.userid) or (expected and expected ~= cat)
        or not Profile(cat) or cat._yuna_pilot or cat._yuna_move or cat:IsInLimbo() then return end
    local now = GetTime()
    if player._yuna_surface_order_at and now - player._yuna_surface_order_at < 0.6 then return end
    local trust_bond = cat._yuna_bond
    local trust_record = trust_bond and trust_bond.owner and trust_bond.players and trust_bond.players[trust_bond.owner]
    if command == "follow" and (not trust_record or (trust_record.trust or 0) <= 60) then
        player._yuna_surface_order_at = now
        Say(player, L.collar_call_trust:format(Profile(cat).name or L.collar_catcoon))
        return
    end
    local travel = cat._yuna_travel
    local rally = ActiveRally(cat)
    if command == "follow" and travel and travel.kind == "follow" then
        if travel.auto then
            travel.auto = nil
            if TUNING.YUNA_CATCOON_LONG_FOLLOW and FollowRoute.Retry(travel, player) then
                player._yuna_surface_order_at = now
                Say(player, L.collar_call_say:format(Profile(cat).name or L.collar_catcoon))
                StepTravel(cat)
            elseif travel.follow_route and travel.follow_route.wait_goal then
                player._yuna_surface_order_at = now
                Say(player, L.collar_follow_blocked:format(Profile(cat).name or L.collar_catcoon))
            end
        elseif TUNING.YUNA_CATCOON_LONG_FOLLOW and FollowRoute.Retry(travel, player) then
            player._yuna_surface_order_at = now
            Say(player, L.collar_call_say:format(Profile(cat).name or L.collar_catcoon))
            StepTravel(cat)
        end
        return true
    end
    if command == "follow" and rally and CanContinueDuel(cat, rally.target) then return true end
    if command == "follow" and cat.prefab ~= "catcoonden" and Profile(cat).order == "follow"
        and CombatMode(Profile(cat)) ~= "peace"
        and not travel and not Profile(cat).shelter and not IsRetreating(cat)
        and not cat._yuna_homebound and not cat._yuna_cover and not IsEnteringHome(cat)
        and not (cat.components.combat and cat.components.combat.target) and not cat._yuna_duel_target
        and not (cat.components.sleeper and cat.components.sleeper:IsAsleep())
        and cat.components.follower and cat.components.follower.leader == player
        and cat:IsNear(player, 4) then
        local fight = player._yuna_active_fight
        local target = fight and fight.target
        if IsBossTarget(target) and BossCanEngage(cat, target, player) and cat:IsNear(target, 12)
            and cat.components.combat:CanTarget(target) then
            JoinFight(cat, player, target, false)
        end
        return true
    end
    if command == "retreat" and ((travel and (travel.kind == "home" or travel.kind == "spawn")) or Profile(cat).shelter) then
        local retry_target = travel and travel.kind == "spawn" and travel.point
            or (cat.components.homeseeker and cat.components.homeseeker.home)
        if travel and TUNING.YUNA_CATCOON_LONG_FOLLOW and FollowRoute.Retry(travel, retry_target) then
            player._yuna_surface_order_at = now
            StepTravel(cat)
        end
        return true
    end
    if command == "free" and Profile(cat).order == "free"
        and (not travel or travel.kind == "roam") and not Profile(cat).shelter and not IsRetreating(cat)
        and not cat._yuna_homebound and not cat._yuna_cover and not IsEnteringHome(cat) then
        return true
    end
    player._yuna_surface_order_at = now
    local name = Profile(cat).name or L.collar_catcoon
    if cat.prefab == "catcoonden" then
        if command == "retreat" then Say(player, L.collar_retreat_say:format(name)); return true end
        if command == "free" then
            local p = Profile(cat)
            p.order, p.x, p.z = "free", nil, nil
            Say(player, L.collar_free_say:format(name))
            return true
        end
        cat = Companion.ReleaseResident(cat)
        if not cat then Say(player, L.collar_call_blocked); return end
    end
    local profile, bond = Profile(cat), cat._yuna_bond
    local home = cat.components.homeseeker and cat.components.homeseeker.home
    local has_home = home and home:IsValid() and not home:HasAnyTag("burnt", "fire")
    local spawn = command == "retreat" and not has_home and SpawnShelter(cat) or nil
    if command == "retreat" and not has_home and not spawn then Say(player, L.collar_nohome); return end
    local interrupted = IsRetreating(cat) or cat._yuna_homebound or cat._yuna_cover
    local entering = IsEnteringHome(cat)
    ClearMenuWait(cat)
    ClearCover(cat)
    ClearTravel(cat)
    StopRetreat(cat)
    cat._yuna_rally, cat._yuna_rejoined = nil, nil
    cat._yuna_duel_target, cat._yuna_duel_owner, cat._yuna_self_defense = nil, nil, nil
    cat.components.combat:DropTarget()
    cat._yuna_den_follow = nil
    profile.called, profile.shelter, profile.x, profile.z = nil, nil, nil, nil
    if entering then cat.sg:GoToState("idle") end
    if command == "retreat" then
        Say(player, L.collar_retreat_say:format(name))
        profile.order = "home"
        if cat._yuna_den_home then
            bond.retreating = true
            Companion.GoingHome(cat, bond)
            cat._yuna_den_home.resident_exit_at = GetTime() + Routine.Wait(bond)
        else
            Flee(cat, nil, player, true)
            if has_home then StartTravel(cat, "home", player) else SetShelter(cat, spawn) end
        end
    elseif command == "free" then
        Say(player, L.collar_free_say:format(name))
        profile.order = "free"
        cat.components.follower:StopFollowing()
        local sleeper = cat.components.sleeper
        if sleeper and sleeper:IsAsleep() then sleeper:WakeUp() end
        if cat._yuna_den_home then
            Routine.Arrive(bond)
            cat._yuna_den_home.resident_exit_at = GetTime() + Routine.Wait(bond)
        else
            if has_home and cat.components.knownlocations and cat.components.knownlocations.RememberLocation then
                cat.components.knownlocations:RememberLocation("home", home:GetPosition())
            end
            Routine.Depart(bond)
            Routine.Outside(cat)
            if has_home and not cat._yuna_homebound and not cat:IsNear(home, 20) then
                StartTravel(cat, "roam", nil, home:GetPosition())
                StepTravel(cat)
            end
        end
    else
        Say(player, L.collar_call_say:format(name))
        profile.order, profile.called = "follow", true
        if CombatMode(profile) == "peace" then
            profile.hunt = false
            profile.mode = "support"
        end
        Routine.Depart(bond)
        cat:PushEvent("yuna_catcoon_retreat") -- put down any toy before leaving
        if cat._yuna_den_home then cat._yuna_den_home.resident_exit_at = GetTime() end
        StartTravel(cat, "follow", player, nil, interrupted and true)
        StepTravel(cat)
    end
    return true
end

function Companion.SurfaceOrder(player, command)
    return SurfaceOrder(player, command)
end

local function MaybeAutoFollowTravel(cat)
    if not TUNING.YUNA_CATCOON_LONG_FOLLOW or TheWorld:HasTag("cave") then
        if cat then cat._yuna_follow_stall = nil end
        return false
    end
    local bond = cat and cat._yuna_bond
    local profile = bond and bond.collar
    if not profile or profile.order ~= "follow" or profile.shelter
        or cat._yuna_travel or cat._yuna_pilot or cat._yuna_move or cat._yuna_den_home
        or cat._yuna_homebound or cat._yuna_cover or cat._yuna_menu_wait
        or bond.retreating or EvadeTarget(cat) ~= nil or IsEnteringHome(cat)
        or cat._yuna_duel_target or (cat.components.combat and cat.components.combat.target)
        or (cat.components.sleeper and cat.components.sleeper:IsAsleep())
        or (cat.sg and cat.sg:HasStateTag("busy")) then
        if cat then cat._yuna_follow_stall = nil end
        return false
    end
    local owner = cat.components.follower and cat.components.follower:GetLeader()
    if not (owner and owner:IsValid() and Bond.IsYuna(owner) and owner.userid == bond.owner) then
        owner = nil
        for _, player in ipairs(AllPlayers) do
            if player.userid == bond.owner and Bond.IsYuna(player) then
                owner = player
                break
            end
        end
    end
    if not owner or not owner:IsValid() or owner._yuna_burrow or owner:HasTag("playerghost")
        or not (owner.components.health and not owner.components.health:IsDead()) then
        cat._yuna_follow_stall = nil
        return false
    end
    if cat:IsNear(owner, 10) then
        cat._yuna_follow_stall = nil
        return false
    end
    local now = GetTime()
    local stall = cat._yuna_follow_stall
    if stall and now < stall.next_sample then return false end
    local owner_pos = owner:GetPosition()
    if not FollowRoute.IsLand(owner_pos) then
        cat._yuna_follow_stall = nil
        return false
    end
    local pos = cat:GetPosition()
    if not stall or pos:DistSq(stall.anchor) >= 2.0 * 2.0 then
        cat._yuna_follow_stall = { anchor = pos, since = now, next_sample = now + .5 }
        return false
    end
    stall.next_sample = now + .5
    if now - stall.since < 2.5 then return false end
    local pathcaps = cat.components.locomotor and cat.components.locomotor.pathcaps
    if pos:DistSq(owner_pos) > 36 * 36 or not FollowRoute.IsClear(pos, owner_pos, pathcaps) then
        cat._yuna_follow_stall = nil
        StartTravel(cat, "follow", owner)
        cat._yuna_travel.auto = true
        cat._yuna_travel.follow_route = { last_progress = now, attempts = 0, plan = true }
        return true
    end
    return false
end

Companion.MaybeAutoFollowTravel = MaybeAutoFollowTravel

function Companion.ConfigureBrain(brain)
    local cat, root = brain.inst, brain.bt.root
    local evade = WhileNode(function()
        return not cat._yuna_homebound and not cat._yuna_pilot and EvadeTarget(cat) ~= nil
    end, "Avoid dangerous enemy", RunAway(cat, { getfn = EvadeTarget }, 14, 16))
    evade.parent = root
    table.insert(root.children, math.min(4, #root.children + 1), evade)

    local wait_menu = WhileNode(function()
        return MenuWaitOwner(cat) ~= nil
    end, "Wait while collar menu is open", FaceEntity(cat, MenuWaitOwner, function(inst, target)
        return MenuWaitOwner(inst) == target
    end))
    wait_menu.parent = root
    table.insert(root.children, math.min(5, #root.children + 1), wait_menu)

    local cover = WhileNode(function() return cat._yuna_cover ~= nil end,
        "Regroup with Yuna", ActionNode(function() StepCover(cat) end))
    cover.parent = root
    table.insert(root.children, math.min(4, #root.children + 1), cover)

    local travel = WhileNode(function()
        local profile, order = Profile(cat), cat._yuna_travel
        if not profile or cat._yuna_pilot or cat._yuna_move then return false end
        if cat._yuna_den_home then return order ~= nil and order.kind == "follow" end
        if order and order.kind == "home" then
            if TUNING.YUNA_CATCOON_LONG_FOLLOW then return true end
            local home = cat.components.homeseeker and cat.components.homeseeker.home
            return not home or not home:IsValid() or home:HasAnyTag("burnt", "fire")
        end
        if order ~= nil or profile.shelter == true then return true end
        return MaybeAutoFollowTravel(cat)
    end, "Walk to the owner or shelter", ActionNode(function() StepTravel(cat) end))
    travel.parent = root
    table.insert(root.children, math.min(4, #root.children + 1), travel)

    local point
    local detour = WhileNode(function()
        point = not cat._yuna_pilot and not cat._yuna_den_home and DetourHome(cat) or nil
        if not point then cat._yuna_home_detour = nil end
        return point ~= nil
    end, "Walk around Yuna on the way home", ActionNode(function()
        if point and not cat.sg:HasStateTag("busy") then
            cat._yuna_home_detour = cat._yuna_home_detour or {}
            MoveTravel(cat, cat._yuna_home_detour, point)
        end
    end))
    detour.parent = root
    table.insert(root.children, math.min(4, #root.children + 1), detour)

    local stop = WhileNode(function()
        local profile = Profile(cat)
        return profile and profile.order == "stay" and not cat._yuna_homebound
            and not cat._yuna_move and not cat._yuna_pilot and not cat._yuna_den_home
    end, "Wait by the spot Yuna picked", Wander(cat, function()
        local profile = Profile(cat)
        if not profile or profile.x == nil or profile.z == nil then return nil end
        return Vector3(profile.x, 0, profile.z)
    end, 2))
    stop.parent = root
    local follow_idx, hairball_idx, chase_idx
    for i, node in ipairs(root.children) do
        if node.name == "ChaseAndAttack" and chase_idx == nil then
            chase_idx = i
        elseif node.children and node.children[1] and node.children[1].name == "hairball"
            and node.children[1].fn and hairball_idx == nil then
            hairball_idx = i
            local cond = node.children[1].fn
            node.children[1].fn = function(...)
                local bond = cat._yuna_bond
                if bond and bond.owner and not cat._yuna_pilot
                    and (cat._yuna_travel ~= nil or cat._yuna_cover ~= nil or cat._yuna_duel_target ~= nil
                        or (cat.components.combat and cat.components.combat.target ~= nil)
                        or bond.retreating or cat._yuna_homebound) then
                    return false
                end
                return cond(...)
            end
        elseif node.children and node.children[1]
            and (node.children[1].name == "GoingHome" or node.children[1].name == "DepositInv")
            and node.children[1].fn then
            local cond = node.children[1].fn
            node.children[1].fn = function(...)
                local profile = Profile(cat)
                if profile and not cat._yuna_pilot and profile.order ~= "free" then
                    return false
                end
                return cond(...)
            end
        elseif node.name == "Follow" and follow_idx == nil then
            local base_target = node.target_dist or 6
            local base_max = node.max_dist or 25
            local function IsYunaFollower(inst)
                local leader = inst.components.follower and inst.components.follower:GetLeader()
                return Bond.IsYuna(leader) and inst._yuna_bond ~= nil
            end
            node.target_dist_fn = function(inst)
                return IsYunaFollower(inst) and 4 or base_target
            end
            node.max_dist_fn = function(inst)
                return IsYunaFollower(inst) and 8 or base_max
            end
            follow_idx = i
        elseif node.name == "play" and node.getactionfn ~= nil then
            local get_play = node.getactionfn
            node.getactionfn = function(inst, ...)
                local profile = Profile(inst)
                local tamed = inst._yuna_bond and inst._yuna_bond.owner and not inst._yuna_pilot
                if tamed and profile and profile.order ~= "free"
                    and inst.components.inventory and inst.components.inventory:IsFull() then
                    return nil
                end
                local action = get_play(inst, ...)
                if action and tamed and IsDomesticHomeCreature(action.target) then
                    action = nil
                end
                if action == nil and tamed
                    and not (inst.sg and inst.sg.HasStateTag and inst.sg:HasStateTag("busy"))
                    and not (inst.hairball_friend_interval and inst.hairball_friend_interval <= 5)
                    and inst.components.inventory and not inst.components.inventory:IsFull()
                    and FindEntity ~= nil and ACTIONS ~= nil and ACTIONS.CATPLAYGROUND ~= nil
                    and BufferedAction ~= nil then
                    local now = GetTime()
                    local meat = FindEntity(inst, TUNING.CATCOON_TARGET_DIST or 25, function(item)
                        return item.prefab == "monstermeat"
                            and (item._yuna_catcoon_play_cd or 0) <= now
                            and item.components.inventoryitem and item.components.inventoryitem.canbepickedup
                            and (item.components.bait == nil or item.components.bait.trap == nil)
                            and (not item.IsOnPassablePoint or item:IsOnPassablePoint())
                    end, { "monstermeat" }, PLAY_NO_TAGS)
                    if meat ~= nil then
                        meat._yuna_catcoon_play_cd = now + MONSTERMEAT_PLAY_COOLDOWN
                        return BufferedAction(inst, meat, ACTIONS.CATPLAYGROUND)
                    end
                end
                return action
            end
        end
    end
    if follow_idx ~= nil then
        table.insert(root.children, follow_idx, stop)
    end
    if hairball_idx ~= nil and chase_idx ~= nil and chase_idx > hairball_idx then
        local chase_node = table.remove(root.children, chase_idx)
        table.insert(root.children, hairball_idx, chase_node)
    end
end

local function CheckPreemptiveDanger(cat)
    if not cat or not cat:IsValid() or not TheSim or not TheSim.FindEntities or not cat.Transform then return end
    local bond = cat._yuna_bond
    if not bond or not bond.owner or cat._yuna_pilot or cat._yuna_den_home or cat._yuna_move
        or (cat.IsInLimbo and cat:IsInLimbo()) then return end
    local health = cat.components and cat.components.health
    if not health or health:IsDead() then return end
    local profile = bond.collar
    if bond.retreating or cat._yuna_homebound or EvadeTarget(cat) ~= nil or IsEnteringHome(cat)
        or (profile and profile.shelter) or ActiveRally(cat) ~= nil then return end
    local owner = NearbyOwner(cat)
    local x, _, z = cat.Transform:GetWorldPosition()

    -- Pass 1: Nearby hostile or targeting Boss (epic within 10u).
    for _, boss in ipairs(TheSim:FindEntities(x, 0, z, 10, { "epic", "_combat" }, { "INLIMBO", "player", "companion", "dead" })) do
        local b_health = boss.components and boss.components.health
        local b_combat = boss.components and boss.components.combat
        if boss ~= cat and boss:IsValid() and b_health and not b_health:IsDead()
            and b_combat and (b_combat.defaultdamage or 0) > 0 then
            local threatening = b_combat.target == cat
                or (owner ~= nil and b_combat.target == owner)
                or (boss:HasTag("hostile") and cat:IsNear(boss, 8))
            if threatening and not BossCanEngage(cat, boss, owner) then
                Flee(cat, boss, owner)
                return
            end
        end
    end

    -- Pass 2: Any attacker targeting Kitty within 8u that it cannot win against, cannot fight (e.g. angry Bee Box bees), or in Peaceful.
    for _, mob in ipairs(TheSim:FindEntities(x, 0, z, 8, { "_health", "_combat" }, { "INLIMBO", "player", "structure", "wall", "notarget", "epic", "dead" })) do
        local m_health = mob.components and mob.components.health
        local m_combat = mob.components and mob.components.combat
        if mob ~= cat and mob:IsValid() and m_health and not m_health:IsDead()
            and m_combat and m_combat.target == cat and (m_combat.defaultdamage or 0) > 0 then
            if IsDomesticHomeCreature(mob) or not CanAssistOwner(profile) or not BattleTarget(mob) or not HasHealthAdvantage(cat, mob, owner) then
                Flee(cat, mob, owner)
                return
            end
        end
    end
end

Companion._CheckPreemptiveDanger = CheckPreemptiveDanger
Companion._StepTravel = StepTravel

function Companion.Attach(cat)
    if cat.components.named == nil then cat:AddComponent("named") end
    cat:ListenForEvent("death", function(inst)
        if inst._yuna_collar_awake then
            inst._yuna_collar_awake = nil
            inst.entity:SetCanSleep(true)
        end
    end)
    EnsureWorldKillHook()
    local combat = cat.components.combat
    local targetfn, calc = combat.targetfn, combat.CalcDamage
    local set_target, keep_target, attack = combat.SetTarget, combat.keeptargetfn, combat.DoAttack
    local function SwitchCombatTarget(target, owner)
        if ActiveRally(cat) then return end
        local previous_duel = cat._yuna_duel_target
        if previous_duel or not IsPrey(target) then
            cat._yuna_duel_target = target
        end
        combat:SetTarget(target)
        if combat.target ~= target then
            cat._yuna_duel_target = previous_duel
        elseif previous_duel == nil and cat._yuna_duel_target ~= nil then
            cat._yuna_duel_owner = owner
            cat._yuna_self_defense = CanHuntPrey(Profile(cat)) and true or nil
        end
    end
    combat.targetfn = function(inst, ...)
        local bond, profile = inst._yuna_bond, Profile(inst)
        if not bond or not bond.owner then return targetfn and targetfn(inst, ...) end
        if inst._yuna_pilot or bond.retreating or EvadeTarget(inst) or inst._yuna_travel
            or (profile and profile.shelter) then return end
        if inst._yuna_duel_target and combat.target == inst._yuna_duel_target then return end
        if not profile then
            local prey = targetfn and targetfn(inst, ...)
            return IsPrey(prey) and prey or nil
        end
        if CanHuntPrey(profile) and profile.order ~= "home" and not inst._yuna_homebound and not inst._yuna_move
            and not inst._yuna_fetch_ball and not inst._yuna_den_home and MenuWaitOwner(inst) == nil then
            local owner = NearbyOwner(inst)
            local follow_mode = profile.order == "follow"
            local leash_owner = follow_mode and (owner or FindLivingOwner(inst)) or nil
            if follow_mode and (not leash_owner or not NearOwnerOrHost(inst, leash_owner, 10)) then return end
            local now = GetTime()
            return FindEntity(inst, 12, function(target)
                return IsPrey(target) and combat:CanTarget(target)
                    and (target._yuna_hunt_skip_until or 0) <= now
                    and (not follow_mode or NearOwnerOrHost(target, leash_owner, 10))
                    and (not IsDangerousAttacker(target) or HasHealthAdvantage(inst, target, owner))
            end, { "_health" }, DO_NOT_HUNT, PREY)
        end
    end
    combat.SetTarget = function(self, target)
        local bond = cat._yuna_bond
        if target and bond and bond.owner and not cat._yuna_pilot then
            if cat._yuna_cover and target ~= cat._yuna_cover.threat then return end
            if bond.retreating or EvadeTarget(cat) or IsEnteringHome(cat) or cat._yuna_travel then return end
            local profile = bond.collar
            if profile and (profile.shelter or (not CanAssistOwner(profile) and not ActiveRally(cat))) then return end
            if target ~= cat._yuna_duel_target
                and (cat._yuna_duel_target or (profile ~= nil and not CanHuntPrey(profile)) or not IsPrey(target)) then return end
        end
        return set_target(self, target)
    end
    combat.keeptargetfn = function(inst, target)
        if not inst._yuna_pilot and target == inst._yuna_duel_target
            and not CanContinueDuel(inst, target) then
            if IsBossTarget(target) then
                inst._yuna_pending_retreat = target
                return false
            end
            if TryCover(inst, target, inst._yuna_duel_owner or NearbyOwner(inst)) then return true end
            -- Combat emits droppedtarget after clearing its target. Commit the
            -- retreat there, before the ordinary duel cleanup can discard it.
            inst._yuna_pending_retreat = BattleTarget(target) and target or nil
            return false
        end
        if not inst._yuna_pilot and target ~= inst._yuna_duel_target and IsPrey(target) then
            local profile = Profile(inst)
            if profile and profile.order == "follow" then
                local owner = FindLivingOwner(inst)
                if not owner or not NearOwnerOrHost(inst, owner, 14) then
                    target._yuna_hunt_skip_until = GetTime() + 5
                    return false
                end
            end
        end
        return not keep_target or keep_target(inst, target)
    end
    combat.DoAttack = function(self, target, ...)
        local bond = cat._yuna_bond
        local victim = target or self.target
        if bond and bond.owner and not cat._yuna_pilot then
            if cat._yuna_cover or bond.retreating or EvadeTarget(cat) or IsEnteringHome(cat) or cat._yuna_travel then return end
            local profile = bond.collar
            local rally = ActiveRally(cat)
            if profile and (profile.shelter or (not CanAssistOwner(profile) and not rally)) then return end
            if victim then
                if CombatMode(profile) == "support" and not rally and victim ~= cat._yuna_duel_target then return end
                if victim == cat._yuna_duel_target or not IsPrey(victim) then
                    if victim ~= cat._yuna_duel_target then return end
                    if not CanContinueDuel(cat, victim) then
                        if IsBossTarget(victim) then Flee(cat, victim, cat._yuna_duel_owner or NearbyOwner(cat))
                        elseif BattleTarget(victim) then FallBack(cat, victim, cat._yuna_duel_owner or NearbyOwner(cat)) end
                        return
                    end
                elseif IsDangerousAttacker(victim) and not HasHealthAdvantage(cat, victim, NearbyOwner(cat)) then
                    if BattleTarget(victim) then FallBack(cat, victim, NearbyOwner(cat)) end
                    return
                end
            end
            -- The stategraph can pass nil for a committed hit. Resolve it
            -- before evaluating the next target and let kill events run first.
            local function FinishAttack(...)
                if victim and self.target == victim and BattleTarget(victim) then
                    local owner = cat._yuna_duel_owner or NearbyOwner(cat)
                    local best = PickBestTarget(cat, victim, owner)
                    if best ~= victim then SwitchCombatTarget(best, owner) end
                end
                return ...
            end
            return FinishAttack(attack(self, victim, ...))
        end
        return attack(self, target, ...)
    end
    combat.CalcDamage = function(self, target, ...)
        local damage, special = calc(self, target, ...)
        local bond = cat._yuna_bond
        if Profile(cat) and not cat._yuna_pilot and IsPrey(target)
            and bond and bond.players and Personality(bond.players[bond.owner]) == "hunter" then
            damage = damage * 1.2
        end
        return damage, special
    end
    if cat.sg ~= nil and cat.sg.GoToState ~= nil then
        local go_to_state = cat.sg.GoToState
        cat.sg.GoToState = function(sg, statename, params, ...)
            local bond = cat._yuna_bond
            if bond and bond.owner and not cat._yuna_pilot and not cat._yuna_move
                and not (cat.components.health and cat.components.health:IsDead()) then
                if IsEnteringHome(cat) and GOHOME_INTERRUPT_STATES[statename] then
                    if statename == "hiss" then cat.hiss = false end
                    return
                end
                if statename == "hiss"
                    and (bond.retreating or cat._yuna_homebound or cat._yuna_travel or EvadeTarget(cat) ~= nil) then
                    cat.hiss = false
                    return
                end
            end
            return go_to_state(sg, statename, params, ...)
        end
    end
    cat:ListenForEvent("newcombattarget", SyncRetreatSpeed)
    cat:ListenForEvent("onhitother", function(inst, data)
        local owner_id = GetOwner(inst)
        local target = data and data.target
        if not owner_id or inst._yuna_pilot or not target or not target:IsValid() then return end
        local dealt = data and (data.damageresolved ~= nil and data.damageresolved or data.damage)
        if dealt ~= nil and dealt <= 0 then return end
        target._yuna_catcoon_hits = target._yuna_catcoon_hits or {}
        target._yuna_catcoon_hits[owner_id] = GetTime()
    end)
    cat:ListenForEvent("droppedtarget", function(inst, data)
        local target = data and data.target
        local retreat = inst._yuna_pending_retreat
        inst._yuna_pending_retreat = nil
        if inst._yuna_rally and (target == inst._yuna_rally.target or not ActiveRally(inst)) then
            inst._yuna_rally = nil
        end
        if retreat and retreat == target and not inst._yuna_pilot and (BattleTarget(target) or IsBossTarget(target)) then
            Flee(inst, target)
            return
        end
        if combat.target == nil then inst._yuna_recent_hits = nil end
        if target and target ~= inst._yuna_duel_target and IsPrey(target)
            and target.components and target.components.health and not target.components.health:IsDead() then
            target._yuna_hunt_skip_until = math.max(target._yuna_hunt_skip_until or 0, GetTime() + 4)
        end
        SyncRetreatSpeed(inst)
        if target and target == inst._yuna_duel_target then
            inst:DoTaskInTime(0, function()
                if inst._yuna_duel_target == target and combat.target ~= target then
                    inst._yuna_duel_target, inst._yuna_duel_owner = nil, nil
                    inst._yuna_self_defense = nil
                    inst._yuna_rally, inst._yuna_rejoined = nil, nil
                end
            end)
        end
    end)
    cat:ListenForEvent("killed", function(inst, data)
        local victim = data and data.victim
        local owner_id = GetOwner(inst)
        if not owner_id or inst._yuna_pilot or not victim or not victim:IsValid() then return end
        if IsPreyType(victim) then
            local player = NearbyOwner(inst)
            local record = player and Bond.GetRecord(inst, player)
            if record then Train(record, "hunter") end
        end
        if inst._yuna_rally and inst._yuna_rally.target == victim then
            inst._yuna_rally = nil
        end
        if victim == inst._yuna_duel_target then
            local owner = inst._yuna_duel_owner or NearbyOwner(inst)
            local support_mode = CombatMode(Profile(inst)) == "support"
            local next_mob, best_score
            if TheSim and TheSim.FindEntities and inst.Transform then
                local ix, _, iz = inst.Transform:GetWorldPosition()
                for _, mob in ipairs(TheSim:FindEntities(ix, 0, iz, 9, { "_health" }, UNSAFE_TARGET)) do
                    if mob ~= victim and mob ~= inst and BattleTarget(mob) and IsDangerousAttacker(mob)
                        and not IsDomesticHomeCreature(mob)
                        and (not combat.CanTarget or combat:CanTarget(mob)) then
                        local m_combat = mob.components.combat
                        local engaged = support_mode and IsOwnerThreat(mob, owner)
                            or (not support_mode and (m_combat.target == inst or (owner ~= nil and m_combat.target == owner)))
                        if engaged then
                            local score = TargetFocusScore(mob)
                            if best_score == nil or score < best_score then
                                next_mob, best_score = mob, score
                            end
                        end
                    end
                end
            end
            if next_mob ~= nil and CanContinueDuel(inst, next_mob) then
                SwitchCombatTarget(next_mob, owner)
            end
            if inst._yuna_duel_target == victim then
                inst._yuna_duel_target = nil
                inst._yuna_duel_owner = nil
                inst._yuna_self_defense = nil
                inst._yuna_recent_hits = nil
                inst._yuna_rally, inst._yuna_rejoined = nil, nil
            end
        end
        AwardCompanionFullXP(inst, owner_id, victim)
    end)
    cat:ListenForEvent("attacked", function(inst, data)
        ClearMenuWait(inst)
        local bond = inst._yuna_bond
        if inst._yuna_pilot or not bond or not bond.owner or inst._yuna_den_home
            or inst._yuna_move or inst.components.health:IsDead() or IsEnteringHome(inst) then return end
        RecordRecentDamage(inst, data and data.damage)
        local profile = bond.collar
        local mode = CombatMode(profile)
        local target, attacker = inst._yuna_duel_target, data and data.attacker
        local rally = ActiveRally(inst)
        if inst._yuna_travel then
            if inst._yuna_travel.kind == "roam" then ClearTravel(inst)
            else return end
        end
        if (profile and profile.shelter) or (rally and CanContinueDuel(inst, target)) then return end
        if attacker and attacker:IsValid() and attacker:HasTag("epic") then
            if not (target == attacker and CanContinueDuel(inst, attacker)) then
                Flee(inst, attacker)
            end
        elseif profile and not CanAssistOwner(profile) and IsNonOwnerCombatAttacker(inst, bond, attacker) then
            Flee(inst, attacker)
        elseif not BattleTarget(attacker) and IsNonOwnerCombatAttacker(inst, bond, attacker) then
            Flee(inst, attacker)
        elseif BattleTarget(target) and not CanContinueDuel(inst, target) then
            FallBack(inst, target, inst._yuna_duel_owner or NearbyOwner(inst))
        elseif not BattleTarget(target) and BattleTarget(attacker) then
            local owner = NearbyOwner(inst)
            if mode == "hunt" and IsPrey(attacker) then
                if not HasHealthAdvantage(inst, attacker, owner) then
                    FallBack(inst, attacker, owner)
                end
            elseif (mode == "hunt" or mode == "support")
                and not inst._yuna_homebound
                and not bond.retreating and EvadeTarget(inst) == nil
                and not IsDomesticHomeCreature(attacker)
                and (not combat.CanTarget or combat:CanTarget(attacker))
                and HasHealthAdvantage(inst, attacker, owner) then
                inst._yuna_duel_target = attacker
                inst._yuna_duel_owner = owner
                inst._yuna_self_defense = (mode == "hunt" or (mode == "support" and not IsOwnerThreat(attacker, owner))) and true or nil
                local sleeper = inst.components.sleeper
                if sleeper and sleeper:IsAsleep() then sleeper:WakeUp() end
                if inst.sg and inst.sg.currentstate and inst.sg.currentstate.name == "hiss" then
                    inst.hiss = false
                    inst.sg:GoToState("idle")
                end
                combat:SetTarget(attacker)
            else
                Flee(inst, attacker)
            end
        elseif not IsPouncing(inst) and BattleTarget(combat.target) then
            local owner = inst._yuna_duel_owner or NearbyOwner(inst)
            local best = PickBestTarget(inst, combat.target, owner)
            if best and best ~= combat.target then
                SwitchCombatTarget(best, owner)
            end
        end
    end)
    local prox = cat.components.playerprox
    if prox ~= nil and prox.onnear ~= nil then
        local on_near = prox.onnear
        prox:SetOnPlayerNear(function(inst, player)
            local bond = inst._yuna_bond
            if bond and bond.owner and player and player.userid == bond.owner and Bond.IsYuna(player) then
                return
            end
            return on_near(inst, player)
        end)
    end
    local function ResetNapTimer(inst)
        inst.last_wake_time = GetTime()
        inst.nap_interval = math.random(TUNING.MIN_CATNAP_INTERVAL or 30, TUNING.MAX_CATNAP_INTERVAL or 120)
    end
    local sleeper = cat.components.sleeper
    local sleep_test = sleeper.sleeptestfn
    sleeper:SetSleepTest(function(inst)
        local bond = inst._yuna_bond
        local profile = Profile(inst)
        if MenuWaitOwner(inst) ~= nil
            or inst._yuna_pilot or inst._yuna_homebound or inst._yuna_fetch_ball or inst._yuna_move
            or inst._yuna_travel ~= nil or (profile ~= nil and profile.order == "follow")
            or (bond and bond.retreating) or EvadeTarget(inst) ~= nil then
            return false
        end
        if profile and (profile.order == "stay" or profile.order == "free")
            and not inst.sg:HasAnyStateTag("busy", "moving") and not combat.target
            and not TheWorld.state.israining and not sleeper:IsAsleep()
            and GetTime() - (inst.last_wake_time or 0) >= (inst.nap_interval or TUNING.MIN_CATNAP_INTERVAL or 30) then
            inst.nap_length = math.random(TUNING.MIN_CATNAP_LENGTH or 20, TUNING.MAX_CATNAP_LENGTH or 40)
            inst.last_sleep_time = GetTime()
            return true
        end
        return sleep_test ~= nil and sleep_test(inst) or false
    end)
    cat:ListenForEvent("onwakeup", function(inst)
        if inst._yuna_bond and inst._yuna_bond.owner then
            ResetNapTimer(inst)
        end
    end)
    cat:AddComponent("sanityaura")
    cat.components.sanityaura.max_distsq = 64
    cat.components.sanityaura.fallofffn = function(_, _, distsq)
        return distsq <= 36 and 1 or (distsq / 36)
    end
    cat.components.sanityaura.aurafn = function(inst, player)
        local bond = inst._yuna_bond
        if player and bond and bond.players and sleeper and Profile(inst)
            and player.userid == bond.owner and not inst._yuna_pilot
            and sleeper:IsAsleep() and Personality(bond.players[bond.owner]) == "affectionate" then
            return 8 / 60
        end
        return 0
    end
    local gift = cat.PickRandomGift
    cat.PickRandomGift = function(inst, ...)
        local prefab = gift(inst, ...)
        local bond = inst._yuna_bond
        if bond and bond.players and Profile(inst) and not inst._yuna_pilot and inst.components.follower:GetLeader()
            and Personality(bond.players[bond.owner]) == "collector" and math.random() < .2 then
            return GetRandomItem({ "petals", "feather_crow", "pinecone", "silk" })
        end
        return prefab
    end
    cat:ListenForEvent("yuna_pilot_changed", function(inst)
        ClearCover(inst)
        inst._yuna_retreat_fight, inst._yuna_rally, inst._yuna_rejoined = nil, nil, nil
        if not inst._yuna_pilot then
            inst._yuna_duel_target, inst._yuna_duel_owner, inst._yuna_self_defense = nil, nil, nil
            inst._yuna_recent_hits = nil
        end
        SyncRetreatSpeed(inst)
    end)
    cat:ListenForEvent("enterlimbo", function(inst)
        ClearCover(inst)
        ClearTravel(inst)
        inst._yuna_recent_hits = nil
        ClearMenuWait(inst)
        SyncRetreatSpeed(inst)
    end)
    cat:ListenForEvent("yuna_catcoon_retreat", ClearMenuWait)
    cat:ListenForEvent("onremove", function(inst)
        if inst._yuna_travel then FollowRoute.Cancel(inst._yuna_travel) end
        ClearMenuWait(inst)
    end)
    cat:ListenForEvent("healthdelta", SyncOwnerHealthByPet)
    cat:ListenForEvent("death", function(inst)
        if inst._yuna_travel then FollowRoute.Cancel(inst._yuna_travel); inst._yuna_travel = nil end
        ClearCover(inst)
        inst._yuna_recent_hits = nil
        ClearMenuWait(inst)
        RemoveAdornment(inst)
        SyncRetreatSpeed(inst)
        SyncOwnerHealthByPet(inst)
        inst._yuna_last_owner_id = nil
    end)
    if cat.DoPeriodicTask then
        cat:DoPeriodicTask(0.5, CheckPreemptiveDanger)
    end
end

local function MarkerTarget(cat)
    if not cat or not cat:IsValid() or cat.prefab == "yuna_catcoon_lost_soul" or not Profile(cat) then return end
    local room = cat._yuna_den_home
    if room then return room.hole end
    return not cat:IsInLimbo() and cat or nil
end

local function ReactToOwnerCombat(player, threat, was_attacked)
    if not Bond.IsYuna(player) or player._yuna_burrow or not threat or not threat:IsValid()
        or not threat.components.combat or IsDomesticHomeCreature(threat) then return end

    local cat = TheWorld._yuna_companions and TheWorld._yuna_companions[player.userid]
    if not LocalPlayerCanUse(cat, player) or GetOwner(cat) ~= player.userid
        or cat._yuna_bond.retreating or cat._yuna_den_home or cat._yuna_move or cat._yuna_pilot
        or (cat._yuna_travel and cat._yuna_travel.kind ~= "roam") or ActiveRally(cat) or cat._yuna_rejoined
        or not cat:IsNear(player, 16) then return end
    if cat._yuna_homebound or EvadeTarget(cat) or IsEnteringHome(cat) then return end
    local profile, combat = Profile(cat), cat.components.combat
    if profile and profile.shelter then return end
    local support_mode = CombatMode(profile) == "support"
    if not support_mode then
        if IsPrey(threat) then return end
        if not was_attacked and not threat:HasAnyTag("epic", "monster", "hostile", "aggressive")
            and threat.components.combat.target ~= player then return end
    end
    if cat._yuna_cover then
        if was_attacked and not BattleTarget(threat) then Flee(cat, threat) end
        return
    end
    if IsBossTarget(threat) then
        if BossCanEngage(cat, threat, player) and cat:IsNear(threat, 12) and combat:CanTarget(threat) then
            if cat._yuna_travel and cat._yuna_travel.kind == "roam" then ClearTravel(cat) end
            cat._yuna_duel_target, cat._yuna_duel_owner = threat, player
            cat._yuna_self_defense = nil
            cat:PushEvent("yuna_catcoon_retreat") -- release a fetch toy before engaging
            local sleeper = cat.components.sleeper
            if sleeper:IsAsleep() then sleeper:WakeUp() end
            combat:SetTarget(threat)
        elseif was_attacked then
            Flee(cat, threat)
        end
        return
    end
    local can_engage = support_mode and (not IsDangerousAttacker(threat) or HasHealthAdvantage(cat, threat, player))
        or (profile and profile.hunt and HasHealthAdvantage(cat, threat, player))
    if can_engage and cat:IsNear(threat, 12) and BattleTarget(threat) and combat:CanTarget(threat) then
        if cat._yuna_travel and cat._yuna_travel.kind == "roam" then ClearTravel(cat) end
        cat._yuna_duel_target, cat._yuna_duel_owner = threat, player
        cat._yuna_self_defense = nil
        cat:PushEvent("yuna_catcoon_retreat") -- release a fetch toy before engaging
        local sleeper = cat.components.sleeper
        if sleeper:IsAsleep() then sleeper:WakeUp() end
        combat:SetTarget(threat)
    elseif was_attacked then
        FallBack(cat, threat, player)
    end
end

IsLivingCompanion = function(pet, userid)
    if not pet or not pet:IsValid() or GetOwner(pet) ~= userid then return false end
    if pet.prefab == "catcoon" then
        return not pet._yuna_companion_death and pet.components.health ~= nil
            and not pet.components.health:IsDead()
    end
    if pet.prefab == "catcoonden" then
        return not (pet._yuna_house and pet._yuna_house.spirit)
    end
    return false
end

AwardCompanionFullXP = function(pet, owner_id, victim)
    if not owner_id or owner_id == "" or not victim or not victim:IsValid()
        or not IsLivingCompanion(pet, owner_id) or pet == victim or pet._yuna_pilot then
        return false
    end
    victim._yuna_xp_paid = victim._yuna_xp_paid or {}
    local paid = victim._yuna_xp_paid[owner_id]
    if paid == "full" then return false end
    local full = Progress.KillXP(victim)
    if full <= 0 then return false end
    local amount = paid == "half" and math.max(0, full - Progress.OwnerKillXP(victim)) or full
    victim._yuna_xp_paid[owner_id] = "full"
    if amount > 0 then Progress.Award(pet, amount) end
    return true
end

AwardParticipants = function(victim)
    local hits = victim and victim._yuna_catcoon_hits
    if not hits or not victim:IsValid() then return end
    local now = GetTime()
    for owner_id, hit_at in pairs(hits) do
        if now - hit_at <= PARTICIPATION_WINDOW then
            local pet = TheWorld._yuna_companions and TheWorld._yuna_companions[owner_id]
            if AwardCompanionFullXP(pet, owner_id, victim)
                and pet.prefab == "catcoon" and IsPreyType(victim) then
                local player = NearbyOwner(pet)
                local record = player and Bond.GetRecord(pet, player)
                if record then Train(record, "hunter") end
            end
        end
    end
end

AwardOwnerKill = function(player, victim)
    if not player or not player:IsValid() or player.prefab ~= "yuna"
        or not player.userid or player.userid == ""
        or not victim or not victim:IsValid() then
        return
    end
    local owner_id = player.userid
    victim._yuna_xp_paid = victim._yuna_xp_paid or {}
    if victim._yuna_xp_paid[owner_id] ~= nil then return end
    local pet = TheWorld._yuna_companions and TheWorld._yuna_companions[owner_id]
    if victim._yuna_catcoon_hits and victim._yuna_catcoon_hits[owner_id] ~= nil
        and GetTime() - victim._yuna_catcoon_hits[owner_id] <= PARTICIPATION_WINDOW
        and AwardCompanionFullXP(pet, owner_id, victim) then
        if pet.prefab == "catcoon" and IsPreyType(victim) then
            local nearby = NearbyOwner(pet)
            local record = nearby and Bond.GetRecord(pet, nearby)
            if record then Train(record, "hunter") end
        end
        return
    end
    local xp = Progress.OwnerKillXP(victim)
    if xp <= 0 then return end
    if IsLivingCompanion(pet, owner_id) then
        if victim == pet then return end
        victim._yuna_xp_paid[owner_id] = "half"
        Progress.Award(pet, xp)
    elseif TheWorld:HasTag("cave") and player._yuna_has_catcoon then
        victim._yuna_xp_paid[owner_id] = "half"
        player._yuna_pending_catcoon_xp = (player._yuna_pending_catcoon_xp or 0) + xp
    end
end

EnsureWorldKillHook = function()
    if TheWorld.ListenForEvent and not TheWorld._yuna_kill_xp_hook then
        TheWorld._yuna_kill_xp_hook = true
        TheWorld:ListenForEvent("entity_death", function(_, data)
            local victim = data and data.inst
            local afflicter = data and data.afflicter
            if not victim then return end
            AwardParticipants(victim)
            if not afflicter or not afflicter:IsValid() then return end
            if afflicter.prefab == "catcoon" and GetOwner(afflicter) and not afflicter._yuna_pilot then
                AwardCompanionFullXP(afflicter, GetOwner(afflicter), victim)
                return
            end
            local owner = afflicter.prefab == "yuna" and afflicter or afflicter._yuna_pilot
            if owner ~= nil then
                AwardOwnerKill(owner, victim)
            end
        end)
    end
end

local function FindOwnerPursuer(player)
    if not TheSim or not TheSim.FindEntities or not player.Transform then return nil end
    local px, _, pz = player.Transform:GetWorldPosition()
    local best, best_score
    for _, mob in ipairs(TheSim:FindEntities(px, 0, pz, RESCUE_PURSUER_RANGE, { "_health" }, UNSAFE_TARGET)) do
        if BattleTarget(mob) and IsDangerousAttacker(mob) and not IsDomesticHomeCreature(mob)
            and mob.components.combat and mob.components.combat.target == player then
            local score = TargetFocusScore(mob)
            if best_score == nil or score < best_score then
                best, best_score = mob, score
            end
        end
    end
    return best
end

local function CanStumpRescue(den, cur_hp, max_hp, pursuer, player)
    local bond = den and den._yuna_bond
    if not bond or not BattleTarget(pursuer) then return false end
    local cat_dmg = math.max(1, Progress.Damage(bond))
    local cat_period = math.max(0.5, Progress.AttackPeriod(bond))
    local pack = CollectThreatPack(den, pursuer, player)
    local elapsed, expected, max_mob_dmg = 0, 0, 0
    for _, mob in ipairs(pack) do
        local m_hp = math.max(1, mob.components.health.currenthealth)
        local mc = mob.components.combat
        local m_dmg = (mc and mc.defaultdamage) or 0
        local m_period = math.max(0.5, (mc and mc.min_attack_period) or 2.0)
        if m_dmg > max_mob_dmg then max_mob_dmg = m_dmg end
        elapsed = elapsed + math.ceil(m_hp / cat_dmg) * cat_period
        if m_dmg > 0 then
            expected = expected + (1 + math.floor(elapsed / m_period)) * m_dmg
        end
    end
    local safety_floor = math.max(15, max_hp * 0.10)
    return cur_hp - expected > safety_floor
        and (cur_hp > max_mob_dmg * RETREAT_HITS_BUFFER or (#pack == 1 and cur_hp > expected + max_mob_dmg * 0.5 + safety_floor))
end

local function RescueOwner(player, pet)
    if not Bond.IsYuna(player) or player._yuna_burrow or TheWorld:HasTag("cave")
        or player:HasTag("riding") or not IsLivingCompanion(pet, player.userid) then
        return
    end
    local profile = Profile(pet)
    if not profile or not CanAssistOwner(profile) or profile.shelter
        or (profile.order ~= "follow" and profile.order ~= "free") then
        return
    end
    local bond = pet._yuna_bond
    local record = bond and bond.owner and bond.players and bond.players[bond.owner]
    if not record or (record.trust or 0) <= 80 then return end
    local pursuer = FindOwnerPursuer(player)
    if not pursuer then return end
    if pet.prefab == "catcoon" then
        if pet._yuna_pilot or pet._yuna_move or pet._yuna_den_home
            or (bond and bond.retreating) or pet._yuna_homebound or EvadeTarget(pet) ~= nil
            or IsEnteringHome(pet) or (pet._yuna_travel and pet._yuna_travel.kind ~= "roam") or pet._yuna_duel_target
            or (pet.components.combat and pet.components.combat.target ~= nil)
            or not pet:IsNear(player, RESCUE_OUTSIDE_RANGE)
            or not HasHealthAdvantage(pet, pursuer, player) then
            return
        end
        local sleeper = pet.components.sleeper
        if sleeper and sleeper:IsAsleep() then sleeper:WakeUp() end
        pet:PushEvent("yuna_catcoon_retreat")
        if pet:IsNear(pursuer, 12) and pet.components.combat:CanTarget(pursuer) then
            if pet._yuna_travel and pet._yuna_travel.kind == "roam" then ClearTravel(pet) end
            pet._yuna_duel_target, pet._yuna_duel_owner = pursuer, player
            pet._yuna_self_defense = nil
            pet.components.combat:SetTarget(pursuer)
        else
            StartTravel(pet, "rescue", player)
            pet._yuna_travel.target = pursuer
        end
    elseif pet.prefab == "catcoonden" then
        if (pet._yuna_house and pet._yuna_house.spirit) or pet:HasAnyTag("burnt", "fire")
            or not bond or bond.heal_to_full or (bond.shelter_until and Routine.Now() < bond.shelter_until)
            or not pet:IsNear(player, RESCUE_STUMP_RANGE) or not Companion.ReleaseResident then
            return
        end
        local cur_hp, max_hp = ComputePetHealth(pet)
        if max_hp <= 0 or cur_hp < max_hp * 0.80 or not CanStumpRescue(pet, cur_hp, max_hp, pursuer, player) then
            return
        end
        local cat = Companion.ReleaseResident(pet)
        if not cat or not cat:IsValid() then return end
        Routine.Depart(cat._yuna_bond)
        if HasHealthAdvantage(cat, pursuer, player) then
            if cat:IsNear(pursuer, 12) and cat.components.combat:CanTarget(pursuer) then
                cat._yuna_duel_target, cat._yuna_duel_owner = pursuer, player
                cat._yuna_self_defense = nil
                cat.components.combat:SetTarget(pursuer)
            else
                StartTravel(cat, "rescue", player)
                cat._yuna_travel.target = pursuer
            end
        end
    end
end

function Companion.Track(player)
    local function OnAttack(inst, data)
        if not data then return end
        if Bond.IsYuna(inst) and not inst._yuna_burrow and (BattleTarget(data.target) or IsBossTarget(data.target)) then
            inst._yuna_active_fight = { target = data.target, time = GetTime() }
        end
        ReactToOwnerCombat(inst, data.target, false)
    end
    player:ListenForEvent("onattackother", OnAttack)
    player:ListenForEvent("onmissother", OnAttack)
    player:ListenForEvent("onhitother", function(inst, data)
        if not data or not Bond.IsYuna(inst) or inst._yuna_burrow
            or not (BattleTarget(data.target) or IsBossTarget(data.target)) then return end
        local damage = data.damageresolved or data.damage or 0
        if damage <= 0 then return end
        local now = GetTime()
        inst._yuna_active_fight = { target = data.target, time = now }
        inst._yuna_support_hits = inst._yuna_support_hits or setmetatable({}, { __mode = "k" })
        local hits = {}
        for _, hit in ipairs(inst._yuna_support_hits[data.target] or {}) do
            if hit.time > now - SUPPORT_WINDOW then table.insert(hits, hit) end
        end
        table.insert(hits, { time = now, damage = damage })
        inst._yuna_support_hits[data.target] = hits
        ReactToOwnerCombat(inst, data.target, false)
    end)
    player:ListenForEvent("attacked", function(inst, data)
        if data then ReactToOwnerCombat(inst, data.attacker, true) end
    end)
    player:ListenForEvent("killed", function(inst, data)
        if data and data.victim then AwardOwnerKill(inst, data.victim) end
    end)
    EnsureWorldKillHook()
    local marker
    player:DoTaskInTime(0, function(inst)
        local pet = inst.userid and TheWorld._yuna_companions and TheWorld._yuna_companions[inst.userid]
        if pet and pet:IsValid() and GetOwner(pet) == inst.userid and Profile(pet) then
            SyncOwnerEntity(pet, inst)
        end
    end)
    player:DoPeriodicTask(1, function(inst)
        local pet = inst.userid and TheWorld._yuna_companions and TheWorld._yuna_companions[inst.userid]
        local has_pet = pet and pet:IsValid() and GetOwner(pet) == inst.userid
        if has_pet then inst:AddTag("yuna_catcoon_owner")
        else inst:RemoveTag("yuna_catcoon_owner") end
        if has_pet and Profile(pet) then SyncOwnerEntity(pet, inst) end
        if has_pet and Profile(pet) and IsLivingCompanion(pet, inst.userid) then inst:AddTag("yuna_catcoon_commands")
        else inst:RemoveTag("yuna_catcoon_commands") end
        SyncOwnerCatcoonHealth(inst, pet)
        RescueOwner(inst, pet)
        if not TheWorld:HasTag("cave") then
            local alive_pet = has_pet and IsLivingCompanion(pet, inst.userid)
            inst._yuna_has_catcoon = alive_pet and true or false
            local pending = inst._yuna_pending_catcoon_xp
            if alive_pet and (pending or 0) > 0 then
                if Progress.Award(pet, pending) then
                    inst._yuna_pending_catcoon_xp = nil
                end
            elseif not has_pet then
                inst._yuna_pending_catcoon_xp = nil
            end
        end
        local target = has_pet and MarkerTarget(pet)
        if marker and (not marker:IsValid() or marker._target ~= target) then
            if marker:IsValid() then marker:Remove() end
            marker = nil
        end
        if target and target:IsValid() and not marker then
            -- The marker points to the surface entrance while the animal is below it.
            marker = SpawnPrefab("globalmapicon")
            marker.Network:SetClassifiedTarget(inst)
            marker:TrackEntity(target, nil, COLLAR .. ".tex")
        end
    end)
    player:ListenForEvent("onremove", function()
        if marker and marker:IsValid() then marker:Remove() end
        local pet = player.userid and TheWorld._yuna_companions and TheWorld._yuna_companions[player.userid]
        if pet and pet:IsValid() and pet._yuna_owner_ent and pet._yuna_owner_ent:value() == player then
            SyncOwnerEntity(pet, nil)
        end
    end)
end

return Companion
