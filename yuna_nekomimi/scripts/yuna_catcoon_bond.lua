local L = require("yuna_strings").speech
local Routine = require("yuna_catcoon_routine")
local Progress = require("yuna_catcoon_progress")
local Bond = {}

local DAY = TUNING.TOTAL_DAY_TIME
local SCHEMA = 2
local TICK = 5
local MEAT_HEAL = 20
local DAILY_LIMIT = 20
local PET_TRUST = 40
local REMARK_INTERVAL = 18
local POINTS = { fetch = 2, meat = 2, fish = 4, pet = 2, company = 2, gift = 1 }
local DAILY_CAP = { fetch = 3, meat = 2, fish = 2, pet = 3, company = 2, gift = 3 }

local function IsYuna(player)
    return player ~= nil and player:IsValid() and player.prefab == "yuna"
        and player.userid ~= nil and player.userid ~= "" and player._projection == nil
        and not player:HasAnyTag("dead", "playerghost", "INLIMBO")
end

local function IsLivingPlayer(player)
    return player ~= nil and player:IsValid()
        and player.userid ~= nil and player.userid ~= "" and player._projection == nil
        and not player:HasAnyTag("dead", "playerghost", "INLIMBO")
end

local function Age(player)
    return player.components.age:GetAge()
end

local function TimeOfDay()
    return Routine.Now()
end

local function Say(player, text)
    if player.components.talker then player.components.talker:Say(text) end
end

local function GetRecord(cat, player)
    local bond = cat._yuna_bond
    return bond and bond.players and player and bond.players[player.userid] or nil
end

function Bond.IsOtherOwner(cat, player)
    local bond = cat._yuna_bond
    return bond ~= nil and bond.owner ~= nil and (not player or player.prefab ~= "yuna" or player.userid ~= bond.owner)
end

Bond.IsYuna, Bond.GetRecord, Bond.SCHEMA = IsYuna, GetRecord, SCHEMA

-- The index is rebuilt from residents and occupied stumps during world load.
local function Index()
    TheWorld._yuna_companions = TheWorld._yuna_companions or {}
    return TheWorld._yuna_companions
end

local function Forget(inst, moving)
    local bond = inst._yuna_bond
    local owner_id = bond and bond.owner
    if owner_id and Index()[owner_id] == inst then
        Index()[owner_id] = nil
    end
    if inst._yuna_care_task then
        inst._yuna_care_task:Cancel()
        inst._yuna_care_task = nil
    end
    if inst:IsValid() then
        inst:RemoveTag("yuna_catcoon_bonding")
        inst:RemoveTag("yuna_pettable")
        inst:RemoveTag("yuna_guest_pettable")
        if inst._yuna_owner_ent then inst._yuna_owner_ent:set(nil) end
    end
    inst._yuna_bond = nil
    if not moving and owner_id and Bond.OnHealthChanged then
        Bond.OnHealthChanged(owner_id)
    end
end

Bond.Forget = Forget

local function CanPetGain(cat, record)
    local bond = cat and cat._yuna_bond
    if not bond or not record then return false end
    local is_owner = bond.owner ~= nil
    if not is_owner and (record.trust or 0) < PET_TRUST then return false end
    local today = record.today
    local same_day = today ~= nil and today.day == TheWorld.state.cycles
    local pets = same_day and (today.pet or 0) or 0
    if pets >= DAILY_CAP.pet then return false end
    local points = same_day and (today.points or 0) or 0
    if not is_owner then return (record.trust or 0) < 100 and points < DAILY_LIMIT end
    return true
end

Bond.CanPetGain = CanPetGain

local function CanGuestPet(cat)
    local bond = cat and cat._yuna_bond
    if not bond or not bond.owner then return false end
    local gp = cat._yuna_guest_pet
    local count = (gp ~= nil and gp.day == TheWorld.state.cycles) and (gp.count or 0) or 0
    return count < DAILY_CAP.pet
end

local function UpdatePetTag(cat)
    local bond = cat._yuna_bond
    if not bond or not bond.players then return end
    local bonding, pettable = bond.owner ~= nil, false
    for _, record in pairs(bond.players) do
        if (record.trust or 0) > 0 then bonding = true end
        if CanPetGain(cat, record) then pettable = true end
    end
    if bonding then cat:AddTag("yuna_catcoon_bonding")
    else cat:RemoveTag("yuna_catcoon_bonding") end
    if pettable then cat:AddTag("yuna_pettable")
    else cat:RemoveTag("yuna_pettable") end
    if CanGuestPet(cat) then cat:AddTag("yuna_guest_pettable")
    else cat:RemoveTag("yuna_guest_pettable") end
end

local function Daily(record)
    if not record.today or record.today.day ~= TheWorld.state.cycles then
        record.today = { day = TheWorld.state.cycles, points = 0, seconds = 0 }
    end
    return record.today
end

-- Count neglect in the survivor's own play time, including time away
-- from the stump. Apply it once, even across multiple inspections or saves.
local function CheckCare(player, record)
    if not record or not player or not player.components or not player.components.age then return 100 end
    local age = Age(player)
    if record.fed == nil or age < record.fed then
        record.fed = age
        record.decay_at = nil
    end
    local due = record.decay_at or (record.fed + 4 * DAY)
    if age >= due then
        local days = math.floor((age - due) / DAY) + 1
        record.trust = math.max(0, record.trust - 2 * days)
        record.decay_at = due + days * DAY
    end
    return record.trust or 0
end

Bond.CheckCare = CheckCare

function Bond.Today(record)
    return Daily(record).points
end

local function CanRemark(player)
    local now = GetTime()
    if now < (player._yuna_catcoon_remark_at or 0) then return false end
    player._yuna_catcoon_remark_at = now + REMARK_INTERVAL
    return math.random() < .45
end

local function Description(cat, player)
    local record = GetRecord(cat, player)
    if not record then return end
    local bond = cat._yuna_bond
    -- Before fitting a collar the player has no command panel.
    if not bond.collar or bond.owner ~= player.userid then
        if bond.owner == player.userid then CheckCare(player, record) end
        return L.bond_status:format(record.trust, Bond.Today(record))
    end
    CheckCare(player, record)
    if not CanRemark(player) then return end
    if cat.components.sleeper and cat.components.sleeper:IsAsleep() then return L.bond_sleep end
    if math.random() < .5 then return L.bond_hello end
    return L["bond_" .. Routine.Tier(record.trust)]
end

-- Keep feedback separate from point awards. A full trust bar should not
-- silence Yuna, and an automatic tick must not speak over an explicit action.
local function Speak(player, kind, record)
    if not CanRemark(player) then return end
    if kind == "pet" then
        if record.trust < 40 then return Say(player, L.bond_pet_shy) end
        return Say(player, record.trust >= 80 and L.bond_pet_purr or L.bond_pet_soft)
    elseif kind == "fetch" then
        return Say(player, Daily(record).fetch == 1 and L.bond_fetch or L.bond_fetch_again)
    end
    local text = L["bond_" .. kind]
    if text then Say(player, text) end
end

local function MaintainLoyalty(cat, player)
    local follower = cat.components.follower
    if follower:GetLeader() == nil then
        player.components.leader:AddFollower(cat)
    end
    if follower:GetLeader() == player and (follower.targettime or 0) < GetTime() + 30 then
        follower:AddLoyaltyTime(120)
    end
end

Bond.MaintainLoyalty = MaintainLoyalty

local function GiftTimer(cat)
    local bond = cat._yuna_bond
    if not bond or not bond.owner or not bond.players or not bond.players[bond.owner] then return end
    local due = bond.gift_due or TimeOfDay()
    bond.gift_due = due
    local delay = (bond.players[bond.owner].trust or 0) < 20 and math.huge or DAY
    cat.hairball_friend_interval, cat.hairball_neutral_interval = delay, delay
    cat.last_hairball_time = GetTime() + math.max(0, due - TimeOfDay()) - DAY
end

local function Tame(cat, player, record)
    local id = player.userid
    local existing = Index()[id]
    if (existing and existing ~= cat and existing:IsValid()) or TheWorld:HasTag("cave") then
        record.trust = 99
        Say(player, L.bond_unavailable)
        return
    end
    local bond = cat._yuna_bond
    bond.owner = id
    bond.players = { [id] = record }
    record.fed = Age(player)
    record.fed = Age(player)
    record.decay_at = nil
    Routine.StoreToy(cat, bond)
    Index()[id] = cat
    cat._yuna_fetch_trust = nil
    Progress.Apply(cat)
    if Bond.OnHealthChanged then Bond.OnHealthChanged(id) end
    bond.gift_due = TimeOfDay() + DAY
    GiftTimer(cat)
    MaintainLoyalty(cat, player)
    Say(player, L.bond_tamed)
end

local Tick

local function Migrate(bond)
    local v = type(bond.schema) == "number" and bond.schema or 1
    if v < 2 then
        if type(bond.players) == "table" then
            for _, rec in pairs(bond.players) do
                if type(rec) == "table" then
                    rec.contentment = nil
                    rec.contented_at = nil
                end
            end
        end
        v = 2
    end
    if type(bond.schema) ~= "number" or bond.schema < SCHEMA then
        bond.schema = v < SCHEMA and SCHEMA or v
    end
end

function Bond.Restore(inst, bond)
    if not bond then return end
    Migrate(bond)
    inst._yuna_bond = bond
    if bond.owner then Index()[bond.owner] = inst end
    if bond.owner and inst.prefab == "catcoonden" then Routine.Stored(inst, bond) end
    if inst.prefab == "catcoon" then
        UpdatePetTag(inst)
        if bond.owner then
            if bond.stored_hp ~= nil and bond.stored_at ~= nil then
                local elapsed = math.max(0, TimeOfDay() - bond.stored_at)
                bond.stored_hp = bond.stored_hp + elapsed * (Progress.MaxHealth(bond) / DAY)
            end
            bond.stored_at = nil
            Progress.Apply(inst)
            GiftTimer(inst)
            if Bond.OnCollarChanged then Bond.OnCollarChanged(inst) end
        end
        if not inst._yuna_care_task then
            inst._yuna_care_task = inst:DoPeriodicTask(TICK, Tick)
        end
    end
    if bond.owner and Bond.OnHealthChanged then Bond.OnHealthChanged(bond.owner) end
end

function Bond.Move(from, to)
    local bond = from._yuna_bond
    if bond and to.prefab == "catcoonden" then
        if bond.owner and from.prefab == "catcoon" and not from._yuna_companion_death
            and not from.components.health:IsDead() then
            bond.stored_hp = from.components.health.currenthealth
            bond.stored_at = TimeOfDay()
        end
        if Bond.OnGoingHome then Bond.OnGoingHome(from, bond) end
    end
    Forget(from, true)
    Bond.Restore(to, bond)
end

local function Reward(cat, player, kind, gain)
    if not IsYuna(player) or Bond.IsOtherOwner(cat, player) or cat._yuna_pilot
        or player.components.leader == nil or player.components.minigame_participator then return end
    local leader = cat.components.follower:GetLeader()
    if leader and leader ~= player then return end
    if not cat._yuna_bond then Bond.Restore(cat, { schema = SCHEMA, players = {} }) end
    local bond = cat._yuna_bond
    local record = GetRecord(cat, player) or { trust = 0 }
    bond.players[player.userid] = record
    local today = Daily(record)
    if bond.owner then
        CheckCare(player, record)
        if kind == "fish" or kind == "meat" then
            record.fed = Age(player)
            record.decay_at = nil
            if not Bond.MayFollow or Bond.MayFollow(cat) then
                cat._yuna_homebound = nil
                MaintainLoyalty(cat, player)
            end
        end
    end
    if Bond.OnActivity then Bond.OnActivity(cat, player, record, kind) end
    if (today[kind] or 0) >= (DAILY_CAP[kind] or 1) then
        UpdatePetTag(cat)
        if kind == "pet" then Speak(player, kind, record) end
        return record
    end
    today[kind] = (today[kind] or 0) + 1
    local points = math.min(POINTS[kind], DAILY_LIMIT - today.points, 100 - record.trust)
    if points <= 0 then
        UpdatePetTag(cat)
        if kind ~= "company" and (kind ~= "fetch" or bond.owner or leader == player) then
            Speak(player, kind, record)
        end
        return record
    end
    local old = record.trust
    record.trust = record.trust + points
    if bond.owner and old < 20 and record.trust >= 20 then GiftTimer(cat) end
    today.points = today.points + points
    if record.trust == 100 and not bond.owner then
        Tame(cat, player, record)
    elseif kind ~= "fetch" or bond.owner or leader == player then
        Speak(player, kind, record)
    end
    UpdatePetTag(cat)
    return record
end

function Bond.Returned(cat, player)
    local record = Reward(cat, player, "fetch")
    return record and record.trust or 0
end

-- Age advances while this survivor is playing. World days still limit gains
-- even if the player disconnects or the resident goes into its stump.
Tick = function(cat)
    local health = cat.components.health
    if cat._yuna_pilot or cat:IsInLimbo() or health:IsDead() then return end
    local bond = cat._yuna_bond
    local sleeper = cat.components.sleeper
    local active_owner
    if bond.owner then
        Routine.StoreToy(cat, bond)
        local record = bond.players[bond.owner]
        local nap = sleeper and sleeper:IsAsleep() and not sleeper:IsInDeepSleep()
            and sleeper:GetTimeAsleep() >= TICK
        local in_stump = cat._yuna_den_home ~= nil and not (cat.components.combat and cat.components.combat.target)
        if (nap or in_stump) and health:IsHurt() then
            local max = health.maxhealth or TUNING.CATCOON_LIFE or 150
            local heal = math.min(max * TICK / DAY, max - (health.currenthealth or 0))
            if heal > 0 then
                health:DoDelta(heal, true, nap and "yuna_catcoon_nap" or "yuna_catcoon_den")
            end
        end
        if bond.heal_to_full and not health:IsHurt() then
            bond.heal_to_full = nil
            bond.rest_until = nil
            if cat._yuna_den_home then cat._yuna_den_home.resident_exit_at = GetTime() end
        end
        for _, owner in ipairs(AllPlayers) do
            if owner.userid == bond.owner and owner.components.age then
                active_owner = owner
                CheckCare(owner, record)
                if (record.trust < 20) ~= (cat.hairball_friend_interval == math.huge) then GiftTimer(cat) end
                break
            end
        end
        Routine.Outside(cat)
        if Bond.OnRetreatChanged then Bond.OnRetreatChanged(cat) end
    end
    UpdatePetTag(cat)
    if cat._yuna_den_home then return end
    local follower = cat.components.follower
    local player = follower:GetLeader()
    cat._yuna_curious = nil
    if not player and not bond.owner and not cat:IsAsleep() and not follower.cached_player_leader_userid then
        for _, candidate in ipairs(AllPlayers) do
            local record = GetRecord(cat, candidate)
            if record and record.trust >= 20 and IsYuna(candidate) and cat:IsNear(candidate, 7) then
                cat._yuna_curious = candidate
                break
            end
        end
    end
    if not player and bond.owner and not cat:IsAsleep() then
        player = active_owner
        if not IsYuna(player) or player._yuna_burrow
            or cat.components.combat.target ~= nil then return end
    end
    if not IsYuna(player) or player._yuna_burrow then return end
    local record = GetRecord(cat, player)
    if not record then return end
    if bond.owner == player.userid then
        -- A follower can attach before its leader appears in AllPlayers.
        if player ~= active_owner then CheckCare(player, record) end
        if (not Bond.MayFollow or Bond.MayFollow(cat))
            and (follower:GetLeader() == player or cat:IsNear(player, 10)) then
            MaintainLoyalty(cat, player)
        end
    end
    if follower:GetLeader() == player and cat:IsNear(player, 10) then
        local today = Daily(record)
        if (today.company or 0) < (DAILY_CAP.company or 1) then
            today.seconds = today.seconds + TICK
            if today.seconds >= 60 then
                today.seconds = 0
                Reward(cat, player, "company")
            end
        end
    end
end

local function FoodKind(player, item)
    if not IsYuna(player) or not item.components.inventoryitem then return end
    local edible = item.components.edible
    if (edible or item:HasTag("catfood")) and player._yuna_is_fish(item) then return "fish", 50 end
    if edible and edible.foodtype == FOODTYPE.MEAT then
        if item:HasTag("monstermeat") or item.prefab:find("monster", 1, true) then return "meat", 15 end
        local small = item.prefab:find("smallmeat", 1, true) or (edible.hungervalue or 25) < 20
        return "meat", small and 20 or 35
    end
end

local function HookTrader(cat)
    local trader = cat.components.trader
    local accepts, receive = trader.test, trader.onaccept
    trader:SetAcceptTest(function(inst, item, giver, count)
        if Bond.IsOtherOwner(inst, giver) or inst._yuna_pilot then return false end
        local follower = inst.components.follower
        if IsYuna(giver) and ((follower:GetLeader() and follower:GetLeader() ~= giver)
            or (follower.cached_player_leader_userid and follower.cached_player_leader_userid ~= giver.userid)) then
            return false
        end
        return accepts(inst, item, giver, count) or FoodKind(giver, item) ~= nil
            or (IsYuna(giver) and Bond.IsGift and Bond.IsGift(item))
    end)
    local accept_gift = trader.AcceptGift
    if accept_gift ~= nil then
        trader.AcceptGift = function(self, giver, item, count, ...)
            local yuna_gift = IsYuna(giver) and item ~= nil and Bond.IsGift and Bond.IsGift(item)
            local inv = yuna_gift and self.inst.components.inventory or nil
            if not inv then
                return accept_gift(self, giver, item, count, ...)
            end
            local prev_give = inv.GiveItem
            local skipped
            inv.GiveItem = function(inv_self, given, ...)
                if not skipped and given ~= nil and Bond.IsGift(given) then
                    skipped = given
                    return true
                end
                return prev_give(inv_self, given, ...)
            end
            local ok, res = pcall(accept_gift, self, giver, item, count, ...)
            inv.GiveItem = prev_give
            if not ok then error(res, 0) end
            if skipped ~= nil and skipped:IsValid() then
                skipped:Remove()
            end
            return res
        end
    end
    trader.onaccept = function(inst, giver, item, count)
        local kind, gain = FoodKind(giver, item)
        local hostile = inst.components.combat.target == giver
        local gift = IsYuna(giver) and not hostile and Bond.IsGift and Bond.IsGift(item)
        receive(inst, giver, item, count)
        if gift and item ~= nil and item:IsValid() then item:Remove() end
        if gift then
            local record = Reward(inst, giver, "gift")
            if Bond.OnGift then Bond.OnGift(inst, giver, record) end
        end
        if inst._yuna_bond and inst._yuna_bond.owner and Bond.MayFollow and not Bond.MayFollow(inst) then
            inst.components.follower:StopFollowing()
        end
        if kind and not hostile then
            local health = inst.components.health
            if health and health.DoDelta and not health:IsDead() then
                health:DoDelta(MEAT_HEAL, nil, "yuna_catcoon_feed")
                if inst._yuna_bond and inst._yuna_bond.heal_to_full and not health:IsHurt() then
                    inst._yuna_bond.heal_to_full = nil
                    inst._yuna_bond.rest_until = nil
                    if inst._yuna_den_home then inst._yuna_den_home.resident_exit_at = GetTime() end
                end
            end
            Reward(inst, giver, kind, gain)
        end
        if inst._yuna_bond and inst._yuna_bond.owner then GiftTimer(inst) end
    end
end

function Bond.ConfigureBrain(brain)
    local cat, root = brain.inst, brain.bt.root
    local return_home = DoAction(cat, function(inst)
        if not inst._yuna_homebound or inst._yuna_den_home or inst._yuna_pilot
            or inst.sg:HasStateTag("busy") or inst.components.follower:GetLeader() then return end
        local home = inst.components.homeseeker and inst.components.homeseeker.home
        if home and home:IsValid() and not home:HasAnyTag("fire", "burnt") then
            return BufferedAction(inst, home, ACTIONS.GOHOME)
        end
        inst._yuna_homebound = nil
        if inst._yuna_bond then inst._yuna_bond.retreating = nil end
        if Bond.OnRetreatChanged then Bond.OnRetreatChanged(inst) end
    end, "Return to hollow stump", true)
    return_home.parent = root
    -- Finish the trip before ordinary following, toys and wandering.
    table.insert(root.children, math.min(4, #root.children + 1), return_home)
    local greet = WhileNode(function()
        local player = cat._yuna_curious
        return IsYuna(player) and cat:IsNear(player, 8) and not cat._yuna_den_home
            and not cat.components.follower:GetLeader() and not cat._yuna_pilot
    end, "Greet familiar Yuna", Follow(cat, function() return cat._yuna_curious end, 0, 2, 8, false))
    greet.parent = root
    -- The native last two choices are fleeing from players and wandering.
    table.insert(root.children, math.max(1, #root.children - 1), greet)
end

function Bond.CanDistract(cat)
    local target = cat.components.combat.target
    return (cat.components.combat.lastattacker == nil
            or GetTime() - cat.components.combat:GetLastAttackedTime() >= 4)
        and (target == nil or (target:HasAnyTag("prey", "smallcreature", "bird")
            and not target:HasAnyTag("player", "monster", "hostile", "aggressive")))
end

function Bond.Collect(cat, player, actions, right)
    if not right and cat.prefab == "catcoon" and not cat:HasAnyTag("dead", "yuna_possessed", "INLIMBO") then
        if IsYuna(player) then
            local is_guest_yuna
            if cat._yuna_bond then
                is_guest_yuna = cat._yuna_bond.owner ~= nil and cat._yuna_bond.owner ~= player.userid
            elseif cat:HasTag("yuna_collared") then
                if cat._yuna_owner_ent then
                    is_guest_yuna = cat._yuna_owner_ent:value() ~= player
                else
                    is_guest_yuna = not player:HasTag("yuna_catcoon_owner")
                end
            end
            if is_guest_yuna then
                if not cat:HasTag("sleeping") and cat:HasTag("yuna_guest_pettable") then
                    table.insert(actions, ACTIONS.YUNA_PET_CATCOON)
                end
            elseif cat:HasTag("yuna_pettable") or (cat:HasTag("sleeping") and cat:HasTag("yuna_collared")) then
                table.insert(actions, ACTIONS.YUNA_PET_CATCOON)
            end
        elseif IsLivingPlayer(player) and cat:HasTag("yuna_collared")
            and not cat:HasTag("sleeping") and cat:HasTag("yuna_guest_pettable") then
            table.insert(actions, ACTIONS.YUNA_PET_CATCOON)
        end
    end
end

function Bond.Pet(act)
    local cat, player = act.target, act.doer
    if not IsLivingPlayer(player) or not cat or not cat:IsValid() or cat.prefab ~= "catcoon"
        or cat._yuna_pilot or cat:IsInLimbo() or cat.components.health:IsDead()
        or not cat:IsNear(player, 3) or not Bond.CanDistract(cat) then return false end
    local sleeper = cat.components.sleeper
    local is_sleeping = (sleeper ~= nil and sleeper:IsAsleep())
        or (cat.sg ~= nil and cat.sg:HasStateTag("sleeping"))
    if is_sleeping then
        if not IsYuna(player) or Bond.IsOtherOwner(cat, player) then return false end
        local follower = cat.components.follower
        if (follower:GetLeader() and follower:GetLeader() ~= player)
            or (follower.cached_player_leader_userid and follower.cached_player_leader_userid ~= player.userid) then
            return false
        end
        if sleeper ~= nil and sleeper.WakeUp ~= nil then
            sleeper:WakeUp()
        elseif cat.sg ~= nil and cat.sg.GoToState ~= nil then
            cat.sg:GoToState("wake")
        end
        return true
    end
    if cat.sg:HasAnyStateTag("busy", "frozen", "panic", "sleeping") then return false end
    local bond = cat._yuna_bond
    if bond and bond.owner and Bond.IsOtherOwner(cat, player) then
        if not CanGuestPet(cat) then return false end
        if cat.components.combat.target then cat.components.combat:DropTarget() end
        cat.components.locomotor:Clear()
        cat:ForceFacePoint(player.Transform:GetWorldPosition())
        local owner_rec = bond.players and bond.players[bond.owner]
        cat.sg:GoToState(((owner_rec and owner_rec.trust) or 100) < 40 and "hiss" or "pawground")
        local day = TheWorld.state.cycles
        local gp = cat._yuna_guest_pet
        local count = (gp ~= nil and gp.day == day) and (gp.count or 0) or 0
        cat._yuna_guest_pet = { day = day, count = count + 1 }
        UpdatePetTag(cat)
        return true
    end
    if not IsYuna(player) then return false end
    local record = GetRecord(cat, player)
    if not record or Bond.IsOtherOwner(cat, player) or
        (record.trust < PET_TRUST and not cat._yuna_bond.owner) then
        Say(player, L.bond_shy)
        return true
    end
    local follower = cat.components.follower
    if (follower:GetLeader() and follower:GetLeader() ~= player)
        or (follower.cached_player_leader_userid and follower.cached_player_leader_userid ~= player.userid) then
        return false
    end
    if cat.components.combat.target then cat.components.combat:DropTarget() end
    cat.components.locomotor:Clear()
    cat:ForceFacePoint(player.Transform:GetWorldPosition())
    cat.sg:GoToState((record.trust or 0) < 40 and "hiss" or "pawground")
    Reward(cat, player, "pet")
    return true
end

function Bond.Attach(cat)
    if cat.WatchWorldState then
        cat:WatchWorldState("cycles", function(inst)
            if inst._yuna_bond then UpdatePetTag(inst) end
        end)
    end
    cat:ListenForEvent("onremove", Forget)
    cat:ListenForEvent("death", function(inst)
        if Bond.OnDeath then Bond.OnDeath(inst) end
        Forget(inst)
    end)
    cat:ListenForEvent("attacked", function(inst, data)
        local player = data and data.attacker
        local record = player and GetRecord(inst, player)
        if not record then return end
        if not IsYuna(player) then return end
        record.trust = math.max(0, record.trust - 15)
        if inst._yuna_bond.owner then GiftTimer(inst) end
        if inst._yuna_fetch_trust then inst._yuna_fetch_trust[player.userid] = nil end
        UpdatePetTag(inst)
        if CanRemark(player) then Say(player, L.bond_sorry) end
    end)
    HookTrader(cat)
    local inspect = cat.components.inspectable
    local original = inspect.getspecialdescription
    inspect.getspecialdescription = function(inst, viewer)
        if IsYuna(viewer) then
            local text = Description(inst, viewer)
            if text then return text end
        end
        if original then return original(inst, viewer) end
    end
    local pick = cat.PickRandomGift
    cat.PickRandomGift = function(inst, ...)
        if inst._yuna_bond and inst._yuna_bond.owner and not inst._yuna_pilot then
            inst._yuna_bond.gift_due = TimeOfDay() + DAY
            GiftTimer(inst)
        end
        return pick(inst, ...)
    end
end

function Bond.AttachStump(den)
    den:ListenForEvent("onremove", function(inst)
        if Bond.OnStumpLost then Bond.OnStumpLost(inst) end
        Forget(inst)
    end)
end

return Bond
