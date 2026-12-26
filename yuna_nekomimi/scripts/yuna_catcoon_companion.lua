local L = require("yuna_strings")
local Routine = require("yuna_catcoon_routine")
local Progress = require("yuna_catcoon_progress")
local Bond = require("yuna_catcoon_bond")
local Companion = {}
local COLLAR = "yuna_catcoon_collar"
local PERSONALITIES = { "playful", "hunter", "affectionate", "collector" }
local HABIT_FLOOR = 6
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
local PARTICIPATION_WINDOW = 30
local PLAY_NO_TAGS = { "FX", "NOCLICK", "DECOR", "INLIMBO", "stump", "burnt", "notarget", "flight", "fire", "irreplaceable" }
local MONSTERMEAT_PLAY_COOLDOWN = 30
local BattleTarget, EvadeTarget, SyncRetreatSpeed, ClearMenuWait, MenuWaitOwner
local IsLivingCompanion, AwardOwnerKill, AwardCompanionFullXP, AwardParticipants, EnsureWorldKillHook

local function GetOwner(cat)
    return cat._yuna_bond and cat._yuna_bond.owner
end

local function Profile(cat)
    local bond = cat._yuna_bond
    return bond and bond.collar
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

local function DecayHabits(record)
    local habits = record and record.habits
    if not habits then return end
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
    habits[kind] = (habits[kind] or 0) + 1
    return true
end

function Companion.Activity(cat, player, record, kind)
    if kind == "fetch" then
        local first = Train(record, "playful")
        if first and Profile(cat) and GetOwner(cat) == player.userid
            and Personality(record) == "playful" and player.components.sanity then
            player.components.sanity:DoDelta(1)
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

local function RemoveAdornment(cat)
    cat:RemoveEventCallback("yuna_pilot_changed", UpdateVisibility)
    if cat._yuna_show_name then SetVisible(cat, false) end
    cat:RemoveTag("yuna_collared")
end

function Companion.Refresh(cat)
    local bond, profile = cat._yuna_bond, Profile(cat)
    -- Resume an interrupted trip if the companion was saved outside.
    if not cat._yuna_den_home and (bond and bond.retreating or profile and profile.order == "home") then
        cat.components.follower:StopFollowing()
        cat._yuna_homebound = true
    end
    if not profile then
        RemoveAdornment(cat)
        SyncRetreatSpeed(cat)
        if Companion.OnRefresh then Companion.OnRefresh(cat) end
        return
    end
    if not cat:HasTag("yuna_collared") then
        cat:AddTag("yuna_collared")
        cat:ListenForEvent("yuna_pilot_changed", UpdateVisibility)
    end
    if cat.components.named == nil then cat:AddComponent("named") end
    cat.components.named:SetName(Profile(cat).name, GetOwner(cat))
    UpdateVisibility(cat)
    SyncRetreatSpeed(cat)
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
    if right and LocalPlayerCanUse(cat, player) and player:HasTag("yuna_catcoon_owner")
        and cat:HasTag("yuna_collared") then
        table.insert(actions, ACTIONS.YUNA_CATCOON_MENU)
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
        cat.GUID, record.trust, care,
        care < 40, Personality(record), profile.name or "", profile.order, profile.hunt,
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

function Companion.Command(player, guid, command, text)
    if type(guid) ~= "number" or type(command) ~= "string" then return end
    local cat = Ents[guid]
    if command == "close" then
        if cat and cat._yuna_menu_wait and cat._yuna_menu_wait.player == player then
            ClearMenuWait(cat)
        end
        return
    end
    if cat and cat._yuna_menu_wait and cat._yuna_menu_wait.player == player then
        ClearMenuWait(cat)
    end
    local profile = cat and Profile(cat)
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
        profile.name = name ~= "" and name or nil
        Companion.Refresh(cat)
        Say(player, profile.name and L.collar_name_done or L.collar_name_clear)
        return
    end
    if not profile or not CanUse(cat, player) or cat._yuna_move then return end
    if command == "pet" then
        Bond.Pet({ doer = player, target = cat })
        return
    end
    if command == "hunt" or command == "peace" then
        profile.hunt = command == "hunt"
        if not profile.hunt and (cat._yuna_duel_target or IsPrey(cat.components.combat.target)) then
            cat._yuna_duel_target = nil
            cat._yuna_self_defense = nil
            cat.components.combat:DropTarget()
        end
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
        Bond.MaintainLoyalty(cat, player)
    else
        return
    end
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
    end
end

function Companion.MayFollow(cat)
    local profile = Profile(cat)
    local bond = cat._yuna_bond
    return not (bond and bond.retreating) and (not profile or (profile.order ~= "home" and profile.order ~= "free"))
end

function Companion.GoingHome(cat, bond)
    ClearMenuWait(cat)
    cat._yuna_homebound = nil
    cat._yuna_recent_hits = nil
    if cat._yuna_companion_death or cat.prefab ~= "catcoon" then return end
    local profile = bond.collar
    local sent_home = profile ~= nil and profile.order == "home"
    if profile then
        if sent_home or cat._yuna_settling_home then
            profile.order = "free"
            profile.x, profile.z = nil, nil
        end
        if profile.order == "free" then Routine.Arrive(bond) end
    end
    local recover = sent_home or bond.heal_to_full
    local health = recover and cat.components.health or nil
    if health and not health:IsDead() and health.IsHurt and health:IsHurt() then
        local max = health.maxhealth or 0
        local missing = math.max(0, max - (health.currenthealth or 0))
        if max > 0 and missing > 0 then
            Routine.Recover(bond, math.ceil(missing / max * TUNING.TOTAL_DAY_TIME))
        end
    end
    if bond.retreating then
        bond.retreating = nil
        Routine.Shelter(bond)
    end
    SyncRetreatSpeed(cat)
end

local UNSAFE_TARGET = { "epic", "player", "companion", "structure", "wall", "INLIMBO", "notarget" }
local PACK_TAGS = { "hound", "spider", "bee", "frog" }

local function IsDangerousAttacker(target)
    local combat = target and target.components and target.components.combat
    return combat ~= nil and (combat.defaultdamage or 0) > 0
end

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
        if not seen[mob] and mob ~= cat and BattleTarget(mob) then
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
    local entries = {}
    for _, mob in ipairs(CollectThreatPack(cat, enemy, owner)) do
        local m_hp = math.max(1, mob.components.health.currenthealth)
        local m_combat = mob.components.combat
        local m_dmg = m_combat and m_combat.defaultdamage or 0
        local m_cd = (m_combat and m_combat.GetCooldown and m_combat:GetCooldown()) or 0
        local m_hitrange = (m_combat and (m_combat.hitrange or m_combat.attackrange)) or 2.5
        local base_period = math.max(0.5, m_combat and m_combat.min_attack_period or 2)
        local dist = (cat.GetDistanceSqToInst and math.sqrt(cat:GetDistanceSqToInst(mob))) or 2.0
        local cycle_free = EffectiveMobCycle(mob, false)
        local cycle_focus = EffectiveMobCycle(mob, true)
        local dps_est = m_dmg / cycle_free
        local score = dps_est > 0 and (m_hp / dps_est) or math.huge
        table.insert(entries, {
            hp = m_hp, dmg = m_dmg, cd = m_cd, hitrange = m_hitrange, base_period = base_period,
            dist = dist, cycle_free = cycle_free, cycle_focus = cycle_focus, score = score,
        })
    end
    table.sort(entries, function(a, b)
        if a.score ~= b.score then return a.score < b.score end
        return a.hp < b.hp
    end)

    -- Layer 1: Checkmate (guaranteed 1-hit kill before the lone enemy can strike).
    if #entries == 1 and entries[1].hp <= cat_dmg
        and cat_cd + CAT_SWING_WINDUP < entries[1].cd + MOB_SWING_WINDUP then
        return true
    end

    -- Layer 2: Anti-burst synchronized volley guard (1, 2 or 3 simultaneous hits).
    local burst, max_dmg = 0, 0
    for _, e in ipairs(entries) do
        if e.dmg > max_dmg then max_dmg = e.dmg end
        if e.dmg > 0 and e.dist <= e.hitrange + 2.5 and e.cd <= 0.9 then
            burst = burst + e.dmg
        end
    end
    local escape_buffer = max_dmg * 0.5
    local safety_floor = math.max(15, health.maxhealth * 0.10)
    if burst > 0 and health.currenthealth <= burst + escape_buffer + math.max(10, health.maxhealth * 0.06) then
        return false
    end
    if health.currenthealth <= safety_floor then
        return false
    end

    -- Layer 3: Discrete turn-by-turn hit forecast + near-term pack horizon (O(N), zero per-frame cost).
    local elapsed, expected, raw_dps, near_dmg = 0, 0, 0, 0
    for k, e in ipairs(entries) do
        local prev_elapsed = elapsed
        local hits_k = math.ceil(e.hp / cat_dmg)
        if k == 1 then
            elapsed = cat_cd + CAT_SWING_WINDUP + (hits_k - 1) * cat_period
        else
            elapsed = prev_elapsed + 0.40 + hits_k * cat_period
        end
        if e.dmg > 0 then
            raw_dps = raw_dps + (e.dmg / e.base_period)
            local walk_delay = e.dist > e.hitrange and math.min(1.5, (e.dist - e.hitrange) / 5.0) or 0
            local first_hit = e.cd + MOB_SWING_WINDUP + walk_delay
            if elapsed > first_hit then
                local n_hits = 1
                if prev_elapsed > first_hit then
                    local free_span = prev_elapsed - first_hit
                    local free_hits = math.floor(free_span / e.cycle_free)
                    n_hits = n_hits + free_hits
                    local next_t = first_hit + (free_hits + 1) * e.cycle_free
                    if elapsed > next_t then
                        n_hits = n_hits + 1 + math.floor((elapsed - next_t) / e.cycle_focus)
                    end
                else
                    n_hits = n_hits + math.floor((elapsed - first_hit) / e.cycle_focus)
                end
                expected = expected + n_hits * e.dmg
            end
            local win_t = math.min(elapsed, NEAR_THREAT_HORIZON)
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
                near_dmg = near_dmg + n_near * e.dmg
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

    -- Layer 5: Hybrid decision — stay if full-fight forecast wins, OR while
    -- above 3 hits from death and the attacking pack cannot kill Kitty soon.
    if health.currenthealth - expected >= safety_floor then
        return true
    end
    return health.currenthealth > max_dmg * RETREAT_HITS_BUFFER
        and health.currenthealth - near_dmg > safety_floor + escape_buffer
end

local function TargetFocusScore(mob)
    local m_hp = math.max(1, mob.components.health.currenthealth)
    local m_combat = mob.components.combat
    local m_dmg = m_combat and m_combat.defaultdamage or 0
    local dps = m_dmg / EffectiveMobCycle(mob, false)
    return m_hp / math.max(dps, 1)
end

local function PickBestTarget(cat, current, owner)
    if not current or not BattleTarget(current) then return current end
    local combat = cat.components.combat
    local best, best_score = current, TargetFocusScore(current)
    for _, mob in ipairs(CollectThreatPack(cat, current, owner)) do
        if mob ~= current and BattleTarget(mob) and IsDangerousAttacker(mob)
            and not IsDomesticHomeCreature(mob)
            and (not combat.CanTarget or combat:CanTarget(mob))
            and (not cat.IsNear or cat:IsNear(mob, 9)) then
            local m_combat = mob.components.combat
            local engaged = m_combat.target == cat or (owner ~= nil and m_combat.target == owner)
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

local function FindSafeKitePoint(cat, target)
    if not cat or not target or not target:IsValid() or not cat.Transform or not target.Transform then
        return nil
    end
    local cx, _, cz = cat.Transform:GetWorldPosition()
    local owner = NearbyOwner(cat)
    local threats = { target }
    local seen = { [target] = true }
    if TheSim and TheSim.FindEntities then
        for _, mob in ipairs(TheSim:FindEntities(cx, 0, cz, 9, { "_health" }, UNSAFE_TARGET)) do
            if not seen[mob] and mob ~= cat and BattleTarget(mob) and IsDangerousAttacker(mob) then
                local m_combat = mob.components.combat
                if m_combat.target == cat or (owner ~= nil and m_combat.target == owner)
                    or mob:HasAnyTag("hostile", "monster") then
                    seen[mob] = true
                    table.insert(threats, mob)
                end
            end
        end
    end
    local rx, rz, cur_min_d = 0, 0, math.huge
    local cur_dists = {}
    for _, mob in ipairs(threats) do
        local mx, _, mz = mob.Transform:GetWorldPosition()
        local dx, dz = cx - mx, cz - mz
        local dsq = dx * dx + dz * dz
        local d = math.sqrt(dsq)
        cur_dists[mob] = d
        if d < cur_min_d then cur_min_d = d end
        local w = mob == target and 1.5 or 1.0
        local denom = math.max(0.25, dsq)
        rx = rx + w * dx / denom
        rz = rz + w * dz / denom
    end
    if rx == 0 and rz == 0 then return nil end
    local base = math.atan2(rz, rx)
    local step = 2.2
    local offsets = { 0, 35, -35, 70, -70, 110, -110 }
    local tx, _, tz = target.Transform:GetWorldPosition()
    local best_x, best_z, best_min_d
    for _, deg in ipairs(offsets) do
        local a = base + math.rad(deg)
        local px, pz = cx + math.cos(a) * step, cz + math.sin(a) * step
        local passable = not TheWorld or not TheWorld.Map or not TheWorld.Map.IsPassableAtPoint
            or TheWorld.Map:IsPassableAtPoint(px, 0, pz)
        local dt = math.sqrt((px - tx) * (px - tx) + (pz - tz) * (pz - tz))
        if passable and dt <= 3.8 then
            local min_d, safe = math.huge, true
            for _, mob in ipairs(threats) do
                local mx, _, mz = mob.Transform:GetWorldPosition()
                local d = math.sqrt((px - mx) * (px - mx) + (pz - mz) * (pz - mz))
                if mob ~= target and d < cur_dists[mob] - 0.1 then
                    safe = false
                    break
                end
                if d < min_d then min_d = d end
            end
            if safe and min_d >= 2.2 and min_d > cur_min_d + 0.25
                and (best_min_d == nil or min_d > best_min_d) then
                best_x, best_z, best_min_d = px, pz, min_d
            end
        end
    end
    if best_x ~= nil then
        return Vector3(best_x, 0, best_z)
    end
    return nil
end

Companion.FindSafeKitePoint = FindSafeKitePoint
Companion.HasHealthAdvantage = HasHealthAdvantage

local function CombatSpeedMult(cat)
    local bond = cat and cat._yuna_bond
    local level = math.clamp(bond and bond.level or 1, 1, 20)
    return 1.10 + (level - 1) * (0.40 / 19)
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
    if IsRetreating(cat) then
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
    local profile = Profile(cat)
    if not (profile and profile.hunt and not cat._yuna_homebound and not cat._yuna_move
        and not cat._yuna_den_home) then
        return false
    end
    local owner = cat._yuna_duel_owner
    if cat._yuna_self_defense then
        if not (Bond.IsYuna(owner) and not owner._yuna_burrow and cat:IsNear(owner, 16)) then
            owner = NearbyOwner(cat)
        end
        return HasHealthAdvantage(cat, enemy, owner)
    end
    return Bond.IsYuna(owner) and not owner._yuna_burrow
        and cat:IsNear(owner, 16) and HasHealthAdvantage(cat, enemy, owner)
end

local function Flee(cat, threat)
    local bond = cat._yuna_bond
    if not bond or bond.retreating or (cat.components.health and cat.components.health:IsDead()) then return end
    local home = cat.components.homeseeker and cat.components.homeseeker.home
    cat._yuna_duel_target, cat._yuna_duel_owner = nil, nil
    cat._yuna_self_defense = nil
    cat._yuna_recent_hits = nil
    if home and home:IsValid() and not home:HasAnyTag("burnt", "fire") then
        bond.retreating = true
        cat._yuna_homebound = true
    else
        cat._yuna_evade_target, cat._yuna_evade_until = threat, GetTime() + 8
        cat:DoTaskInTime(8.1, SyncRetreatSpeed)
    end
    SyncRetreatSpeed(cat)
    cat:PushEvent("yuna_catcoon_retreat")
    cat.components.combat:DropTarget()
    local sleeper = cat.components.sleeper
    if bond.retreating then cat.components.follower:StopFollowing() end
    if sleeper and sleeper:IsAsleep() then sleeper:WakeUp() end
    if cat.sg and cat.sg.currentstate and cat.sg.currentstate.name == "hiss" then
        cat.hiss = false
        cat.sg:GoToState("idle")
    end
end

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
    local follow_idx, chase_idx
    for i, node in ipairs(root.children) do
        if node.name == "ChaseAndAttack" and chase_idx == nil then
            chase_idx = i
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
                local action = get_play(inst, ...)
                local tamed = inst._yuna_bond and inst._yuna_bond.owner and not inst._yuna_pilot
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
        if chase_idx ~= nil and chase_idx >= follow_idx then
            chase_idx = chase_idx + 1
        end
    end
    if chase_idx ~= nil and ActionNode ~= nil then
        local kite = WhileNode(function()
            local bond = cat._yuna_bond
            if not bond or not bond.owner or cat._yuna_pilot or bond.retreating
                or cat._yuna_homebound or cat._yuna_move or cat._yuna_den_home
                or EvadeTarget(cat) ~= nil then
                return false
            end
            local combat = cat.components and cat.components.combat
            local target = combat and combat.target
            if not target or not BattleTarget(target) or not IsDangerousAttacker(target) then
                return false
            end
            if not (combat.InCooldown and combat:InCooldown())
                or (combat.GetCooldown ~= nil and combat:GetCooldown() < 0.25) then
                return false
            end
            if cat.sg and cat.sg.HasAnyStateTag and cat.sg:HasAnyStateTag("busy", "attack", "jumping") then
                return false
            end
            local t_combat = target.components.combat
            local max_d = math.min(5.0, math.max(3.6, (t_combat.hitrange or t_combat.attackrange or 2) + 1.6))
            if not cat.IsNear or not cat:IsNear(target, max_d) then
                return false
            end
            local pt = FindSafeKitePoint(cat, target)
            if pt == nil then return false end
            cat._yuna_kite_pt = pt
            return true
        end, "Tactical kite during attack cooldown", ActionNode(function()
            local pt = cat._yuna_kite_pt
            cat._yuna_kite_pt = nil
            if pt ~= nil and cat.components.locomotor and cat.components.locomotor.GoToPoint then
                cat.components.locomotor:GoToPoint(pt, nil, true)
            end
        end))
        kite.parent = root
        table.insert(root.children, chase_idx, kite)
    end
end

function Companion.Attach(cat)
    if cat.components.named == nil then cat:AddComponent("named") end
    EnsureWorldKillHook()
    local combat = cat.components.combat
    local targetfn, calc = combat.targetfn, combat.CalcDamage
    local set_target, keep_target, attack = combat.SetTarget, combat.keeptargetfn, combat.DoAttack
    combat.targetfn = function(inst, ...)
        local bond, profile = inst._yuna_bond, Profile(inst)
        if not bond or not bond.owner then return targetfn and targetfn(inst, ...) end
        if inst._yuna_pilot or bond.retreating or EvadeTarget(inst) then return end
        if inst._yuna_duel_target and combat.target == inst._yuna_duel_target then return end
        if not profile then
            local prey = targetfn and targetfn(inst, ...)
            return IsPrey(prey) and prey or nil
        end
        if profile.hunt and profile.order ~= "home" and not inst._yuna_homebound and not inst._yuna_move
            and not inst._yuna_fetch_ball and not inst._yuna_den_home and MenuWaitOwner(inst) == nil then
            return FindEntity(inst, 12, function(target)
                return IsPrey(target) and combat:CanTarget(target)
                    and (not IsDangerousAttacker(target) or HasHealthAdvantage(inst, target, NearbyOwner(inst)))
            end, { "_health" }, DO_NOT_HUNT, PREY)
        end
    end
    combat.SetTarget = function(self, target)
        local bond = cat._yuna_bond
        if target and bond and bond.owner and not cat._yuna_pilot then
            if bond.retreating or EvadeTarget(cat) then return end
            local profile = bond.collar
            if profile and not profile.hunt then return end
            if target ~= cat._yuna_duel_target and (cat._yuna_duel_target or not IsPrey(target)) then return end
        end
        return set_target(self, target)
    end
    combat.keeptargetfn = function(inst, target)
        if not inst._yuna_pilot and target == inst._yuna_duel_target
            and not CanContinueDuel(inst, target) then
            -- The combat component drops this target when its callback
            -- returns false. Start the retreat after that update completes.
            inst:DoTaskInTime(0, function()
                if inst:IsValid() and inst._yuna_bond
                    and not (inst.components.health and inst.components.health:IsDead())
                    and inst._yuna_duel_target == target and not inst._yuna_pilot and BattleTarget(target) then
                    Flee(inst, target)
                end
            end)
            return false
        end
        return not keep_target or keep_target(inst, target)
    end
    combat.DoAttack = function(self, target, ...)
        local bond = cat._yuna_bond
        local victim = target or self.target
        if bond and bond.owner and not cat._yuna_pilot then
            if bond.retreating or EvadeTarget(cat) then return end
            local profile = bond.collar
            if profile and not profile.hunt then return end
            if victim then
                if not IsPrey(victim) then
                    if victim ~= cat._yuna_duel_target then return end
                    if not CanContinueDuel(cat, victim) then
                        if BattleTarget(victim) then Flee(cat, victim) end
                        return
                    end
                elseif IsDangerousAttacker(victim) and not HasHealthAdvantage(cat, victim, NearbyOwner(cat)) then
                    if BattleTarget(victim) then Flee(cat, victim) end
                    return
                end
                local best = PickBestTarget(cat, victim, NearbyOwner(cat))
                if best and best ~= victim then
                    if cat._yuna_duel_target ~= nil then cat._yuna_duel_target = best end
                    self:SetTarget(best)
                end
            end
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
        if combat.target == nil then inst._yuna_recent_hits = nil end
        SyncRetreatSpeed(inst)
        if target and target == inst._yuna_duel_target then
            inst:DoTaskInTime(0, function()
                if inst._yuna_duel_target == target and combat.target ~= target then
                    inst._yuna_duel_target, inst._yuna_duel_owner = nil, nil
                    inst._yuna_self_defense = nil
                end
            end)
        end
    end)
    cat:ListenForEvent("killed", function(inst, data)
        local victim = data and data.victim
        local owner_id = GetOwner(inst)
        if not owner_id or inst._yuna_pilot or not victim or not victim:IsValid() then return end
        if IsPreyType(victim) then
            AwardCompanionFullXP(inst, owner_id, victim)
            local player = NearbyOwner(inst)
            local record = player and Bond.GetRecord(inst, player)
            if record then Train(record, "hunter") end
        elseif victim == inst._yuna_duel_target then
            local owner = inst._yuna_duel_owner or NearbyOwner(inst)
            inst._yuna_duel_target = nil
            local next_mob, best_score
            if TheSim and TheSim.FindEntities and inst.Transform then
                local ix, _, iz = inst.Transform:GetWorldPosition()
                for _, mob in ipairs(TheSim:FindEntities(ix, 0, iz, 9, { "_health" }, UNSAFE_TARGET)) do
                    if mob ~= victim and mob ~= inst and BattleTarget(mob) and IsDangerousAttacker(mob)
                        and not IsDomesticHomeCreature(mob)
                        and (not combat.CanTarget or combat:CanTarget(mob)) then
                        local m_combat = mob.components.combat
                        if m_combat.target == inst or (owner ~= nil and m_combat.target == owner) then
                            local score = TargetFocusScore(mob)
                            if best_score == nil or score < best_score then
                                next_mob, best_score = mob, score
                            end
                        end
                    end
                end
            end
            if next_mob ~= nil and CanContinueDuel(inst, next_mob) then
                inst._yuna_duel_target = next_mob
                inst._yuna_duel_owner = owner
                combat:SetTarget(next_mob)
            else
                inst._yuna_duel_owner = nil
                inst._yuna_self_defense = nil
                inst._yuna_recent_hits = nil
            end
            AwardCompanionFullXP(inst, owner_id, victim)
        else
            AwardCompanionFullXP(inst, owner_id, victim)
        end
    end)
    cat:ListenForEvent("attacked", function(inst, data)
        ClearMenuWait(inst)
        local bond = inst._yuna_bond
        if inst._yuna_pilot or not bond or not bond.owner or inst._yuna_den_home
            or inst._yuna_move or inst.components.health:IsDead() then return end
        RecordRecentDamage(inst, data and data.damage)
        local profile = bond.collar
        local target, attacker = inst._yuna_duel_target, data and data.attacker
        if attacker and attacker:IsValid() and attacker:HasTag("epic") then
            Flee(inst, attacker)
        elseif profile and not profile.hunt and IsNonOwnerCombatAttacker(inst, bond, attacker) then
            Flee(inst, attacker)
        elseif not BattleTarget(attacker) and IsNonOwnerCombatAttacker(inst, bond, attacker) then
            Flee(inst, attacker)
        elseif BattleTarget(target) and not CanContinueDuel(inst, target) then
            Flee(inst, target)
        elseif not BattleTarget(target) and BattleTarget(attacker) then
            local owner = NearbyOwner(inst)
            if IsPrey(attacker) then
                if not HasHealthAdvantage(inst, attacker, owner) then
                    Flee(inst, attacker)
                end
            elseif profile and profile.hunt and not inst._yuna_homebound
                and not bond.retreating and EvadeTarget(inst) == nil
                and not IsDomesticHomeCreature(attacker)
                and (not combat.CanTarget or combat:CanTarget(attacker))
                and HasHealthAdvantage(inst, attacker, owner) then
                inst._yuna_duel_target = attacker
                inst._yuna_duel_owner = owner
                inst._yuna_self_defense = true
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
        elseif combat.target ~= nil and BattleTarget(combat.target) then
            local best = PickBestTarget(inst, combat.target, NearbyOwner(inst))
            if best and best ~= combat.target then
                if inst._yuna_duel_target ~= nil then inst._yuna_duel_target = best end
                combat:SetTarget(best)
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
    local sleeper = cat.components.sleeper
    local sleep_test = sleeper.sleeptestfn
    sleeper:SetSleepTest(function(inst)
        local bond = inst._yuna_bond
        if MenuWaitOwner(inst) ~= nil
            or inst._yuna_pilot or inst._yuna_homebound or inst._yuna_fetch_ball or inst._yuna_move
            or (bond and bond.retreating) or EvadeTarget(inst) ~= nil then
            return false
        end
        local profile = Profile(inst)
        if profile and (profile.order == "stay" or profile.order == "free")
            and not inst.sg:HasAnyStateTag("busy", "moving") and not combat.target
            and not TheWorld.state.israining and not sleeper:IsAsleep()
            and GetTime() - (inst.last_wake_time or 0) >= inst.nap_interval then
            inst.nap_length = math.random(TUNING.MIN_CATNAP_LENGTH or 20, TUNING.MAX_CATNAP_LENGTH or 40)
            inst.last_sleep_time = GetTime()
            return true
        end
        return sleep_test ~= nil and sleep_test(inst) or false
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
    cat:ListenForEvent("yuna_pilot_changed", SyncRetreatSpeed)
    cat:ListenForEvent("enterlimbo", function(inst)
        inst._yuna_recent_hits = nil
        ClearMenuWait(inst)
        SyncRetreatSpeed(inst)
    end)
    cat:ListenForEvent("yuna_catcoon_retreat", ClearMenuWait)
    cat:ListenForEvent("onremove", ClearMenuWait)
    cat:ListenForEvent("death", function(inst)
        inst._yuna_recent_hits = nil
        ClearMenuWait(inst)
        RemoveAdornment(inst)
        SyncRetreatSpeed(inst)
    end)
end

local function MarkerTarget(cat)
    if not cat or not cat:IsValid() or cat.prefab == "yuna_catcoon_lost_soul" or not Profile(cat) then return end
    local room = cat._yuna_den_home
    if room then return room.hole end
    return not cat:IsInLimbo() and cat or nil
end

local function ReactToOwnerCombat(player, threat, was_attacked)
    if not Bond.IsYuna(player) or player._yuna_burrow or not threat or not threat:IsValid()
        or not threat.components.combat or IsPrey(threat) or IsDomesticHomeCreature(threat) then return end
    if not was_attacked and not threat:HasAnyTag("epic", "monster", "hostile", "aggressive")
        and threat.components.combat.target ~= player then return end

    local cat = TheWorld._yuna_companions and TheWorld._yuna_companions[player.userid]
    if not LocalPlayerCanUse(cat, player) or GetOwner(cat) ~= player.userid
        or cat._yuna_bond.retreating or cat._yuna_den_home or cat._yuna_move or cat._yuna_pilot
        or not cat:IsNear(player, 16) then return end
    if cat._yuna_homebound or EvadeTarget(cat) then return end
    local profile, combat = Profile(cat), cat.components.combat
    if profile and profile.hunt and cat:IsNear(threat, 12) and BattleTarget(threat)
        and combat:CanTarget(threat) and HasHealthAdvantage(cat, threat, player) then
        cat._yuna_duel_target, cat._yuna_duel_owner = threat, player
        cat._yuna_self_defense = nil
        cat:PushEvent("yuna_catcoon_retreat") -- release a fetch toy before engaging
        local sleeper = cat.components.sleeper
        if sleeper:IsAsleep() then sleeper:WakeUp() end
        combat:SetTarget(threat)
    else
        Flee(cat, threat)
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

function Companion.Track(player)
    local function OnAttack(inst, data)
        if data then ReactToOwnerCombat(inst, data.target, false) end
    end
    player:ListenForEvent("onattackother", OnAttack)
    player:ListenForEvent("onmissother", OnAttack)
    player:ListenForEvent("attacked", function(inst, data)
        if data then ReactToOwnerCombat(inst, data.attacker, true) end
    end)
    player:ListenForEvent("killed", function(inst, data)
        if data and data.victim then AwardOwnerKill(inst, data.victim) end
    end)
    EnsureWorldKillHook()
    local marker
    player:DoPeriodicTask(1, function(inst)
        local pet = inst.userid and TheWorld._yuna_companions and TheWorld._yuna_companions[inst.userid]
        local has_pet = pet and pet:IsValid() and GetOwner(pet) == inst.userid
        if has_pet then inst:AddTag("yuna_catcoon_owner")
        else inst:RemoveTag("yuna_catcoon_owner") end
        if not TheWorld:HasTag("cave") then
            local alive_pet = has_pet and IsLivingCompanion(pet, inst.userid)
            inst._yuna_has_catcoon = alive_pet and true or false
            if alive_pet and (inst._yuna_pending_catcoon_xp or 0) > 0 then
                local pending = inst._yuna_pending_catcoon_xp
                inst._yuna_pending_catcoon_xp = nil
                Progress.Award(pet, pending)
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
    end)
end

return Companion
