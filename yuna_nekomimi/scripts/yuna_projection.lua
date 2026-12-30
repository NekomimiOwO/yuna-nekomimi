local L = require("yuna_strings").speech
-- All decisions about movement, ownership and combat are made by the server.
local Bell = require("yuna_bell")
local Blink = require("yuna_blink")
local Spirit = {}
local STATE = "yuna_projection"
local RETURN_STATE = "yuna_projection_return"
local BIRD_FLY_STATE = "yuna_bird_fly"
local TETHER = 36
local REACH = 5
local SELECT_RANGE = 24
local APPROACH_TIMEOUT = 9
local ATTACK_RANGE = 10
local MIN_PROJECT_MANA = 5
local BRAIN_REASON = "yuna_possession"
local ANIMAL_TAGS = {
    "yuna_mod_npc",
    "animal", "smallcreature", "largecreature", "insect", "bird", "fish", "oceanfish",
    "hound", "spider", "bat", "worm", "squid", "otter", "slurper", "lavae", "monkey",
    "berrythief", "perd", "walrus", "pig", "manrabbit", "merm", "critter", "birchnutdrake",
}
local EXCLUDED = {
    "epic", "smallepic", "boss", "raidboss", "miniboss", "rabbitking", "lordfruitfly",
    "player", "playerghost", "ghost", "structure", "wall", "mech", "INLIMBO",
    "chess", "shadowthrall", "crabking_claw", "bigbernie", "eyeofterror",
    "FX", "deadcreature", "corpse", "shadowminion", "shadowchesspiece", "shadowcreature",
}
local HOST_EVENTS = { "enterlimbo", "riderchanged" }
local released_hosts = setmetatable({}, { __mode = "k" })
local sanity_shadows = setmetatable({}, { __mode = "k" })

local function ProtectCombatPair(combat, blocked_target)
    local should_aggro = combat.ShouldAggro
    function combat:ShouldAggro(target, ...)
        if target ~= nil and blocked_target(target) then return false end
        return should_aggro(self, target, ...)
    end

    local can_hit = combat.CanHitTarget
    function combat:CanHitTarget(target, ...)
        if target ~= nil and blocked_target(target) then return false end
        return can_hit(self, target, ...)
    end
end

function Spirit.ConfigureShadowCombat(combat)
    local shadow = combat.inst
    if shadow:HasTag("shadowcreature") then
        sanity_shadows[shadow] = true
        ProtectCombatPair(combat, function(target) return released_hosts[target] end)
    end
end

local function DropShadowTarget(attacker, target)
    local combat = attacker.components.combat
    if combat == nil then return end
    if combat.target == target then combat:DropTarget() end
    if combat.lasttargetGUID == target.GUID then combat:SetLastTarget(nil) end
    local brain = attacker.brain
    if brain ~= nil then
        if brain.mytarget == target and brain.SetTarget ~= nil then brain:SetTarget(combat.target) end
        if brain._harasstarget == target then brain._harasstarget = nil end
    end
    local sg = attacker.sg
    if sg ~= nil and sg.statemem ~= nil and sg.statemem.target == target and sg:HasStateTag("attack")
        and (attacker.components.health == nil or not attacker.components.health:IsDead()) then
        sg:GoToState("idle")
    end
end

local function ReleaseShadowAggro(animal, combat)
    released_hosts[animal] = true
    if combat ~= nil and not combat._yuna_shadow_filter then
        combat._yuna_shadow_filter = true
        ProtectCombatPair(combat, function(target)
            return released_hosts[animal] and target ~= nil and target.HasTag ~= nil and target:HasTag("shadowcreature")
        end)
    end
    for shadow in pairs(sanity_shadows) do
        if shadow:IsValid() then
            DropShadowTarget(shadow, animal)
            DropShadowTarget(animal, shadow)
        end
    end
end

local function IsCatcoonItemPlay(state)
    return state == "pawgroundaction" or state == "pounceplayaction"
end

function Spirit.ConfigureCatcoon(sg)
    for _, name in ipairs({ "hiss", "pawgroundaction", "pounceplayaction" }) do
        local state = sg.states[name]
        if state ~= nil and state.onenter ~= nil then
            local enter = state.onenter
            state.onenter = function(inst, ...)
                if inst._yuna_pilot ~= nil then
                    if name == "hiss" then inst.hiss = false end
                    inst:ClearBufferedAction()
                    inst.sg:GoToState("idle")
                    return
                elseif name == "hiss" and inst._yuna_bond ~= nil and inst._yuna_bond.owner ~= nil
                    and (inst._yuna_bond.retreating or inst._yuna_homebound
                        or (inst._yuna_evade_target ~= nil and (inst._yuna_evade_until or 0) > GetTime())) then
                    inst.hiss = false
                    inst.sg:GoToState("idle")
                    return
                end
                return enter(inst, ...)
            end
        end
    end

    local doattack = sg.events ~= nil and sg.events.doattack or nil
    if doattack ~= nil and doattack.fn ~= nil then
        local on_doattack = doattack.fn
        doattack.fn = function(inst, data, ...)
            local target = data and data.target
            if (inst._yuna_pilot ~= nil or (inst._yuna_bond ~= nil and inst._yuna_bond.owner ~= nil))
                and target ~= nil and target:IsValid()
                and target:HasTag("cattoyairborne")
                and target.components ~= nil and target.components.combat ~= nil
                and (target.components.combat.defaultdamage or 0) > 0
                and inst.components.health ~= nil and not inst.components.health:IsDead()
                and not inst.sg:HasStateTag("busy") then
                local melee = TUNING.CATCOON_MELEE_RANGE or 3
                if inst:GetDistanceSqToInst(target) > melee * melee then
                    inst.sg:GoToState("pounceattack", target)
                else
                    inst.sg:GoToState("attack", target)
                end
                return
            end
            return on_doattack(inst, data, ...)
        end
    end

    local pounceattack = sg.states.pounceattack
    if pounceattack ~= nil and pounceattack.onenter ~= nil then
        local enter = pounceattack.onenter
        pounceattack.onenter = function(inst, ...)
            local result = enter(inst, ...)
            if inst._yuna_bond ~= nil and inst._yuna_bond.owner ~= nil and inst._yuna_pilot == nil then
                inst.hiss = false
            end
            return result
        end
    end

    for _, name in ipairs({ "pounceattack", "pounceplay" }) do
        local state = sg.states[name]
        local animover = state and state.events and state.events.animover
        if animover and animover.fn then
            local finish = animover.fn
            animover.fn = function(inst, ...)
                local bond = inst._yuna_bond
                if not inst._yuna_pilot and bond and bond.owner
                    and (bond.retreating or inst._yuna_homebound or
                        (inst._yuna_evade_target ~= nil and (inst._yuna_evade_until or 0) > GetTime())) then
                    -- The native handler must take its idle branch to finish the jump.
                    inst.hiss = false
                end
                return finish(inst, ...)
            end
        end
    end

    local hairball = sg.states.hairball
    if hairball == nil then return end
    local enter = hairball.onenter
    hairball.onenter = function(inst, ...)
        if inst._yuna_pilot == nil then
            if enter ~= nil then return enter(inst, ...) end
            return
        end

        -- The vanilla timeline spawns the gift, then may remove it during
        -- the optional play animation. Keep the gift and skip that animation.
        inst.Physics:Stop()
        inst.AnimState:PushAnimation("furball", false)
        inst.hairballfollowup = false
        inst.sg.statemem.yuna_keep_hairball_gift = true
    end
    local queueover = hairball.events ~= nil and hairball.events.animqueueover or nil
    if queueover ~= nil and queueover.fn ~= nil then
        local finish = queueover.fn
        queueover.fn = function(inst, ...)
            if inst.sg.statemem.yuna_keep_hairball_gift then
                inst.sg:GoToState("idle")
            else
                return finish(inst, ...)
            end
        end
    end
end

function Spirit.ConfigureGingerbreadPig(sg)
    -- Proximity can queue the scare one frame before the possession starts.
    local near = sg.events.onplayernear
    if near == nil then return end
    local onnear = near.fn
    near.fn = function(inst, ...)
        if inst._yuna_pilot == nil then return onnear(inst, ...) end
    end
end

local function EndFlightProtection(inst, nextstate)
    if inst._yuna_airborne and nextstate ~= "glide" then
        inst._yuna_airborne = nil
        inst:RemoveTag("untrappable")
    end
end

function Spirit.ConfigureBird(sg)
    -- Keep the native trap poll from catching a bird on ascent or descent.
    local glide = sg.states.glide
    if glide ~= nil then
        local exit = glide.onexit
        glide.onexit = function(inst, nextstate)
            EndFlightProtection(inst, nextstate)
            if exit ~= nil then return exit(inst, nextstate) end
        end
    end
    local flyaway = sg.states.flyaway
    if flyaway ~= nil then
        local enter = flyaway.onenter
        flyaway.onenter = function(inst, ...)
            -- Fright and hit events request the native flight that despawns the bird.
            if inst._yuna_pilot ~= nil then
                local _, height = inst.Transform:GetWorldPosition()
                inst.sg:GoToState(height > .1 and "glide" or "idle")
                return
            end
            if enter ~= nil then return enter(inst, ...) end
        end
    end
end

local function IsEntity(target)
    return type(target) == "table" and target.entity ~= nil and target:IsValid()
        and target.Transform ~= nil and target.components ~= nil
end

local Bond = require("yuna_catcoon_bond")

local function IsProtected(player, target)
    if target.prefab == "catcoon" and Bond.IsOtherOwner(target, player) then return true end
    if target.isplayer or target:HasAnyTag("player", "playerghost") or (target._yuna_pilot ~= nil and target._yuna_pilot ~= player) then
        return true
    end
    local rideable = target.components.rideable
    if rideable ~= nil and rideable:IsBeingRidden() then
        return true
    end
    local follower = target.components.follower
    if follower ~= nil and follower.cached_player_leader_userid ~= nil
        and follower.cached_player_leader_userid ~= player.userid then
        return true
    end
    local leader = follower ~= nil and follower:GetLeader() or nil
    if leader ~= nil and leader.components.inventoryitem ~= nil then
        leader = leader.components.inventoryitem:GetGrandOwner() or leader
    end
    return leader ~= nil and leader ~= player and leader:HasTag("player")
end

-- Prefabs registered by enabled mods are collected after modmain runs.
-- Cache by prefab, but check components and protections per entity.
local mod_prefabs = {}
local function IsModPrefab(name)
    if name == nil then return false end
    if mod_prefabs[name] == nil then
        mod_prefabs[name] = false
        for _, modname in ipairs(ModManager:GetEnabledModNames()) do
            local mod = ModManager:GetMod(modname)
            if mod ~= nil and mod.Prefabs ~= nil and mod.Prefabs[name] ~= nil then
                mod_prefabs[name] = true
                break
            end
        end
    end
    return mod_prefabs[name]
end

local function SupportsAttack(inst)
    local sg = inst.sg
    if inst.components.combat == nil or sg == nil or sg.currentstate == nil then
        return false
    end
    if sg:IsListeningForEvent("doattack") or sg.sg.name == "shark" then
        return true
    end
    -- Some mod NPCs handle Combat:TryAttack directly on the entity.
    local listeners = inst.event_listeners and inst.event_listeners.doattack
    return listeners ~= nil and listeners[inst] ~= nil and inst:HasTag("yuna_mod_npc")
end

function Spirit.ConfigureHost(inst)
    if not inst:IsValid() or inst.components.locomotor == nil or inst.sg == nil
        or inst.sg.sg == nil or inst.sg.currentstate == nil then
        return
    end
    if inst.Network ~= nil and inst.Physics ~= nil and inst.AnimState ~= nil
        and inst.components.health ~= nil and inst.components.bosstargeter == nil
        and not inst.isplayer and not inst:HasAnyTag(EXCLUDED) and not inst:HasTag("invisible")
        and (inst.brainfn ~= nil or inst.sg:IsListeningForEvent("locomote")
            or inst:HasAnyTag("npc", "monster", "character", "animal"))
        and IsModPrefab(inst.prefab) then
        inst:AddTag("yuna_mod_npc")
    end
    if SupportsAttack(inst) then
        inst:AddTag("yuna_can_attack")
    end
end

local function IsDivingHost(target, pilot)
    return pilot ~= nil and target._yuna_pilot == pilot
        and target.sg ~= nil and target.sg:HasStateTag("diving")
end

local function AllowInvisibleHost(target, pilot)
    return target.prefab == "worm" or IsDivingHost(target, pilot)
end

local function IsAnimal(target, pilot)
    if not IsEntity(target) or target.isplayer or target.prefab == "bernie_active" or target:HasAnyTag(EXCLUDED)
        or (target:HasTag("invisible") and not AllowInvisibleHost(target, pilot))
        or (target.prefab ~= "gingerbreadpig" and not target:HasAnyTag(ANIMAL_TAGS))
        or target.components.bosstargeter ~= nil or target.components.locomotor == nil
        or target.sg == nil or target.sg.sg == nil or target.sg.currentstate == nil
        or target.Physics == nil or target:IsInLimbo()
        or target.entity:GetParent() ~= nil or (not target.entity:IsVisible() and not IsDivingHost(target, pilot)) then
        return false
    end
    local fish = target.components.oceanfishable
    local health = target.components.health
    return (health ~= nil and not health:IsDead() or health == nil and fish ~= nil)
        and (fish == nil or fish:GetRod() == nil)
        and not target.sg:HasStateTag("dead")
        and (pilot ~= nil and target._yuna_pilot == pilot or not target.sg:HasStateTag("flight"))
end

local SyncActions

local function SetVessel(player, vessel)
    local session = player._projection
    local seq = ((player._yuna_vessel_seq_counter or 0) % 65535) + 1
    player._yuna_vessel_seq_counter = seq
    session.vessel = vessel
    session.seq = seq
    session.direction = nil
    session.target = nil
    session.clicked_attack = nil
    session.chase_target = nil
    session.approach_target = nil
    player._yuna_spirit_target:set(nil)
    session.moving = false
    session.lastattack = nil
    session.attacking = false
    session.sprinting = false
    session.special_cd = 0
    session.next_action_check = nil
    SyncActions(player, session, GetTime())
    player._yuna_vessel_seq:set(seq)
    player._yuna_vessel:set(vessel)
    -- Local hosts don't receive their own dirty event.
    if player == ThePlayer then
        player:PushEvent("yuna_vesseldirty")
    end
end

local function SetAnimalSprint(player, animal, active)
    local locomotor = animal.components.locomotor
    if locomotor ~= nil then
        if active then
            locomotor:SetExternalSpeedMultiplier(player, "yuna_sprint", 1.55)
        else
            locomotor:RemoveExternalSpeedMultiplier(player, "yuna_sprint")
        end
    end
    -- The mole's dig states and dirt effects run at the original animation cadence.
    local sg = animal.sg
    if animal.AnimState ~= nil and not (sg ~= nil and sg.sg.name == "mole") then
        animal.AnimState:SetDeltaTimeMultiplier(active and 1.45 or 1)
    end
end

local function HasEnoughMana(player)
    if player.GetYunaMana ~= nil and player:GetYunaMana() < MIN_PROJECT_MANA then
        if player.components.talker ~= nil then
            player.components.talker:Say(L.need_spirit)
        end
        return false
    end
    return true
end

local function SyncAnimalHealth(player, animal, force)
    if player == nil or player._yuna_animal_hp == nil or player._yuna_animal_maxhp == nil then
        return
    end
    local cur, max = 0, 0
    if IsEntity(animal) and animal.components.health ~= nil then
        cur = math.clamp(math.ceil(animal.components.health.currenthealth), 0, 65535)
        max = math.clamp(math.ceil(animal.components.health.maxhealth), 1, 65535)
    end
    local session = player._projection
    if not force and session ~= nil and session.synced_hp == cur and session.synced_maxhp == max then
        return
    end
    if session ~= nil then
        session.synced_hp = cur
        session.synced_maxhp = max
    end
    player._yuna_animal_hp:set(cur)
    player._yuna_animal_maxhp:set(max)
    if player == ThePlayer then
        player:PushEvent("yuna_animal_hpdirty")
    end
end

-- Sample actual HP, not incoming hits. DST sends death before the lethal
-- healthdelta. Capture that last loss before ReleaseAnimal clears the session.
local function TrackAnimalLoss(session, animal)
    local hp = animal.components.health
    if hp == nil or session.last_hp == nil then
        return 0
    end
    local current = math.max(0, hp.currenthealth)
    local lost = math.max(0, session.last_hp - current)
    session.hp_lost = math.min(session.hp_cap, session.hp_lost + lost)
    session.last_hp = current
    return session.hp_lost
end
local function ReleaseAnimal(player, removed)
    local session = player._projection
    local animal = session.animal
    if animal == nil then
        return
    end
    session.animal = nil
    if session.vessel == animal then
        session.vessel = nil
    end
    local marker = session.possession_marker
    session.possession_marker = nil
    if marker ~= nil and marker:IsValid() then
        marker:Remove()
    end
    session.hp_cap, session.hp_lost, session.last_hp = nil, nil, nil
    session.sprinting = false
    Blink.EndImmunity(animal, session)
    if session.animalhealthdelta ~= nil then
        player:RemoveEventCallback("healthdelta", session.animalhealthdelta, animal)
        session.animalhealthdelta = nil
    end
    SyncAnimalHealth(player, nil, true)
    local proximity_mode = session.proximity_mode
    session.proximity_mode = nil
    local added_character_tag = session.added_character_tag
    session.added_character_tag = nil
    for _, event in ipairs(HOST_EVENTS) do
        player:RemoveEventCallback(event, session.lostanimal, animal)
    end
    player:RemoveEventCallback("onremove", session.animalremoved, animal)
    if session.animaldied ~= nil then
        player:RemoveEventCallback("death", session.animaldied, animal)
    end
    player:RemoveEventCallback("trapped", session.ontrap, animal)
    player:RemoveEventCallback("ontrapped", session.oncapture, animal)
    session.trap, session.ontrap, session.oncapture = nil, nil, nil
    animal._yuna_pilot = nil
    session.host_x, session.host_z = nil, nil
    if removed or not animal:IsValid() then
        session.retarget = nil
        session.keeptarget = nil
        session.sleeptest = nil
        return
    end
    animal:RemoveTag("yuna_possessed")
    if animal._yuna_show_name then animal:PushEvent("yuna_pilot_changed") end
    if added_character_tag then
        animal:RemoveTag("character")
    end
    SetAnimalSprint(player, animal, false)
    if not animal:IsInLimbo() and animal.components.locomotor ~= nil
        and (animal.components.health == nil or not animal.components.health:IsDead()) then
        animal.components.locomotor:Stop()
    end
    local sleeper = animal.components.sleeper
    if sleeper ~= nil and session.sleeptest ~= nil and sleeper.sleeptestfn == nil then
        sleeper:SetSleepTest(session.sleeptest)
    end
    session.sleeptest = nil
    local combat = animal.components.combat
    ReleaseShadowAggro(animal, combat)
    local bond = animal.prefab == "catcoon" and animal._yuna_bond
    if combat ~= nil and combat.target ~= nil
        and ((bond and bond.owner) or combat.target == session.lastattack) then
        combat:DropTarget()
    end
    if session.retarget ~= nil and combat ~= nil and combat.targetfn == nil then
        combat:SetRetargetFunction(session.retarget.period, session.retarget.fn)
    end
    session.retarget = nil
    if session.keeptarget ~= nil and combat ~= nil then
        combat:SetKeepTargetFunction(session.keeptarget)
    end
    session.keeptarget = nil
    local health = animal.components.health
    if animal.sg ~= nil and animal.sg.sg ~= nil and animal.sg.sg.name == "bird"
        and animal.sg.currentstate ~= nil and not animal:IsInLimbo()
        and (health == nil or not health:IsDead()) then
        local _, y, _ = animal.Transform:GetWorldPosition()
        if animal.sg.currentstate.name == BIRD_FLY_STATE or y > 0.2 then
            animal.sg:GoToState("glide")
        end
    end
    local proximity = animal.components.playerprox
    if proximity_mode ~= nil and proximity ~= nil then
        proximity.targetmode = proximity_mode
        proximity:Schedule()
    end
    animal:RestartBrain(BRAIN_REASON)
end

local function RememberHostPosition(session, animal)
    if not animal:IsInLimbo() then
        local x, _, z = animal.Transform:GetWorldPosition()
        session.host_x, session.host_z = x, z
    end
end

local function FloatFree(player, x, z)
    if x == nil or z == nil then
        x, _, z = player.Transform:GetWorldPosition()
    end
    local spirit = SpawnPrefab("yuna_spirit")
    if spirit == nil then
        Spirit.Return(player, false)
        return
    end
    spirit.Physics:Teleport(x, 0, z)
    SetVessel(player, spirit)
end

local function EndProjection(player)
    local session = player._projection
    if session == nil then
        return
    end
    session.task:Cancel()
    if session.hidetask ~= nil then
        session.hidetask:Cancel()
        session.hidetask = nil
    end
    if session.onattacked ~= nil then
        player:RemoveEventCallback("attacked", session.onattacked)
    end
    if session.ghost_mode then
        player:RemoveEventCallback("respawnfromghost", EndProjection)
        player:RemoveEventCallback("ms_respawnedfromghost", EndProjection)
    end
    player:RemoveEventCallback("death", EndProjection)
    player:RemoveEventCallback("onremove", EndProjection)
    if session.ghost_mode and IsEntity(session.animal) then
        RememberHostPosition(session, session.animal)
    end
    local hx, hz = session.host_x, session.host_z
    if session.animal ~= nil then
        ReleaseAnimal(player)
    elseif IsEntity(session.vessel) and session.vessel.prefab == "yuna_spirit" then
        if session.dissipate_spirit and session.vessel.Dissipate ~= nil then
            session.vessel:Dissipate()
        else
            session.vessel:Remove()
        end
    end
    if session.ghost_mode then
        player:Show()
        player:RemoveTag("NOCLICK")
        if session.added_notarget then
            player:RemoveTag("notarget")
        end
        if player.Physics ~= nil then
            player.Physics:SetActive(true)
            local px, _, pz = player.Transform:GetWorldPosition()
            player.Physics:Teleport(hx or px, 0, hz or pz)
        end
        if player.Light ~= nil and player:HasTag("playerghost") then
            player.Light:Enable(true)
        end
    end
    SetVessel(player, nil)
    player._projection = nil
    local controller = player.components.playercontroller
    if not session.entering_return and session.disabledcontroller
        and not player:HasTag("reviving")
        and controller ~= nil and controller.classified ~= nil then
        controller:Enable(true)
    end
end

function Spirit.Return(player, animate)
    if player == nil or player._projection == nil then
        return
    end
    local session = player._projection
    local state_name = player.sg ~= nil and player.sg.currentstate ~= nil and player.sg.currentstate.name or nil
    if session.ghost_mode then
        if state_name == STATE then
            player.sg:GoToState(animate and player:HasTag("playerghost") and "appear" or "idle")
        else
            EndProjection(player)
        end
        return
    end
    if animate and state_name == STATE
        and not player:HasTag("playerghost")
        and (player.components.health == nil or not player.components.health:IsDead()) then
        session.entering_return = true
        session.dissipate_spirit = true
        player.sg:GoToState(RETURN_STATE, session.disabledcontroller)
    elseif state_name == STATE then
        player.sg:GoToState("idle")
    else
        EndProjection(player)
    end
end

local function LeaveHost(player, animal, removed)
    local session = player._projection
    if session == nil or session.animal ~= animal then return end
    if IsEntity(animal) then
        RememberHostPosition(session, animal)
    end
    local x, z = session.host_x, session.host_z
    ReleaseAnimal(player, removed)
    if session.ghost_mode then
        if x ~= nil then player.Transform:SetPosition(x, 0, z) end
        Spirit.Return(player, true)
    else
        FloatFree(player, x, z)
    end
end

local function GetAttackRange(animal)
    local combat = animal ~= nil and animal.components ~= nil and animal.components.combat or nil
    local range = combat ~= nil and combat:GetAttackRange() or 0
    return math.min(16, math.max(ATTACK_RANGE, range + 2))
end

local function IsValidSpecialTarget(player, animal, target, range)
    return IsEntity(target) and target ~= animal and not target.isplayer and not IsProtected(player, target)
        and target.components.health ~= nil and not target.components.health:IsDead()
        and not target:HasAnyTag("structure", "wall", "INLIMBO", "companion")
        and target:GetDistanceSqToInst(animal) <= range * range
        and (animal.components.combat == nil or animal.components.combat:CanTarget(target))
end

local function CanAttack(player, animal, target, max_range)
    local combat = animal.components.combat
    local range = max_range or GetAttackRange(animal)
    return SupportsAttack(animal)
        and IsEntity(target) and target ~= animal and not target.isplayer and not IsProtected(player, target)
        and target.components.health ~= nil and not target.components.health:IsDead()
        and not target:HasAnyTag("structure", "wall", "INLIMBO", "companion")
        and target:GetDistanceSqToInst(animal) <= range * range
        and combat:CanTarget(target)
end

local function FindEnemy(player, animal, range)
    local r = range or GetAttackRange(animal)
    local x, y, z = animal.Transform:GetWorldPosition()
    local best, distance
    for _, other in ipairs(TheSim:FindEntities(x, y, z, r, { "_combat" })) do
        if other.components.combat ~= nil and (other:HasTag("hostile") or other.components.combat.target == animal
            or other.components.combat.target == player) and IsValidSpecialTarget(player, animal, other, r) then
            local d = animal:GetDistanceSqToInst(other)
            if distance == nil or d < distance then
                best, distance = other, d
            end
        end
    end
    return best
end

local function GetSpecialTarget(player, animal, session, range)
    local r = range or GetAttackRange(animal)
    if session.target ~= nil and IsValidSpecialTarget(player, animal, session.target, r) then
        return session.target
    end
    local combat = animal.components.combat
    if combat ~= nil and combat.target ~= nil and IsValidSpecialTarget(player, animal, combat.target, r) then
        return combat.target
    end
    return FindEnemy(player, animal, r)
end

local function EquipWeaponItem(animal, key)
    if animal == nil or animal.weaponitems == nil or animal.components.inventory == nil then
        return
    end
    local item = animal.weaponitems[key]
    if item ~= nil and item:IsValid() and animal.components.inventory:GetEquippedItem(EQUIPSLOTS.HANDS) ~= item then
        animal.components.inventory:Equip(item)
    end
end

local function FaceAndSetTarget(animal, target, session)
    if target ~= nil then
        animal:FacePoint(target.Transform:GetWorldPosition())
        if animal.components.combat ~= nil then
            animal.components.combat:SetTarget(target)
        end
        if session ~= nil then
            session.lastattack = target
        end
    end
end

local function MakeStateSpecial(icon, cd, state_name, opts)
    opts = opts or {}
    return {
        icon = icon,
        state = state_name,
        cd = cd,
        cooldown_remaining = opts.cooldown_remaining,
        range = opts.range,
        need_target = opts.need_target,
        run = function(animal, target, sg, session)
            if sg.sg.states[state_name] == nil then
                return false
            end
            if opts.guard ~= nil and not opts.guard(animal, target) then
                return false
            end
            if opts.weapon_item ~= nil then
                EquipWeaponItem(animal, opts.weapon_item)
            end
            if target ~= nil and not opts.no_face then
                FaceAndSetTarget(animal, target, session)
            end
            if opts.arg == "target" then
                sg:GoToState(state_name, target)
            elseif opts.arg == "self" then
                sg:GoToState(state_name, animal)
            elseif opts.arg ~= nil then
                sg:GoToState(state_name, opts.arg)
            else
                sg:GoToState(state_name)
            end
            return true
        end,
    }
end

local HOWL_SPEC = MakeStateSpecial("howl", 4.0, "howl", { arg = { count = 1 } })
local function IsLandShark(animal)
    local sgname = animal.sg ~= nil and animal.sg.sg ~= nil and animal.sg.sg.name or nil
    return (animal.prefab == "shark" or sgname == "shark")
        and animal.components.amphibiouscreature ~= nil
        and not animal.components.amphibiouscreature.in_water
end

local SIMPLE_HOWL_SPEC = MakeStateSpecial("howl", 4.0, "howl")
local BELLOW_SPEC = MakeStateSpecial("bellow", 3.0, "bellow")
local WARRIOR_SPEC = MakeStateSpecial("leap", 2.0, "warrior_attack", { range = 10, need_target = true, arg = "target" })
local TRI_ATTACK_SPEC = {
    icon = "combo",
    state = "tri_attack",
    cd = 2.5,
    range = 6,
    need_target = true,
    run = function(animal, target, sg, session)
        if animal:CanTripleAttack() then
            FaceAndSetTarget(animal, target, session)
            sg:GoToState("tri_attack")
        end
        -- A failed roll also spends the input cooldown, so it cannot be rerolled by spamming.
        return true
    end,
}

local function NativeTimerRemaining(animal, timer)
    local component = animal.components.timer
    return component ~= nil and component:GetTimeLeft(timer) or 0
end

local function NativeTimestampRemaining(last_used, interval, now)
    return last_used ~= nil and last_used + interval - now or 0
end
local function AnotherBuzzardIsStartingFlames(animal, target)
    local x, y, z = animal.Transform:GetWorldPosition()
    for _, other in ipairs(TheSim:FindEntities(x, y, z, 10, { "buzzard", "gestaltmutant" }, { "NOCLICK" })) do
        if other ~= animal and other.sg ~= nil and other.sg.currentstate ~= nil
            and other.sg.currentstate.name == "flamethrower_pre"
            and other.components.combat ~= nil and other.components.combat.target == target then
            return true
        end
    end
    return false
end

local MUTANT_BIRD_SPEC = MakeStateSpecial("acid", 2.5, "shoot", {
    range = 12,
    need_target = true,
    arg = "target",
    guard = function(animal) return animal.LaunchProjectile ~= nil end,
})

local CREATURE_SPECIALS = {
    -- Targeted special attacks
    spider_warrior = WARRIOR_SPEC,
    spider_dropper = WARRIOR_SPEC,
    spider_spitter = MakeStateSpecial("spit", 1.5, "spitter_attack", { range = 12, need_target = true, arg = "target" }),
    spider_moon = MakeStateSpecial("spikes", 2.5, "spike_attack", {
        range = 12,
        need_target = true,
        arg = "target",
        guard = function(animal) return animal.DoSpikeAttack ~= nil end,
    }),
    catcoon = {
        fallback = "hairball",
        icon = "pounce",
        cd = 2.5,
        range = 10,
        run = function(animal, target, sg, session)
            if target == nil or sg.sg.states.pounceattack == nil then return false end
            FaceAndSetTarget(animal, target, session)
            sg:GoToState("pounceattack", target)
            return true
        end,
    },
    squid = {
        icon = "ink",
        cooldown_remaining = function(animal) return NativeTimerRemaining(animal, "ink_cooldown") end,
        range = 12,
        need_target = true,
        run = function(animal, target, _, session)
            FaceAndSetTarget(animal, target, session)
            animal:PushEvent("doink", { target = target })
            return true
        end,
    },
    spat = MakeStateSpecial("spit", 3.0, "launchprojectile", {
        range = 14,
        need_target = true,
        arg = "target",
        weapon_item = "snotbomb",
        guard = function(animal)
            return (animal.weaponitems ~= nil and animal.weaponitems.snotbomb ~= nil and animal.weaponitems.snotbomb:IsValid())
                or (animal.components.combat ~= nil and animal.components.combat:GetWeapon() ~= nil)
        end,
    }),
    walrus = MakeStateSpecial("dart", 2.5, "blowdart", { range = 14, need_target = true, face = true }),
    knight = {
        icon = "charge",
        cd = 3.5,
        range = 12,
        need_target = true,
        run = function(animal, target, _, session)
            FaceAndSetTarget(animal, target, session)
            animal:PushEvent("dojoust", target)
            return true
        end,
    },
    crabking_mob = MakeStateSpecial("spin", 3.0, "spin_attack", { range = 10, need_target = true, arg = "target" }),
    birchnutdrake = MakeStateSpecial("leap", 2.0, "attack_leap", { range = 8, need_target = true, arg = "target" }),
    bird_mutant = MUTANT_BIRD_SPEC,
    bird_mutant_spitter = MUTANT_BIRD_SPEC,
    buzzard = {
        fallback = "taunt",
        icon = "flame",
        cd = 4.0,
        range = 10,
        cooldown_remaining = function(animal, _, icon)
            if icon == "flame" then return NativeTimerRemaining(animal, "flamethrower_cd") end
        end,
        run = function(animal, target, sg, session)
            if animal.canflamethrower and target ~= nil and sg.sg.states.flamethrower_pre ~= nil then
                if AnotherBuzzardIsStartingFlames(animal, target) then return false end
                FaceAndSetTarget(animal, target, session)
                sg:GoToState("flamethrower_pre", target)
                return true
            elseif sg.sg.states.taunt ~= nil then
                sg:GoToState("taunt")
                return true
            end
            return false
        end,
    },
    gnarwail = MakeStateSpecial("slam", 3.5, "body_slam_pre", { range = 10, need_target = true, arg = "target" }),
    monkey = MakeStateSpecial("throw", 2.5, "throw", {
        range = 12,
        need_target = true,
        face = true,
        weapon_item = "thrower",
        guard = function(animal) return animal.HasAmmo ~= nil and animal:HasAmmo() end,
    }),
    -- Self / AoE / no-target specials
    spider_healer = MakeStateSpecial("heal", nil, "heal", {
        range = 10,
        need_target = true,
        arg = "target",
        guard = function(animal) return animal.DoHeal ~= nil end,
        cooldown_remaining = function(animal, now)
            return NativeTimestampRemaining(animal.healtime, TUNING.SPIDER_HEALING_COOLDOWN, now)
        end,
    }),
    mossling = MakeStateSpecial("spin", 4.0, "spin_pre", { range = 10 }),
    mushgnome = MakeStateSpecial("spores", 3.5, "attack_pre", { range = 10, arg = "target" }),
    shark = {
        fallback = "bite",
        icon = "jaws",
        cd = 3.0,
        range = 12,
        run = function(animal, target, sg, session)
            if sg.sg.states.leap ~= nil and (target ~= nil or IsLandShark(animal)) then
                animal.readytoswim = nil
                if target ~= nil then
                    FaceAndSetTarget(animal, target, session)
                end
                sg:GoToState("leap")
                return true
            elseif sg.sg.states.bite ~= nil then
                sg:GoToState("bite")
                return true
            end
            return false
        end,
    },
    hound = HOWL_SPEC,
    firehound = HOWL_SPEC,
    icehound = HOWL_SPEC,
    warglet = HOWL_SPEC,
    moonpig = SIMPLE_HOWL_SPEC,
    werepig = SIMPLE_HOWL_SPEC,
    fruitdragon = {
        icon = "flame",
        cd = 3.5,
        run = function(animal, _, sg)
            if animal._is_ripe and sg.sg.states.attack_fire ~= nil then
                sg:GoToState("attack_fire")
                return true
            elseif sg.sg.states.challenge_attack_pre ~= nil then
                sg:GoToState("challenge_attack_pre")
                return true
            end
            return false
        end,
    },
    cave_vent_mite = MakeStateSpecial("wind", nil, "blow_attack", {
        range = 10,
        need_target = true,
        cooldown_remaining = function(animal, now)
            return NativeTimestampRemaining(animal.blowtime, TUNING.CAVE_MITE_BLOW_COOLDOWN, now)
        end,
    }),
    archive_centipede = MakeStateSpecial("roll", 3.5, "roll_start"),
    molebat = {
        icon = "summon",
        state = "summon_ally",
        range = 10,
        need_target = true,
        cooldown_remaining = function(animal) return NativeTimerRemaining(animal, "resetallysummon") end,
        run = function(animal, target, _, session)
            if animal.ShouldSummonAllies == nil or not animal:ShouldSummonAllies() then return false end
            FaceAndSetTarget(animal, target, session)
            -- The native event starts both the animation and the ally timer.
            animal:PushEvent("summon")
            return true
        end,
    },
    grassgator = MakeStateSpecial("dive", 4.0, "dive", {
        guard = function(animal)
            return not TheWorld:HasTag("cave")
                and animal.components.amphibiouscreature ~= nil
                and animal.components.amphibiouscreature.in_water == true
        end,
    }),
    beefalo = BELLOW_SPEC,
    koalefant_summer = BELLOW_SPEC,
    koalefant_winter = BELLOW_SPEC,
    koalefant = BELLOW_SPEC,
}

local function GetSpecialSpec(animal)
    local graph = animal.sg.sg
    local spec = CREATURE_SPECIALS[animal.prefab] or CREATURE_SPECIALS[graph.name]
    local debuffable = animal.components.debuffable
    if animal.CanTripleAttack ~= nil and debuffable ~= nil and debuffable:HasDebuff("mermkingtridentbuff") then
        spec = TRI_ATTACK_SPEC
    end
    if spec ~= nil and spec.state ~= nil and (graph.states == nil or graph.states[spec.state] == nil) then
        return nil
    end
    return spec
end

local function SpecialIcon(player, animal, session)
    local graph = animal.sg.sg.name
    local state = animal.sg.currentstate.name
    if graph == "bird" then
        return state == BIRD_FLY_STATE and "land" or "takeoff"
    elseif graph == "mole" then
        return animal.isunder and "emerge" or "dig"
    elseif graph == "slurtle" or graph == "rocky"
        or animal.prefab == "spider_hider" or animal.prefab == "rocky" then
        return (state == "shield" or state == "shield_start") and "unhide" or "shell"
    elseif graph == "worm" then
        return (state == "lure" or state == "lure_enter") and "unhide" or "lure"
    end

    local spec = GetSpecialSpec(animal)
    if spec == nil then return "" end
    if spec == CREATURE_SPECIALS.fruitdragon then
        return animal._is_ripe and "flame" or "charge"
    elseif spec == CREATURE_SPECIALS.buzzard and not animal.canflamethrower then
        return "taunt"
    end
    if spec.fallback ~= nil and GetSpecialTarget(player, animal, session, spec.range) == nil then
        return spec.fallback
    end
    return spec.icon or "generic"
end

-- Replicate remaining tenths, so clients need no shared clock or guessed attack period.
local function SetCooldown(netvar, seconds, limit)
    local ticks = math.clamp(math.ceil(seconds * 10), 0, limit or 255)
    if netvar:value() ~= ticks then netvar:set(ticks) end
end

SyncActions = function(player, session, now)
    local animal = session.animal
    if animal == nil then
        player._yuna_special_icon:set("")
        player._yuna_attack_time:set(0)
        player._yuna_special_time:set(0)
        player._yuna_blink_time:set(0)
        return
    end
    local combat = animal.components.combat
    SetCooldown(player._yuna_attack_time, combat ~= nil and combat:GetCooldown() or 0)
    SetCooldown(player._yuna_blink_time, (player._yuna_dodge_cd or 0) - now)
    -- Limit proximity searches for contextual specials to five per second.
    if now >= (session.next_action_check or 0) then
        session.next_action_check = now + .2
        local icon = SpecialIcon(player, animal, session)
        if player._yuna_special_icon:value() ~= icon then
            player._yuna_special_icon:set(icon)
        end
    end
    local icon = player._yuna_special_icon:value()
    local spec = GetSpecialSpec(animal)
    local remaining
    if icon == "hairball" then
        remaining = (player._yuna_hairball_ready_at or 0) - now
    elseif spec ~= nil and spec.cooldown_remaining ~= nil then
        remaining = spec.cooldown_remaining(animal, now, icon)
    end
    remaining = remaining or (session.special_cd - now)
    -- Use whole seconds for long waits to avoid replicating ten updates per second.
    SetCooldown(player._yuna_special_time, remaining > 25 and math.ceil(remaining) or remaining, 65535)
end

local function StopAttackChase(session)
    if session.chase_target ~= nil then
        if session.animal ~= nil and session.animal.components ~= nil and session.animal.components.locomotor ~= nil then
            session.animal.components.locomotor:Stop()
        end
        session.chase_target = nil
        session.moving = false
    end
end

local function ClearAttackOrder(player, session)
    StopAttackChase(session)
    session.target = nil
    if session.clicked_attack ~= nil then
        session.clicked_attack = nil
        player._yuna_spirit_target:set(nil)
    end
end

local function DriveMole(player, session)
    local animal = session.animal
    local sg = animal.sg
    local locomotor = animal.components.locomotor
    local direction = session.direction

    if sg:HasStateTag("busy") or sg:HasStateTag("sleeping") then
        SetAnimalSprint(player, animal, false)
        return
    end
    if direction == nil or sg.currentstate.name == "walk_pst" then
        SetAnimalSprint(player, animal, false)
        if direction == nil and locomotor:WantsToMoveForward() then
            locomotor:Stop()
        end
        session.moving = false
        return
    end

    SetAnimalSprint(player, animal, animal.isunder and session.sprinting)
    if not locomotor:WantsToMoveForward() or sg:HasStateTag("idle") then
        locomotor:WalkInDirection(direction, false)
    elseif sg:HasStateTag("canrotate") then
        -- WalkInDirection sends "locomote" and SGmole restarts walk_pre.
        locomotor:SetMoveDir(direction)
    end
    session.moving = true
end

local function InSpinHitRange(animal, combat, target)
    local range_sq = combat.CalcHitRangeSq ~= nil and combat:CalcHitRangeSq(target)
        or (combat.CalcAttackRangeSq ~= nil and combat:CalcAttackRangeSq(target)) or 6.25
    return animal:GetDistanceSqToInst(target) <= range_sq
end

local function FindSpinTarget(player, animal, session)
    local combat = animal.components.combat
    if combat == nil then return nil end
    if session.target ~= nil and CanAttack(player, animal, session.target, SELECT_RANGE)
        and InSpinHitRange(animal, combat, session.target) then
        return session.target
    end
    if session.lastattack ~= nil and session.lastattack ~= session.target
        and CanAttack(player, animal, session.lastattack, SELECT_RANGE)
        and InSpinHitRange(animal, combat, session.lastattack) then
        return session.lastattack
    end
    local search_range = (combat.GetHitRange ~= nil and combat:GetHitRange() or 2) + 1.5
    local x, y, z = animal.Transform:GetWorldPosition()
    local best, best_dist
    for _, other in ipairs(TheSim:FindEntities(x, y, z, search_range, { "_combat" })) do
        if other.components.combat ~= nil
            and (other:HasTag("hostile") or other.components.combat.target == animal
                or other.components.combat.target == player)
            and CanAttack(player, animal, other, search_range)
            and InSpinHitRange(animal, combat, other) then
            local d = animal:GetDistanceSqToInst(other)
            if best_dist == nil or d < best_dist then
                best, best_dist = other, d
            end
        end
    end
    if best ~= nil then
        return best
    end
    if session.target ~= nil and CanAttack(player, animal, session.target, SELECT_RANGE) then
        return session.target
    end
    return nil
end

local function DriveSpinning(player, session)
    local animal = session.animal
    local combat = animal.components.combat
    local locomotor = animal.components.locomotor
    local direction = session.direction
    local target = session.target
    local max_range = session.clicked_attack ~= nil and SELECT_RANGE or nil
    if target ~= nil and (not CanAttack(player, animal, target, max_range)
        or (not session.ghost_mode and player:GetDistanceSqToInst(target) > TETHER * TETHER)) then
        ClearAttackOrder(player, session)
        target = nil
    end

    local spin_target = FindSpinTarget(player, animal, session)
    if spin_target ~= nil and combat ~= nil and combat.target ~= spin_target then
        combat:SetTarget(spin_target)
        session.lastattack = spin_target
    end

    if locomotor == nil then return end
    if direction ~= nil then
        StopAttackChase(session)
        SetAnimalSprint(player, animal, session.sprinting)
        if locomotor.SetMoveDir ~= nil then
            locomotor:SetMoveDir(direction)
        else
            animal.Transform:SetRotation(direction)
        end
        locomotor:RunInDirection(direction)
        session.moving = true
    elseif target ~= nil and (combat == nil or not InSpinHitRange(animal, combat, target)) then
        local angle = animal:GetAngleToPoint(target.Transform:GetWorldPosition())
        SetAnimalSprint(player, animal, session.sprinting)
        if locomotor.SetMoveDir ~= nil then
            locomotor:SetMoveDir(angle)
        else
            animal.Transform:SetRotation(angle)
        end
        locomotor:RunInDirection(angle)
        session.moving = true
    else
        SetAnimalSprint(player, animal, false)
        if session.moving or (locomotor.WantsToMoveForward ~= nil and locomotor:WantsToMoveForward()) then
            locomotor:Stop()
            session.moving = false
        end
    end
end

local function SyncBirdFloater(animal)
    local floater = animal.components.floater
    if floater == nil or floater.IsFloating == nil or floater.ShouldShowEffect == nil then
        return
    end
    local floating = floater:IsFloating()
    local wants_float = floater:ShouldShowEffect()
    if floating and not wants_float then
        animal:PushEvent("on_no_longer_landed")
    elseif not floating and wants_float then
        animal:PushEvent("on_landed")
    end
end

local function DriveAnimal(player, session)
    local animal = session.animal
    local sg = animal.sg
    if sg.sg.name == "mole" then
        DriveMole(player, session)
        return
    end
    if sg:HasStateTag("spinning") then
        if animal.prefab == "mossling" then DriveSpinning(player, session) end
        return
    end
    if animal.prefab == "mossling" and sg.currentstate ~= nil and sg.currentstate.name == "spin_pre" then
        SetAnimalSprint(player, animal, false)
        local combat = animal.components.combat
        local spin_target = FindSpinTarget(player, animal, session)
        if spin_target ~= nil and combat ~= nil and combat.target ~= spin_target then
            combat:SetTarget(spin_target)
            session.lastattack = spin_target
        end
        return
    end
    if sg:HasStateTag("busy") or sg:HasStateTag("attack") or sg:HasStateTag("sleeping") then
        SetAnimalSprint(player, animal, false)
        return
    end

    local direction = session.direction
    local target = session.target
    local max_range = session.clicked_attack ~= nil and SELECT_RANGE or nil
    if target ~= nil and (not CanAttack(player, animal, target, max_range)
        or (not session.ghost_mode and player:GetDistanceSqToInst(target) > TETHER * TETHER)) then
        ClearAttackOrder(player, session)
        target = nil
    end
    if direction == nil and session.attacking and target == nil and SupportsAttack(animal) then
        target = FindEnemy(player, animal, GetAttackRange(animal))
        if target ~= nil and (session.ghost_mode or player:GetDistanceSqToInst(target) <= TETHER * TETHER) then
            session.target = target
        else
            target = nil
        end
    end

    if target ~= nil then
        if animal.prefab == "spat" then
            EquipWeaponItem(animal, "meleeweapon")
        elseif animal.prefab == "monkey" then
            EquipWeaponItem(animal, "hitter")
        end
        local combat = animal.components.combat
        if animal:GetDistanceSqToInst(target) <= combat:CalcAttackRangeSq(target) then
            SetAnimalSprint(player, animal, false)
            StopAttackChase(session)
            if session.moving then
                animal.components.locomotor:Stop()
                session.moving = false
            end
            animal:FacePoint(target.Transform:GetWorldPosition())
            if combat:CanAttack(target) then
                combat:SetTarget(target)
                session.lastattack = target
                if sg.sg.name == "shark" then
                    animal:PushEvent("dobite")
                else
                    combat:TryAttack(target)
                end
            end
            return
        end
        if sg.sg.name ~= "bird" and sg.sg.name ~= "shark" then
            local locomotor = animal.components.locomotor
            if session.chase_target ~= target or locomotor.dest == nil then
                locomotor:GoToEntity(target, nil, true)
                session.chase_target = target
            end
            SetAnimalSprint(player, animal, session.sprinting)
            session.moving = true
            return
        end
        -- Swimming sharks and birds keep their own movement states.
        direction = animal:GetAngleToPoint(target.Transform:GetWorldPosition())
    end

    -- Ground movement never initiates flight. Only the special toggles flight.
    if sg.sg.name == "bird" then
        if sg.currentstate.name == BIRD_FLY_STATE or sg.currentstate.name == "glide" then
            return
        end
        SyncBirdFloater(animal)
        if sg.currentstate.name == "hop" then
            if animal.components.locomotor ~= nil then
                animal.components.locomotor:RemoveExternalSpeedMultiplier(player, "yuna_sprint")
            end
            if animal.AnimState ~= nil then
                animal.AnimState:SetDeltaTimeMultiplier(session.sprinting and direction ~= nil and 1.5 or 1)
            end
            return
        end
        if sg:HasStateTag("idle") then
            if direction ~= nil and sg.sg.states.hop ~= nil then
                animal.Transform:SetRotation(direction)
                SetAnimalSprint(player, animal, false)
                if animal.AnimState ~= nil then
                    animal.AnimState:SetDeltaTimeMultiplier(session.sprinting and 1.5 or 1)
                end
                sg:GoToState("hop")
            else
                SetAnimalSprint(player, animal, false)
                sg:SetTimeout(2)
            end
        end
    elseif IsLandShark(animal) then
        -- Land shark bank has no walk/run animations; turning in place keeps idle visible.
        SetAnimalSprint(player, animal, false)
        if session.moving or sg:HasStateTag("moving") then
            animal.components.locomotor:Stop()
            session.moving = false
            if sg:HasStateTag("moving") and sg.sg.states.idle ~= nil then
                sg:GoToState("idle")
            end
        end
        if direction ~= nil then
            animal.Transform:SetRotation(direction)
        end
    elseif direction ~= nil then
        SetAnimalSprint(player, animal, session.sprinting and direction ~= nil)
        animal.components.locomotor:RunInDirection(direction)
        session.moving = true
    else
        SetAnimalSprint(player, animal, false)
        if session.moving then
            animal.components.locomotor:Stop()
            session.moving = false
        end
    end
end

local function CanApproachAnimal(player, origin, target)
    return IsAnimal(target) and not IsProtected(player, target)
        and origin:GetDistanceSqToInst(target) <= SELECT_RANGE * SELECT_RANGE
        and (origin == player or player:GetDistanceSqToInst(target) <= TETHER * TETHER)
end

local function FindAnimalNearPoint(player, origin, x, z, radius, tags)
    local best, best_dist_sq
    for _, ent in ipairs(TheSim:FindEntities(x, 0, z, radius, tags)) do
        if CanApproachAnimal(player, origin, ent) then
            local ex, _, ez = ent.Transform:GetWorldPosition()
            local dx, dz = ex - x, ez - z
            local dist_sq = dx * dx + dz * dz
            if best_dist_sq == nil or dist_sq < best_dist_sq then
                best, best_dist_sq = ent, dist_sq
            end
        end
    end
    return best
end

local function ResolveAnimal(player, origin, target, click_x, click_z, nearest)
    if target ~= nil then
        return CanApproachAnimal(player, origin, target) and target or nil
    end
    local ox, _, oz = origin.Transform:GetWorldPosition()
    if nearest then
        return FindAnimalNearPoint(player, origin, ox, oz, SELECT_RANGE)
    end
    if type(click_x) == "number" and type(click_z) == "number"
        and (click_x - ox)^2 + (click_z - oz)^2 <= SELECT_RANGE * SELECT_RANGE then
        -- Only fish with NOCLICK need a world-point fallback.
        return FindAnimalNearPoint(player, origin, click_x, click_z, 1.5, { "oceanfishable_creature" })
    end
end

local function CancelGhostApproach(player)
    local task = player._yuna_ghost_approach
    if task ~= nil then
        task:Cancel()
        player._yuna_ghost_approach = nil
        player.components.locomotor:Stop()
        player._yuna_spirit_target:set(nil)
    end
end

local function ApproachAsGhost(player, target)
    CancelGhostApproach(player)
    if player:GetDistanceSqToInst(target) <= REACH * REACH then
        player.sg:GoToState(STATE, target)
        return
    end
    local expires = GetTime() + APPROACH_TIMEOUT
    player._yuna_spirit_target:set(target)
    player.components.locomotor:GoToEntity(target, nil, true)
    player._yuna_ghost_approach = player:DoPeriodicTask(.1, function(inst)
        if not inst:HasTag("playerghost") or inst:HasTag("reviving")
            or inst._projection ~= nil or inst.sg == nil or inst.sg:HasStateTag("busy")
            or GetTime() >= expires or not CanApproachAnimal(inst, inst, target) then
            CancelGhostApproach(inst)
        elseif inst:GetDistanceSqToInst(target) <= REACH * REACH then
            CancelGhostApproach(inst)
            if HasEnoughMana(inst) then inst.sg:GoToState(STATE, target) end
        elseif inst.components.locomotor.dest == nil then
            inst.components.locomotor:GoToEntity(target, nil, true)
        end
    end)
end

local AttachAnimal
local function AttachFromSpirit(player, target, vessel)
    AttachAnimal(player, target)
    if IsEntity(vessel) and vessel.prefab == "yuna_spirit" then
        if vessel.Dissipate ~= nil then vessel:Dissipate() else vessel:Remove() end
    end
end

-- Native traps poll every .75 s. A sprinting host can cross their whole
-- trigger radius between polls. Check contact at the possession tick rate.
local TRAP_TAGS = { "trap" }
local TRAP_EXCLUDED = { "INLIMBO", "trapsprung" }

local function IsBeingTrapped(session)
    local device = session.trap
    return device ~= nil and device:IsValid() and device.components.trap ~= nil
        and device.components.trap.target == session.animal
end

local function CheckTraps(session)
    local animal = session.animal
    if IsBeingTrapped(session) then return true end
    if not animal:HasAnyTag("bird", "canbetrapped") or animal:HasTag("untrappable")
        or animal.sg:HasStateTag("flight") or animal.sg.currentstate.name == BIRD_FLY_STATE then
        return false
    end
    local item, loot = animal.components.inventoryitem, animal.components.lootdropper
    if not ((item ~= nil and item.trappable) or (loot ~= nil and loot.trappable)) then
        return false
    end
    local x, y, z = animal.Transform:GetWorldPosition()
    if y > .1 then return false end
    for _, device in ipairs(TheSim:FindEntities(x, y, z, 1.5, TRAP_TAGS, TRAP_EXCLUDED)) do
        local trap = device.components.trap
        if trap ~= nil and trap.isset and not trap.issprung and trap.task ~= nil
            and trap.target == nil and animal:HasTag(trap.targettag)
            and animal:GetDistanceSqToInst(device) <= trap.range * trap.range then
            -- DST handles snapping shut, bait, live catches, drops and durability.
            trap:DoTriggerOn(animal)
            return true
        end
    end
    return false
end

local function UpdateProjection(player)
    local session = player._projection
    local vessel = session.vessel
    if not IsEntity(vessel) then
        -- A mod can invalidate the host without delivering the usual onremove event.
        if session.animal ~= nil then
            LeaveHost(player, session.animal, true)
        else
            Spirit.Return(player, false)
        end
        return
    end
    if session.animal ~= nil then
        RememberHostPosition(session, vessel)
    end
    if not session.ghost_mode and player:GetDistanceSqToInst(vessel) > TETHER * TETHER then
        Spirit.Return(player, true)
        return
    end
    -- Avoid a stuck movement command on lag, chat focus, or lost input.
    if GetTime() > session.deadline then
        session.direction = nil
        session.attacking = false
        session.sprinting = false
        if session.animal ~= nil then
            ClearAttackOrder(player, session)
        elseif session.approach_target ~= nil then
            session.approach_target = nil
            player._yuna_spirit_target:set(nil)
        end
    end
    if session.animal ~= nil then
        if IsAnimal(vessel, player) and not IsProtected(player, vessel) then
            if session.ghost_mode then
                player.Transform:SetPosition(session.host_x, 0, session.host_z)
            end
            if CheckTraps(session) then return end
            local now = GetTime()
            if now >= (session.next_aggro or 0) then
                session.next_aggro = now + 0.5
                local ax, _, az = vessel.Transform:GetWorldPosition()
                for _, other in ipairs(TheSim:FindEntities(ax, 0, az, 12, { "_combat" })) do
                    if other ~= vessel and other ~= player and not other.isplayer
                        and not other:HasAnyTag("player", "playerghost", "companion", "shadowcreature")
                        and other.components.combat ~= nil
                        and (other.components.health == nil or not other.components.health:IsDead())
                        and not (other.components.sleeper ~= nil and other.components.sleeper:IsAsleep()) then
                        local follower = other.components.follower
                        local leader = follower ~= nil and follower:GetLeader() or nil
                        if leader ~= nil and leader.components.inventoryitem ~= nil then
                            leader = leader.components.inventoryitem:GetGrandOwner() or leader
                        end
                        if leader ~= player
                            and (other:HasAnyTag("hostile", "monster", "aggressive") or other.components.combat.target == player)
                            and (other.components.combat.target == nil or other.components.combat.target == player)
                            and other.components.combat:CanTarget(vessel) then
                            other.components.combat:SetTarget(vessel)
                        end
                    end
                end
            end
            SyncAnimalHealth(player, vessel)
            DriveAnimal(player, session)
            if player._projection == session and session.animal == vessel then
                SyncActions(player, session, now)
            end
        else
            LeaveHost(player, vessel)
        end
    else
        local direction = session.direction
        local target = session.approach_target
        if target ~= nil then
            if GetTime() >= session.approach_until or not CanApproachAnimal(player, vessel, target) then
                session.approach_target = nil
                player._yuna_spirit_target:set(nil)
            elseif vessel:GetDistanceSqToInst(target) <= REACH * REACH then
                if HasEnoughMana(player) then
                    AttachFromSpirit(player, target, vessel)
                    return
                end
                session.approach_target = nil
                player._yuna_spirit_target:set(nil)
            else
                direction = vessel:GetAngleToPoint(target.Transform:GetWorldPosition())
            end
        end
        if direction ~= nil then
            vessel.Transform:SetRotation(direction)
            vessel.Physics:SetMotorVel(7, 0, 0)
            session.moving = true
        elseif session.moving then
            vessel.Physics:Stop()
            session.moving = false
        end
    end
end

local function StartProjection(player)
    player:SetYunaQuadruped(false)
    player.components.locomotor:Stop()
    player:ClearBufferedAction()
    player.AnimState:PlayAnimation("death2")
    player.AnimState:PushAnimation("death2_idle", true)
    if player.SoundEmitter ~= nil then
        player.SoundEmitter:PlaySound("dontstarve/common/ghost_spawn")
    end
    local session = { deadline = 0 }
    player._projection = session
    local controller = player.components.playercontroller
    if controller ~= nil and controller:IsEnabled() then
        controller:RemotePausePrediction()
        controller:Enable(false)
        session.disabledcontroller = true
    end
    session.animaldied = function(animal)
        if session.animal ~= animal then
            return
        end
        if not session.ghost_mode and player.components.health ~= nil and not player.components.health:IsDead() then
            local backlash = TrackAnimalLoss(session, animal) * 0.5
            Spirit.Return(player, false)
            if backlash > 0 then
                player.components.health:DoDelta(-backlash, false, "yuna_possession_backlash")
            end
            if player:IsValid() and player.components.health ~= nil and not player.components.health:IsDead() then
                if player.sg ~= nil and not player.sg:HasStateTag("dead") then
                    player.sg:GoToState("hit")
                end
                if player.components.talker ~= nil then
                    player.components.talker:Say(L.shock)
                end
            end
        else
            Spirit.Return(player, true)
        end
    end
    session.onattacked = function(inst)
        Spirit.Return(inst, false)
    end
    session.task = player:DoPeriodicTask(2 * FRAMES, UpdateProjection)
    player:ListenForEvent("attacked", session.onattacked)
    player:ListenForEvent("death", EndProjection)
    player:ListenForEvent("onremove", EndProjection)
    local x, _, z = player.Transform:GetWorldPosition()
    FloatFree(player, x, z)
end

Spirit.state = State {
    name = STATE,
    tags = { "busy", "pausepredict", "nomorph", "silentmorph" },
    onenter = StartProjection,
    onexit = EndProjection,
}

Spirit.return_state = State {
    name = RETURN_STATE,
    tags = { "busy", "pausepredict", "nomorph", "silentmorph" },
    onenter = function(inst, restore_controller)
        inst.components.locomotor:Stop()
        inst:ClearBufferedAction()
        inst.sg.statemem.restore_controller = restore_controller ~= false
        local controller = inst.components.playercontroller
        if controller ~= nil and controller:IsEnabled() then
            controller:RemotePausePrediction()
            controller:Enable(false)
        end
        inst.AnimState:PlayAnimation("death2_idle", true)
        local fx = SpawnPrefab("lavaarena_player_revive_from_corpse_fx")
        if fx ~= nil then
            fx.entity:SetParent(inst.entity)
        end
        if inst.components.bloomer ~= nil then
            inst.components.bloomer:PushBloom("yuna_return", "shaders/anim.ksh", -2)
        end
        inst.sg.statemem.fadeintime = 12 * FRAMES
        inst.sg.statemem.fadetime = 0
        inst.sg:SetTimeout(2.5)
    end,
    timeline = {
        TimeEvent(12 * FRAMES, function(inst)
            inst.AnimState:PlayAnimation("corpse_revive")
            inst.sg.statemem.fadeouttime = 20 * FRAMES
            inst.sg.statemem.fadetotal = inst.sg.statemem.fade or 0.7
            inst.sg.statemem.fadeintime = nil
        end),
        TimeEvent(32 * FRAMES, function(inst)
            if inst.components.bloomer ~= nil then
                inst.components.bloomer:PopBloom("yuna_return")
            end
        end),
    },
    onupdate = function(inst, dt)
        if inst.components.colouradder == nil then
            return
        end
        if inst.sg.statemem.fadeouttime ~= nil then
            inst.sg.statemem.fade = math.max(0, (inst.sg.statemem.fade or 0) - inst.sg.statemem.fadetotal * dt / inst.sg.statemem.fadeouttime)
            if inst.sg.statemem.fade > 0 then
                inst.components.colouradder:PushColour("yuna_return", inst.sg.statemem.fade, inst.sg.statemem.fade, inst.sg.statemem.fade, 0)
            else
                inst.components.colouradder:PopColour("yuna_return")
                inst.sg.statemem.fadeouttime = nil
            end
        elseif inst.sg.statemem.fadeintime ~= nil then
            local k = math.max(0, 1 - inst.sg.statemem.fadetime / inst.sg.statemem.fadeintime)
            inst.sg.statemem.fade = .7 * (1 - k * k)
            inst.components.colouradder:PushColour("yuna_return", inst.sg.statemem.fade, inst.sg.statemem.fade, inst.sg.statemem.fade, 0)
            inst.sg.statemem.fadetime = inst.sg.statemem.fadetime + dt
        end
    end,
    events = {
        EventHandler("animover", function(inst)
            if inst.AnimState:AnimDone() and inst.AnimState:IsCurrentAnimation("corpse_revive") then
                inst.sg:GoToState("idle")
            end
        end),
        EventHandler("attacked", function(inst)
            if inst.components.health == nil or not inst.components.health:IsDead() then
                inst.sg:GoToState("hit")
            end
        end),
    },
    ontimeout = function(inst)
        inst.sg:GoToState("idle")
    end,
    onexit = function(inst)
        if inst.components.bloomer ~= nil then
            inst.components.bloomer:PopBloom("yuna_return")
        end
        if inst.components.colouradder ~= nil then
            inst.components.colouradder:PopColour("yuna_return")
        end
        if inst.sg.statemem.restore_controller and not inst:HasTag("reviving")
            and inst.components.playercontroller ~= nil and inst.components.playercontroller.classified ~= nil then
            inst.components.playercontroller:Enable(true)
        end
    end,
}

-- Extra tracks use the bird's own bank, leaving takeoff, landing and hits native.
local function UpdateBirdPose(inst, moving)
    local anim = inst.AnimState
    if anim:IsCurrentAnimation("takeoff_diagonal_pre") then return end
    local clip
    if inst.sg.statemem.level_flight then
        clip = moving and "yuna_flight_cruise" or "yuna_flight_hover"
    else
        clip = moving and "takeoff_diagonal_loop" or "flap_loop"
    end
    if not anim:IsCurrentAnimation(clip) then
        anim:PlayAnimation(clip, true)
    end
end

Spirit.bird_fly_state = State {
    name = BIRD_FLY_STATE,
    tags = { "moving", "canrotate", "yuna_flying" },
    onenter = function(inst)
        if not inst:HasTag("untrappable") then
            inst._yuna_airborne = true
            inst:AddTag("untrappable")
        end
        if inst.Physics ~= nil then
            if inst.Physics.GetCollisionMask ~= nil then
                inst.sg.statemem.yuna_collision_mask = inst.Physics:GetCollisionMask()
            end
            inst.Physics:SetCollisionMask(COLLISION.GROUND)
        end
        if inst.DynamicShadow ~= nil then
            inst.DynamicShadow:SetSize(0.65, 0.5)
            inst.DynamicShadow:Enable(true)
        end
        if inst.components.floater ~= nil then
            inst:PushEvent("on_no_longer_landed")
        end
        local bank = inst.AnimState:GetBankHash()
        inst.sg.statemem.level_flight = bank == hash("crow") or bank == hash("puffin")
        inst.AnimState:PlayAnimation("takeoff_diagonal_pre")
        inst.AnimState:PushAnimation("takeoff_diagonal_loop", true)
        if inst.SoundEmitter ~= nil and inst.sounds ~= nil and inst.sounds.takeoff ~= nil then
            inst.SoundEmitter:PlaySound(inst.sounds.takeoff)
        end
        inst.sg.statemem.flapsound = GetTime() + .45
    end,
    onupdate = function(inst, dt)
        local pilot = inst._yuna_pilot
        local session = pilot ~= nil and pilot._projection or nil
        if session == nil or session.animal ~= inst then
            inst.sg:GoToState("glide")
            return
        end
        UpdateBirdPose(inst, session.direction ~= nil)
        local target_y = 2.6 + math.sin(GetTime() * 5) * 0.2
        local _, y, _ = inst.Transform:GetWorldPosition()
        local vy = (target_y - y) * 6
        if session.direction ~= nil then
            local speed = session.sprinting and 13.0 or 8.5
            inst.Transform:SetRotation(session.direction)
            inst.Physics:SetMotorVel(speed, vy, 0)
            inst.AnimState:SetDeltaTimeMultiplier(session.sprinting and 1.45 or 1)
            if GetTime() >= (inst.sg.statemem.flapsound or 0) then
                if inst.SoundEmitter ~= nil then
                    inst.SoundEmitter:PlaySound("dontstarve/birds/wingflap_cage")
                end
                inst.sg.statemem.flapsound = GetTime() + (session.sprinting and 0.38 or 0.55)
            end
        else
            inst.Physics:SetMotorVel(0, vy, 0)
            inst.AnimState:SetDeltaTimeMultiplier(1)
        end
    end,
    onexit = function(inst, nextstate)
        EndFlightProtection(inst, nextstate)
        if inst.Physics ~= nil and inst.sg.statemem.yuna_collision_mask ~= nil then
            inst.Physics:SetCollisionMask(inst.sg.statemem.yuna_collision_mask)
        end
        inst.AnimState:SetDeltaTimeMultiplier(1)
        if inst.DynamicShadow ~= nil then
            inst.DynamicShadow:SetSize(1, .75)
        end
    end,
}

AttachAnimal = function(player, target)
    local session = player._projection
    session.animal = target
    RememberHostPosition(session, target)
    local health = target.components.health
    session.last_hp = health ~= nil and health.currenthealth or nil
    session.hp_cap = health ~= nil and health.maxhealth or 0
    session.hp_lost = 0
    target._yuna_pilot = player
    released_hosts[target] = nil
    target:StopBrain(BRAIN_REASON)
    -- This hunt can replace the fleeing pig with crumbs independently of its brain.
    if target.prefab == "gingerbreadpig" then
        local proximity = target.components.playerprox
        if proximity ~= nil and proximity.task ~= nil then
            -- OnEntityWake schedules the proximity callback again.
            session.proximity_mode = proximity.targetmode
            proximity.targetmode = function() end
            proximity:Stop()
        end
        if target.sg.currentstate.name == "scared" then
            target.sg:GoToState("idle")
        end
    end
    target:ClearBufferedAction()
    target.components.locomotor:Stop()
    -- Combat can acquire targets on a timer independently of the brain.
    local combat = target.components.combat
    if combat ~= nil and combat.targetfn ~= nil then
        session.retarget = { period = combat.retargetperiod, fn = combat.targetfn }
        combat:SetRetargetFunction(nil, nil)
    end
    if combat ~= nil and target.prefab == "mossling" and combat.keeptargetfn ~= nil then
        session.keeptarget = combat.keeptargetfn
        combat:SetKeepTargetFunction(function(inst, tgt)
            return inst.components.combat ~= nil and inst.components.combat:CanTarget(tgt)
        end)
    end
    -- Keep nocturnal animals awake in daylight, while respecting forced sleep.
    local sleeper = target.components.sleeper
    if sleeper ~= nil then
        session.sleeptest = sleeper.sleeptestfn
        sleeper:SetSleepTest(nil)
        if sleeper:IsAsleep() and not sleeper:IsInDeepSleep() then
            sleeper:WakeUp()
        end
    end
    target:AddTag("yuna_possessed")
    if target._yuna_show_name then target:PushEvent("yuna_pilot_changed") end
    local marker = SpawnPrefab("yuna_possession_marker")
    if marker ~= nil then
        marker:AttachToHost(target)
        session.possession_marker = marker
    end
    if not target:HasTag("character") then
        target:AddTag("character")
        session.added_character_tag = true
    else
        session.added_character_tag = false
    end
    session.lostanimal = function(animal) LeaveHost(player, animal) end
    session.animalremoved = function(animal) LeaveHost(player, animal, true) end
    for _, event in ipairs(HOST_EVENTS) do
        player:ListenForEvent(event, session.lostanimal, target)
    end
    player:ListenForEvent("onremove", session.animalremoved, target)
    player:ListenForEvent("death", session.animaldied, target)
    session.ontrap = function(animal, data)
        if session.animal == animal and data ~= nil and data.trap ~= nil then
            session.trap = data.trap
        end
    end
    session.oncapture = function(animal, data)
        -- The trap has committed its loot. Release before the host is removed.
        if data ~= nil and data.trapper ~= nil then session.lostanimal(animal) end
    end
    player:ListenForEvent("trapped", session.ontrap, target)
    player:ListenForEvent("ontrapped", session.oncapture, target)
    session.animalhealthdelta = function(animal)
        if session.animal == animal then
            TrackAnimalLoss(session, animal)
            SyncAnimalHealth(player, animal)
        end
    end
    player:ListenForEvent("healthdelta", session.animalhealthdelta, target)
    SyncAnimalHealth(player, target, true)
    SetVessel(player, target)
    if target.prefab == "catcoon" and target.sg.currentstate ~= nil then
        local state = target.sg.currentstate.name
        if state == "hiss" or IsCatcoonItemPlay(state) then
            if state == "hiss" then target.hiss = false end
            target.sg:GoToState("idle")
        elseif state == "hairball" then
            -- Possession can begin while a natural hairball is in progress.
            target.hairballfollowup = false
            target.sg.statemem.yuna_keep_hairball_gift = true
        end
    end
end

-- A clicked animal is tracked by entity so a moving target never swaps to a neighbour.
Spirit.ghost_state = State {
    name = STATE,
    tags = { "busy", "pausepredict", "nomorph", "silentmorph" },
    onenter = function(player, target)
        if not (IsAnimal(target) and not IsProtected(player, target)) then
            player.sg:GoToState("idle")
            return
        end
        player.components.locomotor:Stop()
        player:ClearBufferedAction()
        local session = { deadline = 0, ghost_mode = true }
        player._projection = session
        local controller = player.components.playercontroller
        if controller ~= nil and controller:IsEnabled() then
            controller:RemotePausePrediction()
            controller:Enable(false)
            session.disabledcontroller = true
        end
        player:AddTag("NOCLICK")
        session.added_notarget = not player:HasTag("notarget")
        player:AddTag("notarget")
        if player.Physics ~= nil then
            player.Physics:Stop()
            player.Physics:SetActive(false)
        end
        if player.Light ~= nil then
            player.Light:Enable(false)
        end
        player.AnimState:PlayAnimation("dissipate")
        session.hidetask = player:DoTaskInTime(10 * FRAMES, function(inst)
            if inst._projection == session then
                inst:Hide()
            end
        end)
        session.animaldied = function(animal)
            if session.animal == animal then
                Spirit.Return(player, true)
            end
        end
        session.task = player:DoPeriodicTask(2 * FRAMES, UpdateProjection)
        player:ListenForEvent("respawnfromghost", EndProjection)
        player:ListenForEvent("ms_respawnedfromghost", EndProjection)
        player:ListenForEvent("onremove", EndProjection)
        AttachAnimal(player, target)
    end,
    onexit = EndProjection,
}

function Spirit.Toggle(player)
    if player == nil or player.prefab ~= "yuna" then
        return
    end
    if player._projection ~= nil then
        Spirit.Return(player, true)
        return
    end
    if player:HasTag("playerghost") then
        if player.sg == nil or player.sg:HasStateTag("busy") then
            return
        end
        if player._yuna_ghost_approach ~= nil then
            CancelGhostApproach(player)
        else
            Spirit.Possess(player, 0, nil, nil, nil, true)
        end
        return
    end
    if player.sg == nil or player.components.health:IsDead()
        or player.components.rider:IsRiding() or player.components.inventory:IsHeavyLifting()
        or player.sg:HasStateTag("busy") or player.sg:HasStateTag("attack")
        or player.sg:HasStateTag("sleeping") or player.sg:HasStateTag("jumping")
        or player.sg:HasStateTag("frozen") then
        return
    end
    if not HasEnoughMana(player) then
        return
    end
    player.sg:GoToState(STATE)
end

function Spirit.Possess(player, seq, target, click_x, click_z, nearest)
    if player == nil or player.prefab ~= "yuna" then return end
    local session = player._projection
    if session == nil then
        if seq ~= 0 or not player:HasTag("playerghost") or player.sg == nil
            or player.sg:HasStateTag("busy") or player._yuna_return ~= nil or player:HasTag("reviving") then
            return
        end
        if IsEntity(target) and (target.prefab == "skeleton_player" or target.prefab == "shallow_grave_player") then
            CancelGhostApproach(player)
            Bell.TryReturn(player, target)
            return
        end
        local now = GetTime()
        if player._yuna_possess_at and now - player._yuna_possess_at < 0.15 then return end
        player._yuna_possess_at = now
        target = ResolveAnimal(player, player, target, click_x, click_z, nearest == true)
        if target ~= nil and HasEnoughMana(player) then
            ApproachAsGhost(player, target)
        else
            CancelGhostApproach(player)
        end
        return
    end

    local vessel = session.vessel
    if seq ~= session.seq or not IsEntity(vessel) then return end
    if session.animal ~= nil then
        LeaveHost(player, session.animal)
        return
    end

    local now = GetTime()
    if player._yuna_possess_at and now - player._yuna_possess_at < 0.15 then return end
    player._yuna_possess_at = now
    target = ResolveAnimal(player, vessel, target, click_x, click_z, nearest == true)
    if target == nil or not HasEnoughMana(player) then
        if session.approach_target ~= nil then
            session.approach_target = nil
            player._yuna_spirit_target:set(nil)
        end
        return
    end
    if vessel:GetDistanceSqToInst(target) <= REACH * REACH then
        AttachFromSpirit(player, target, vessel)
    else
        local now = GetTime()
        session.direction = nil
        session.deadline = now + .6
        session.approach_target = target
        session.approach_until = now + APPROACH_TIMEOUT
        player._yuna_spirit_target:set(target)
    end
end

function Spirit.Special(player, seq)
    local session = player ~= nil and player._projection or nil
    if session == nil or seq ~= session.seq or session.animal == nil
        or not IsEntity(session.animal) or IsBeingTrapped(session) then
        return
    end
    local animal = session.animal
    local sg = animal.sg
    if sg == nil or sg.sg == nil or sg:HasStateTag("sleeping") or sg:HasStateTag("dead") then
        return
    end
    local sgname = sg.sg.name
    local curname = sg.currentstate ~= nil and sg.currentstate.name or nil
    session.next_action_check = nil

    -- Allow exiting shield/lure states even when those states carry the "busy" tag.
    if sgname == "slurtle" then
        if curname == "shield" then
            sg:GoToState("shield_end")
            return
        end
    elseif animal.prefab == "spider_hider" then
        if curname == "shield" then
            animal:PushEvent("exitshield")
            return
        end
    elseif sgname == "rocky" or animal.prefab == "rocky" then
        if sg:HasStateTag("shield") or curname == "shield_start" then
            animal:PushEvent("exitshield")
            return
        end
    elseif sgname == "worm" then
        if curname == "lure" then
            sg:GoToState("lure_exit")
            return
        end
    end

    if sg:HasStateTag("busy") or sg:HasStateTag("attack") then
        return
    end

    if sgname == "bird" then
        if curname == BIRD_FLY_STATE then
            local bx, _, bz = animal.Transform:GetWorldPosition()
            local map = TheWorld.Map
            local can_land = map == nil or map:IsPassableAtPoint(bx, 0, bz)
                or (animal.components.floater ~= nil and map.IsOceanAtPoint ~= nil and map:IsOceanAtPoint(bx, 0, bz))
            if can_land then
                sg:GoToState("glide")
            end
        elseif curname ~= "glide" then
            SetAnimalSprint(player, animal, false)
            sg:GoToState(BIRD_FLY_STATE)
        end
        return
    elseif sgname == "mole" then
        SetAnimalSprint(player, animal, false)
        animal.components.locomotor:Stop()
        session.moving = false
        session.direction = nil
        if animal.isunder then
            sg:GoToState("enter")
        else
            sg:GoToState("exit")
        end
        return
    elseif sgname == "slurtle" then
        if sg.sg.states.shield ~= nil then
            SetAnimalSprint(player, animal, false)
            sg:GoToState("shield")
        end
        return
    elseif animal.prefab == "spider_hider" or sgname == "rocky" or animal.prefab == "rocky" then
        SetAnimalSprint(player, animal, false)
        animal:PushEvent("entershield")
        return
    elseif sgname == "worm" then
        if sg.sg.states.lure_enter ~= nil then
            SetAnimalSprint(player, animal, false)
            sg:GoToState("lure_enter")
        end
        return
    end

    local spec = GetSpecialSpec(animal)
    if spec == nil then
        return
    end
    local now = GetTime()
    local target = GetSpecialTarget(player, animal, session, spec.range)
    local hairball = spec.fallback == "hairball" and target == nil
    local icon = spec.fallback ~= nil and target == nil and spec.fallback or spec.icon
    if spec == CREATURE_SPECIALS.buzzard and not animal.canflamethrower then icon = "taunt" end
    local natural_remaining = spec.cooldown_remaining ~= nil and spec.cooldown_remaining(animal, now, icon) or nil
    local remaining = hairball and (player._yuna_hairball_ready_at or 0) - now
        or natural_remaining or (session.special_cd or 0) - now
    if remaining > 0 or (hairball and sg.sg.states.hairball_hack == nil) then
        return
    end
    if spec.need_target and target == nil then
        if player.components.talker ~= nil then
            player.components.talker:Say(L.no_target)
        end
        return
    end
    SetAnimalSprint(player, animal, false)
    if session.moving and animal.components.locomotor ~= nil then
        animal.components.locomotor:Stop()
        session.moving = false
    end
    if hairball then
        local interval = (TUNING.MIN_HAIRBALL_NEUTRAL_INTERVAL + TUNING.MAX_HAIRBALL_NEUTRAL_INTERVAL) / 2
        player._yuna_hairball_ready_at = now + interval
        sg:GoToState("hairball_hack")
    elseif spec.run(animal, target, sg, session) and natural_remaining == nil then
        session.special_cd = now + (spec.cd or 2.5)
    end
end

function Spirit.Drive(player, seq, angle, attacking, target, sprinting, cancel)
    if player == nil or player.prefab ~= "yuna"
        or type(angle) ~= "number" or not (angle == -1 or angle >= 0 and angle < 360)
        or (attacking ~= nil and type(attacking) ~= "boolean")
        or (sprinting ~= nil and type(sprinting) ~= "boolean")
        or (cancel ~= nil and type(cancel) ~= "boolean") then
        return
    end
    local session = player._projection
    if session == nil then
        if seq == 0 and (angle >= 0 or cancel == true) then CancelGhostApproach(player) end
        return
    end

    local vessel = session.vessel
    if seq ~= session.seq or not IsEntity(vessel) then return end
    session.deadline = GetTime() + .6
    session.direction = cancel ~= true and angle >= 0 and angle or nil
    local manual = session.direction ~= nil or cancel == true
    if session.animal ~= nil then
        if not manual and target ~= nil and CanAttack(player, vessel, target, SELECT_RANGE)
            and (session.ghost_mode or player:GetDistanceSqToInst(target) <= TETHER * TETHER) then
            session.clicked_attack = target
            session.target = target
            player._yuna_spirit_target:set(target)
        elseif manual or target ~= nil or (not attacking and session.attacking and session.clicked_attack == nil) then
            ClearAttackOrder(player, session)
        end
        session.attacking = cancel ~= true and attacking == true
        session.sprinting = cancel ~= true and sprinting == true
    elseif manual and session.approach_target ~= nil then
        session.approach_target = nil
        player._yuna_spirit_target:set(nil)
    end
end

function Spirit.BlinkAnimal(player, angle)
    local session = player ~= nil and player._projection or nil
    local animal = session ~= nil and session.animal or nil
    if not IsEntity(animal) or animal.Physics == nil or IsBeingTrapped(session) then
        return false
    end
    if animal.components.health ~= nil and animal.components.health:IsDead() then
        return false
    end
    if animal.sg ~= nil and (animal.sg:HasStateTag("dead") or animal.sg:HasStateTag("sleeping") or animal.sg:HasStateTag("frozen")) then
        return false
    end

    local px, _, pz = player.Transform:GetWorldPosition()
    local map = TheWorld.Map
    local is_flying = animal.sg ~= nil and animal.sg.currentstate ~= nil and animal.sg.currentstate.name == BIRD_FLY_STATE
    local can_float_bird = not is_flying and animal.components.floater ~= nil
        and animal.sg ~= nil and animal.sg.sg ~= nil and animal.sg.sg.name == "bird"
    local is_land_shark = IsLandShark(animal)
    local amphibious = animal.components.amphibiouscreature
    local is_aquatic = amphibious ~= nil and (amphibious.in_water == true)
        or (amphibious == nil and (animal:HasTag("aquatic") or animal:HasTag("oceanfish")
            or animal.components.oceanfishable ~= nil
            or animal.prefab == "squid" or animal.prefab == "shark" or animal.prefab == "gnarwail"))

    local landing = Blink.FindLanding(animal, angle, function(x, z, sx, sy, sz)
        if not session.ghost_mode and (x - px)^2 + (z - pz)^2 > TETHER * TETHER then
            return false
        end
        if IsTeleportingPermittedFromPointToPoint ~= nil
            and not IsTeleportingPermittedFromPointToPoint(sx, sy, sz, x, 0, z) then
            return false
        end
        if is_flying then
            return map:IsValidTileAtPoint(x, 0, z)
        elseif can_float_bird or is_land_shark then
            local on_ocean = map.IsOceanAtPoint ~= nil and map:IsOceanAtPoint(x, 0, z)
            local on_land = map:IsPassableAtPoint(x, 0, z)
                and (map.IsGroundTargetBlocked == nil or Vector3 == nil or not map:IsGroundTargetBlocked(Vector3(x, 0, z)))
            return on_ocean or on_land
        elseif is_aquatic then
            return map:IsOceanAtPoint(x, 0, z)
        end
        return map:IsPassableAtPoint(x, 0, z)
            and (map.IsGroundTargetBlocked == nil or Vector3 == nil or not map:IsGroundTargetBlocked(Vector3(x, 0, z)))
    end)
    if landing == nil then return false end

    Blink.Move(animal, landing, player.SoundEmitter)
    if not is_flying then
        SyncBirdFloater(animal)
    end
    if is_land_shark and map.IsOceanAtPoint ~= nil and map:IsOceanAtPoint(landing.tx, 0, landing.tz)
        and amphibious.OnEnterOcean ~= nil then
        amphibious:OnEnterOcean()
    end
    -- Rebuild chases from the new position while preserving the host's gait.
    if session.chase_target ~= nil then
        if animal.components.locomotor ~= nil then
            animal.components.locomotor:ResetPath()
        end
        session.chase_target = nil
    end
    Blink.GrantImmunity(animal, session)
    return true
end

return Spirit
