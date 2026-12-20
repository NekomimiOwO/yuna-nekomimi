-- All decisions about movement, ownership and combat are made by the server.
local Spirit = {}
local STATE = "yuna_projection"
local RETURN_STATE = "yuna_projection_return"
local BIRD_FLY_STATE = "yuna_bird_fly"
local TETHER = 36
local REACH = 5
local ATTACK_RANGE = 10
local MIN_PROJECT_MANA = 5
local BRAIN_REASON = "yuna_possession"
local ANIMAL_TAGS = {
    "animal", "smallcreature", "largecreature", "insect", "bird", "fish", "oceanfish",
    "hound", "spider", "bat", "worm", "squid", "otter", "slurper", "lavae", "monkey",
    "berrythief", "perd", "walrus", "pig", "manrabbit", "merm", "critter", "birchnutdrake",
}
local EXCLUDED = {
    "epic", "smallepic", "boss", "raidboss", "miniboss", "rabbitking", "lordfruitfly",
    "player", "playerghost", "ghost", "structure", "wall", "mech", "INLIMBO",
    "chess", "shadowthrall", "crabking_claw", "bigbernie", "eyeofterror",
    "FX", "deadcreature", "corpse", "invisible", "shadowminion", "shadowchesspiece",
}
local HOST_EVENTS = { "onremove", "enterlimbo", "riderchanged" }

local function IsEntity(target)
    return type(target) == "table" and target.entity ~= nil and target:IsValid()
        and target.Transform ~= nil and target.components ~= nil
end

local function IsProtected(player, target)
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

local function IsAnimal(target, pilot)
    if not IsEntity(target) or target.isplayer or target.prefab == "bernie_active" or target:HasAnyTag(EXCLUDED) or not target:HasAnyTag(ANIMAL_TAGS)
        or target.components.bosstargeter ~= nil or target.components.locomotor == nil
        or target.sg == nil or target.Physics == nil or target:IsInLimbo()
        or target.entity:GetParent() ~= nil or not target.entity:IsVisible() then
        return false
    end
    local fish = target.components.oceanfishable
    local health = target.components.health
    return (health ~= nil and not health:IsDead() or health == nil and fish ~= nil)
        and (fish == nil or fish:GetRod() == nil)
        and not target.sg:HasStateTag("dead")
        and (pilot ~= nil and target._yuna_pilot == pilot or not target.sg:HasStateTag("flight"))
end

local function SetVessel(player, vessel)
    local session = player._projection
    local seq = ((player._yuna_vessel_seq_counter or 0) % 65535) + 1
    player._yuna_vessel_seq_counter = seq
    session.vessel = vessel
    session.seq = seq
    session.direction = nil
    session.target = nil
    session.moving = false
    session.lastattack = nil
    session.attacking = false
    session.sprinting = false
    session.bird_grounded = false
    session.special_cd = 0
    player._yuna_vessel_seq:set(seq)
    player._yuna_vessel:set(vessel)
    -- Local hosts don't receive their own dirty event.
    if player == ThePlayer then
        player:PushEvent("yuna_vesseldirty")
    end
end

local function SetAnimalSprint(player, animal, active)
    if active then
        if animal.components.locomotor ~= nil then
            animal.components.locomotor:SetExternalSpeedMultiplier(player, "yuna_sprint", 1.55)
        end
        if animal.AnimState ~= nil then
            animal.AnimState:SetDeltaTimeMultiplier(1.45)
        end
    else
        if animal.components.locomotor ~= nil then
            animal.components.locomotor:RemoveExternalSpeedMultiplier(player, "yuna_sprint")
        end
        if animal.AnimState ~= nil then
            animal.AnimState:SetDeltaTimeMultiplier(1)
        end
    end
end

local function HasEnoughMana(player)
    if player.GetYunaMana ~= nil and player:GetYunaMana() < MIN_PROJECT_MANA then
        if player.components.talker ~= nil then
            player.components.talker:Say("Sem mana suficiente para sair do corpo!")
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

local function IsOwnSkeleton(player, target)
    if not IsEntity(target) then
        return false
    end
    if not (target:HasTag("playerskeleton") or target.prefab == "skeleton_player" or target.prefab == "shallow_grave_player") then
        return false
    end
    if player._yuna_skeleton ~= nil and player._yuna_skeleton:value() == target then
        return true
    end
    if player.userid ~= nil and player.userid ~= "" and target.userid ~= nil and target.userid ~= "" then
        return target.userid == player.userid
    end
    return (target.userid == nil or target.userid == "") and target.char == "yuna"
end

local function FindOwnSkeletonNearPoint(player, x, z, radius)
    local best, best_dist_sq
    for _, ent in ipairs(TheSim:FindEntities(x, 0, z, radius or 2.5)) do
        if IsOwnSkeleton(player, ent) and player:GetDistanceSqToInst(ent) <= REACH * REACH then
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

local function TryReviveFromSkeleton(player, skel)
    if not player:HasTag("playerghost") or not IsOwnSkeleton(player, skel)
        or player:GetDistanceSqToInst(skel) > REACH * REACH then
        return false
    end
    local mana = player.GetYunaMana ~= nil and player:GetYunaMana() or 0
    local cost = TUNING.YUNA_REVIVE_MANA_COST or 10
    if mana < cost then
        if player.components.talker ~= nil then
            player.components.talker:Say("Preciso de " .. cost .. " de mana para possuir meu esqueleto! (" .. math.floor(mana) .. "/" .. cost .. ")")
        end
        return true
    end
    player._yuna_skeleton_revive_1hp = true
    if player.DoYunaManaDelta ~= nil then
        player:DoYunaManaDelta(-cost)
    end
    local sx, _, sz = skel.Transform:GetWorldPosition()
    if player.Physics ~= nil then
        player.Physics:Teleport(sx, 0, sz)
    else
        player.Transform:SetPosition(sx, 0, sz)
    end
    local fx = SpawnPrefab("lavaarena_player_revive_from_corpse_fx")
    if fx ~= nil then
        fx.Transform:SetPosition(sx, 0, sz)
    end
    player:PushEvent("respawnfromghost", { source = skel })
    skel:AddTag("NOCLICK")
    skel:Hide()
    player:DoTaskInTime(0.1, function()
        if skel:IsValid() then
            skel:Remove()
        end
    end)
    if player._yuna_skeleton ~= nil then
        player._yuna_skeleton:set(nil)
    end
    return true
end

local function ReleaseAnimal(player)
    local session = player._projection
    local animal = session.animal
    if animal == nil then
        return
    end
    session.animal = nil
    session.sprinting = false
    if session.blink_iframe_task ~= nil then
        session.blink_iframe_task:Cancel()
        session.blink_iframe_task = nil
        if animal:IsValid() and animal.components.health ~= nil then
            animal.components.health:SetInvincible(session.blink_was_invincible == true)
        end
        session.blink_was_invincible = nil
    end
    if session.animalhealthdelta ~= nil then
        player:RemoveEventCallback("healthdelta", session.animalhealthdelta, animal)
        session.animalhealthdelta = nil
    end
    SyncAnimalHealth(player, nil, true)
    local added_character_tag = session.added_character_tag
    session.added_character_tag = nil
    for _, event in ipairs(HOST_EVENTS) do
        player:RemoveEventCallback(event, session.lostanimal, animal)
    end
    if session.animaldied ~= nil then
        player:RemoveEventCallback("death", session.animaldied, animal)
    end
    animal._yuna_pilot = nil
    if not animal:IsValid() then
        session.retarget = nil
        session.sleeptest = nil
        return
    end
    animal:RemoveTag("yuna_possessed")
    if added_character_tag then
        animal:RemoveTag("character")
    end
    if animal.components.locomotor ~= nil then
        animal.components.locomotor:RemoveExternalSpeedMultiplier(player, "yuna_sprint")
    end
    if animal.AnimState ~= nil then
        animal.AnimState:SetDeltaTimeMultiplier(1)
    end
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
    if combat ~= nil and session.lastattack ~= nil and combat.target == session.lastattack then
        combat:DropTarget()
    end
    if session.retarget ~= nil and combat ~= nil and combat.targetfn == nil then
        combat:SetRetargetFunction(session.retarget.period, session.retarget.fn)
    end
    session.retarget = nil
    if animal.sg ~= nil and animal.sg.sg.name == "bird" then
        local _, y, _ = animal.Transform:GetWorldPosition()
        if animal.sg.currentstate.name == BIRD_FLY_STATE or y > 0.2 then
            animal.sg:GoToState("glide")
        end
    end
    animal:RestartBrain(BRAIN_REASON)
end

local function FloatFree(player)
    local session = player._projection
    local origin = session.animal
    if not IsEntity(origin) or origin:IsInLimbo() then
        origin = player
    end
    local x, _, z = origin.Transform:GetWorldPosition()
    ReleaseAnimal(player)
    local spirit = SpawnPrefab("yuna_spirit")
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
    if session.animal ~= nil then
        ReleaseAnimal(player)
    elseif IsEntity(session.vessel) then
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
            player.Physics:Teleport(px, 0, pz)
        end
        if player.Light ~= nil and player:HasTag("playerghost") then
            player.Light:Enable(true)
        end
    end
    SetVessel(player, nil)
    player._projection = nil
    if not session.entering_return and session.disabledcontroller and player.components.playercontroller ~= nil then
        player.components.playercontroller:Enable(true)
    end
end

function Spirit.Return(player, animate)
    if player == nil or player._projection == nil then
        return
    end
    local session = player._projection
    if session.ghost_mode then
        if player.sg ~= nil and player.sg.currentstate.name == STATE then
            player.sg:GoToState(animate and player:HasTag("playerghost") and "appear" or "idle")
        else
            EndProjection(player)
        end
        return
    end
    if animate and player.sg ~= nil and player.sg.currentstate.name == STATE
        and not player:HasTag("playerghost")
        and (player.components.health == nil or not player.components.health:IsDead()) then
        session.entering_return = true
        session.dissipate_spirit = true
        player.sg:GoToState(RETURN_STATE, session.disabledcontroller)
    elseif player.sg ~= nil and player.sg.currentstate.name == STATE then
        player.sg:GoToState("idle")
    else
        EndProjection(player)
    end
end

local function GetAttackRange(animal)
    local combat = animal ~= nil and animal.components ~= nil and animal.components.combat or nil
    local range = combat ~= nil and combat.attackrange or 0
    return math.min(16, math.max(ATTACK_RANGE, range + 2))
end

local function IsValidSpecialTarget(player, animal, target, range)
    return IsEntity(target) and target ~= animal and not target.isplayer and not IsProtected(player, target)
        and target.components.health ~= nil and not target.components.health:IsDead()
        and not target:HasAnyTag("structure", "wall", "INLIMBO", "companion")
        and target:GetDistanceSqToInst(animal) <= range * range
        and (animal.components.combat == nil or animal.components.combat:CanTarget(target))
end

local function CanAttack(player, animal, target)
    local combat = animal.components.combat
    local sg = animal.sg
    local sgname = sg ~= nil and sg.sg ~= nil and sg.sg.name or nil
    local range = GetAttackRange(animal)
    return combat ~= nil and sg ~= nil and (sg:IsListeningForEvent("doattack") or sgname == "shark")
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

local function MakeStateSpecial(cd, state_name, opts)
    opts = opts or {}
    return {
        cd = cd,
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

local HOWL_SPEC = MakeStateSpecial(4.0, "howl", { arg = { count = 1 } })
local SIMPLE_HOWL_SPEC = MakeStateSpecial(4.0, "howl")
local BELLOW_SPEC = MakeStateSpecial(3.0, "bellow")
local WARRIOR_SPEC = MakeStateSpecial(2.0, "warrior_attack", { range = 10, need_target = true, arg = "target" })
local TRI_ATTACK_SPEC = MakeStateSpecial(2.5, "tri_attack", { range = 6, need_target = true })
local MUTANT_BIRD_SPEC = MakeStateSpecial(2.5, "shoot", {
    range = 12,
    need_target = true,
    arg = "target",
    guard = function(animal) return animal.LaunchProjectile ~= nil end,
})

local CREATURE_SPECIALS = {
    -- Targeted special attacks
    spider_warrior = WARRIOR_SPEC,
    spider_dropper = WARRIOR_SPEC,
    spider_spitter = MakeStateSpecial(1.5, "spitter_attack", { range = 12, need_target = true, arg = "target" }),
    spider_moon = MakeStateSpecial(2.5, "spike_attack", {
        range = 12,
        need_target = true,
        arg = "target",
        guard = function(animal) return animal.DoSpikeAttack ~= nil end,
    }),
    catcoon = {
        cd = 2.5,
        range = 10,
        run = function(animal, target, sg, session)
            if target ~= nil and sg.sg.states.pounceattack ~= nil then
                FaceAndSetTarget(animal, target, session)
                sg:GoToState("pounceattack", target)
                return true
            elseif sg.sg.states.hairball_hack ~= nil then
                sg:GoToState("hairball_hack")
                return true
            end
            return false
        end,
    },
    squid = {
        cd = 4.0,
        range = 12,
        need_target = true,
        run = function(animal, target, _, session)
            FaceAndSetTarget(animal, target, session)
            animal:PushEvent("doink", { target = target })
            return true
        end,
    },
    spat = MakeStateSpecial(3.0, "launchprojectile", {
        range = 14,
        need_target = true,
        arg = "target",
        weapon_item = "snotbomb",
        guard = function(animal)
            return (animal.weaponitems ~= nil and animal.weaponitems.snotbomb ~= nil and animal.weaponitems.snotbomb:IsValid())
                or (animal.components.combat ~= nil and animal.components.combat:GetWeapon() ~= nil)
        end,
    }),
    walrus = MakeStateSpecial(2.5, "blowdart", { range = 14, need_target = true, face = true }),
    knight = {
        cd = 3.5,
        range = 12,
        need_target = true,
        run = function(animal, target, _, session)
            FaceAndSetTarget(animal, target, session)
            animal:PushEvent("dojoust", target)
            return true
        end,
    },
    crabking_mob = MakeStateSpecial(3.0, "spin_attack", { range = 10, need_target = true, arg = "target" }),
    birchnutdrake = MakeStateSpecial(2.0, "attack_leap", { range = 8, need_target = true, arg = "target" }),
    bird_mutant = MUTANT_BIRD_SPEC,
    bird_mutant_spitter = MUTANT_BIRD_SPEC,
    buzzard = {
        cd = 4.0,
        range = 10,
        run = function(animal, target, sg, session)
            if animal.canflamethrower and target ~= nil and sg.sg.states.flamethrower_pre ~= nil then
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
    gnarwail = MakeStateSpecial(3.5, "body_slam_pre", { range = 10, need_target = true, arg = "target" }),
    monkey = MakeStateSpecial(2.5, "throw", {
        range = 12,
        need_target = true,
        face = true,
        weapon_item = "thrower",
        guard = function(animal) return animal.HasAmmo ~= nil and animal:HasAmmo() end,
    }),
    merm = TRI_ATTACK_SPEC,
    mermguard = TRI_ATTACK_SPEC,

    -- Self / AoE / no-target specials
    spider_healer = MakeStateSpecial(4.0, "heal", {
        arg = "self",
        guard = function(animal) return animal.DoHeal ~= nil end,
    }),
    mossling = MakeStateSpecial(4.0, "spin_pre", { range = 10 }),
    mushgnome = MakeStateSpecial(3.5, "attack_pre", { range = 10, arg = "target" }),
    shark = {
        cd = 3.0,
        range = 12,
        run = function(animal, target, sg, session)
            if target ~= nil and sg.sg.states.leap ~= nil then
                FaceAndSetTarget(animal, target, session)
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
    cave_vent_mite = MakeStateSpecial(3.0, "blow_attack"),
    archive_centipede = MakeStateSpecial(3.5, "roll_start"),
    molebat = MakeStateSpecial(6.0, "summon_ally"),
    grassgator = MakeStateSpecial(4.0, "dive"),
    beefalo = BELLOW_SPEC,
    koalefant_summer = BELLOW_SPEC,
    koalefant_winter = BELLOW_SPEC,
    koalefant = BELLOW_SPEC,
}

local function DriveAnimal(player, session)
    local animal = session.animal
    local sg = animal.sg
    if sg:HasStateTag("busy") or sg:HasStateTag("attack") or sg:HasStateTag("sleeping") then
        SetAnimalSprint(player, animal, false)
        return
    end
    local direction = session.direction
    if session.target ~= nil and not CanAttack(player, animal, session.target) then
        session.target = nil
    end
    if session.attacking and session.target == nil and animal.components.combat ~= nil
        and (sg:IsListeningForEvent("doattack") or (sg.sg ~= nil and sg.sg.name == "shark")) then
        session.target = FindEnemy(player, animal, GetAttackRange(animal))
    end

    local target = session.target
    if target ~= nil then
        if animal.prefab == "spat" then
            EquipWeaponItem(animal, "meleeweapon")
        elseif animal.prefab == "monkey" then
            EquipWeaponItem(animal, "hitter")
        end
        local combat = animal.components.combat
        if animal:GetDistanceSqToInst(target) <= combat:CalcAttackRangeSq(target) then
            SetAnimalSprint(player, animal, false)
            if session.moving then
                animal.components.locomotor:Stop()
                session.moving = false
            end
            animal:FacePoint(target.Transform:GetWorldPosition())
            if combat:CanAttack(target) then
                combat:SetTarget(target)
                session.lastattack = target
                local attacked = false
                if sg.sg ~= nil and sg.sg.name == "shark" then
                    animal:PushEvent("dobite")
                    attacked = true
                elseif sg:IsListeningForEvent("doattack") then
                    attacked = combat:TryAttack(target)
                end
                if attacked and not session.attacking then
                    session.target = nil
                end
            end
            return
        end
        direction = animal:GetAngleToPoint(target.Transform:GetWorldPosition())
    end

    -- Ordinary birds fly cleanly, or hop on the ground after landing with Space/F.
    if sg.sg.name == "bird" then
        if sg.currentstate.name == BIRD_FLY_STATE or sg.currentstate.name == "glide" then
            return
        end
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
            if direction ~= nil then
                animal.Transform:SetRotation(direction)
                if session.bird_grounded and sg.sg.states.hop ~= nil then
                    if animal.components.locomotor ~= nil then
                        animal.components.locomotor:RemoveExternalSpeedMultiplier(player, "yuna_sprint")
                    end
                    if animal.AnimState ~= nil then
                        animal.AnimState:SetDeltaTimeMultiplier(session.sprinting and 1.5 or 1)
                    end
                    sg:GoToState("hop")
                else
                    SetAnimalSprint(player, animal, false)
                    sg:GoToState(BIRD_FLY_STATE)
                end
            else
                SetAnimalSprint(player, animal, false)
                sg:SetTimeout(2)
            end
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

local function UpdateProjection(player)
    local session = player._projection
    local vessel = session.vessel
    if not IsEntity(vessel) then
        Spirit.Return(player, false)
        return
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
        session.target = nil
    end
    if session.animal ~= nil then
        if IsAnimal(vessel, player) and not IsProtected(player, vessel) then
            if session.ghost_mode then
                local ax, _, az = vessel.Transform:GetWorldPosition()
                player.Transform:SetPosition(ax, 0, az)
            end
            local now = GetTime()
            if now >= (session.next_aggro or 0) then
                session.next_aggro = now + 0.5
                local ax, _, az = vessel.Transform:GetWorldPosition()
                for _, other in ipairs(TheSim:FindEntities(ax, 0, az, 12, { "_combat" })) do
                    if other ~= vessel and other ~= player and not other.isplayer
                        and not other:HasAnyTag("player", "playerghost", "companion")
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
        elseif session.ghost_mode then
            Spirit.Return(player, true)
        else
            FloatFree(player)
        end
    elseif session.direction ~= nil then
        vessel.Transform:SetRotation(session.direction)
        vessel.Physics:SetMotorVel(7, 0, 0)
        session.moving = true
    elseif session.moving then
        vessel.Physics:Stop()
        session.moving = false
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
    session.lostanimal = function(animal)
        if session.animal == animal then
            FloatFree(player)
        end
    end
    session.animaldied = function(animal)
        if session.animal ~= animal then
            return
        end
        if not session.ghost_mode and player.components.health ~= nil and not player.components.health:IsDead() then
            local backlash = math.floor(player.components.health.maxhealth * 0.5 + 0.5)
            Spirit.Return(player, false)
            player.components.health:DoDelta(-backlash, false, "yuna_possession_backlash")
            if player:IsValid() and player.components.health ~= nil and not player.components.health:IsDead() then
                if player.sg ~= nil and not player.sg:HasStateTag("dead") then
                    player.sg:GoToState("hit")
                end
                if player.components.talker ~= nil then
                    player.components.talker:Say("Ai! O choque espiritual feriu meu corpo!")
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
    FloatFree(player)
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
        if inst.sg.statemem.restore_controller and inst.components.playercontroller ~= nil then
            inst.components.playercontroller:Enable(true)
        end
    end,
}

Spirit.bird_fly_state = State {
    name = BIRD_FLY_STATE,
    tags = { "moving", "canrotate", "yuna_flying" },
    onenter = function(inst)
        inst.Physics:SetCollisionMask(inst.components.floater ~= nil and COLLISION.WORLD or COLLISION.GROUND)
        inst.DynamicShadow:SetSize(0.65, 0.5)
        inst.DynamicShadow:Enable(true)
        if inst.components.floater ~= nil then
            inst:PushEvent("on_no_longer_landed")
        end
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
        local target_y = 2.6 + math.sin(GetTime() * 5) * 0.2
        local _, y, _ = inst.Transform:GetWorldPosition()
        local vy = (target_y - y) * 6
        if session.direction ~= nil then
            local speed = session.sprinting and 13.0 or 8.5
            inst.Transform:SetRotation(session.direction)
            inst.Physics:SetMotorVel(speed, vy, 0)
            inst.AnimState:SetDeltaTimeMultiplier(session.sprinting and 1.45 or 1)
            if not inst.AnimState:IsCurrentAnimation("takeoff_diagonal_pre")
                and not inst.AnimState:IsCurrentAnimation("takeoff_diagonal_loop") then
                inst.AnimState:PlayAnimation("takeoff_diagonal_loop", true)
            end
            if GetTime() >= (inst.sg.statemem.flapsound or 0) then
                if inst.SoundEmitter ~= nil then
                    inst.SoundEmitter:PlaySound("dontstarve/birds/wingflap_cage")
                end
                inst.sg.statemem.flapsound = GetTime() + (session.sprinting and 0.38 or 0.55)
            end
        else
            inst.Physics:SetMotorVel(0, vy, 0)
            inst.AnimState:SetDeltaTimeMultiplier(1)
            if not inst.AnimState:IsCurrentAnimation("takeoff_diagonal_pre")
                and not inst.AnimState:IsCurrentAnimation("flap_loop") then
                inst.AnimState:PlayAnimation("flap_loop", true)
            end
        end
    end,
    onexit = function(inst)
        inst.AnimState:SetDeltaTimeMultiplier(1)
        inst.DynamicShadow:SetSize(1, .75)
    end,
}

local function AttachAnimal(player, target)
    local session = player._projection
    session.animal = target
    target._yuna_pilot = player
    target:StopBrain(BRAIN_REASON)
    target:ClearBufferedAction()
    target.components.locomotor:Stop()
    -- Combat can acquire targets on a timer independently of the brain.
    local combat = target.components.combat
    if combat ~= nil and combat.targetfn ~= nil then
        session.retarget = { period = combat.retargetperiod, fn = combat.targetfn }
        combat:SetRetargetFunction(nil, nil)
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
    if not target:HasTag("character") then
        target:AddTag("character")
        session.added_character_tag = true
    else
        session.added_character_tag = false
    end
    for _, event in ipairs(HOST_EVENTS) do
        player:ListenForEvent(event, session.lostanimal, target)
    end
    player:ListenForEvent("death", session.animaldied, target)
    session.animalhealthdelta = function(animal)
        if session.animal == animal then
            SyncAnimalHealth(player, animal)
        end
    end
    player:ListenForEvent("healthdelta", session.animalhealthdelta, target)
    SyncAnimalHealth(player, target, true)
    SetVessel(player, target)
    if target.sg ~= nil and target.sg.sg.name == "mole" and target.isunder then
        target.sg:GoToState("enter")
    end
end

local function FindAnimalNearPoint(player, origin, x, z, radius)
    local best, best_dist_sq
    local check_tether = origin ~= player
    for _, ent in ipairs(TheSim:FindEntities(x, 0, z, radius or 2.0)) do
        if IsAnimal(ent) and not IsProtected(player, ent)
            and origin:GetDistanceSqToInst(ent) <= REACH * REACH
            and (not check_tether or player:GetDistanceSqToInst(ent) <= TETHER * TETHER) then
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
        session.lostanimal = function(animal)
            if session.animal == animal then
                Spirit.Return(player, true)
            end
        end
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
        local px, _, pz = player.Transform:GetWorldPosition()
        local target = FindAnimalNearPoint(player, player, px, pz, REACH)
        if target ~= nil then
            if not HasEnoughMana(player) then
                return
            end
            player.sg:GoToState(STATE, target)
        elseif player.components.talker ~= nil then
            player.components.talker:Say("Aproxime-se de um animal para possuir!")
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

function Spirit.Possess(player, seq, target, click_x, click_z)
    local session = player ~= nil and player._projection or nil
    if session == nil then
        if player ~= nil and player.prefab == "yuna" and player:HasTag("playerghost")
            and player.sg ~= nil and not player.sg:HasStateTag("busy") then
            local skel = IsOwnSkeleton(player, target) and target or nil
            if skel == nil and type(click_x) == "number" and type(click_z) == "number" then
                skel = FindOwnSkeletonNearPoint(player, click_x, click_z, 2.5)
            end
            if skel ~= nil and player:GetDistanceSqToInst(skel) <= REACH * REACH then
                TryReviveFromSkeleton(player, skel)
                return
            end
            local eligible = IsAnimal(target) and not IsProtected(player, target)
                and player:GetDistanceSqToInst(target) <= REACH * REACH
            if not eligible and type(click_x) == "number" and type(click_z) == "number" then
                target = FindAnimalNearPoint(player, player, click_x, click_z, 2.0)
                eligible = target ~= nil
            end
            if eligible then
                if not HasEnoughMana(player) then
                    return
                end
                player.sg:GoToState(STATE, target)
            end
        end
        return
    end
    local vessel = session.vessel
    if seq ~= session.seq or not IsEntity(vessel) then
        return
    end
    if session.animal ~= nil then
        if session.ghost_mode then
            Spirit.Return(player, true)
        else
            FloatFree(player)
        end
        return
    end
    local eligible = IsAnimal(target) and not IsProtected(player, target)
        and vessel:GetDistanceSqToInst(target) <= REACH * REACH
        and player:GetDistanceSqToInst(target) <= TETHER * TETHER
    if not eligible and type(click_x) == "number" and type(click_z) == "number" then
        target = FindAnimalNearPoint(player, vessel, click_x, click_z)
        eligible = target ~= nil
    end
    if not eligible then
        return
    end
    AttachAnimal(player, target)
    if vessel.Dissipate ~= nil then
        vessel:Dissipate()
    else
        vessel:Remove()
    end
end

function Spirit.Special(player, seq)
    local session = player ~= nil and player._projection or nil
    if session == nil or seq ~= session.seq or session.animal == nil or not IsEntity(session.animal) then
        return
    end
    local animal = session.animal
    local sg = animal.sg
    if sg == nil or sg.sg == nil or sg:HasStateTag("sleeping") or sg:HasStateTag("dead") then
        return
    end
    local sgname = sg.sg.name
    local curname = sg.currentstate ~= nil and sg.currentstate.name or nil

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
            session.bird_grounded = true
            sg:GoToState("glide")
        elseif curname ~= "glide" then
            session.bird_grounded = false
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

    local spec = CREATURE_SPECIALS[animal.prefab] or CREATURE_SPECIALS[sgname]
    if spec == nil then
        return
    end
    local now = GetTime()
    if now < (session.special_cd or 0) then
        return
    end
    local target = GetSpecialTarget(player, animal, session, spec.range)
    if spec.need_target and target == nil then
        if player.components.talker ~= nil then
            player.components.talker:Say("Nenhum alvo ao alcance!")
        end
        return
    end
    SetAnimalSprint(player, animal, false)
    if session.moving and animal.components.locomotor ~= nil then
        animal.components.locomotor:Stop()
        session.moving = false
    end
    if spec.run(animal, target, sg, session) then
        session.special_cd = now + (spec.cd or 2.5)
    end
end

function Spirit.Drive(player, seq, angle, attacking, target, sprinting)
    local session = player ~= nil and player._projection or nil
    local vessel = session ~= nil and session.vessel or nil
    if session == nil or seq ~= session.seq or not IsEntity(vessel)
        or type(angle) ~= "number" or not (angle == -1 or angle >= 0 and angle < 360)
        or (attacking ~= nil and type(attacking) ~= "boolean")
        or (sprinting ~= nil and type(sprinting) ~= "boolean") then
        return
    end
    attacking = attacking == true
    sprinting = sprinting == true
    session.deadline = GetTime() + .6
    session.direction = angle >= 0 and angle or nil
    if session.animal ~= nil then
        if target ~= nil and CanAttack(player, vessel, target) then
            session.target = target
        elseif not attacking and (session.attacking or session.direction ~= nil) then
            session.target = nil
        end
        session.attacking = attacking
        session.sprinting = sprinting
    else
        session.sprinting = false
    end
end

function Spirit.BlinkAnimal(player, angle)
    local session = player ~= nil and player._projection or nil
    local animal = session ~= nil and session.animal or nil
    if not IsEntity(animal) or animal.Physics == nil then
        return false
    end
    if animal.components.health ~= nil and animal.components.health:IsDead() then
        return false
    end
    if animal.sg ~= nil and (animal.sg:HasStateTag("dead") or animal.sg:HasStateTag("sleeping") or animal.sg:HasStateTag("frozen")) then
        return false
    end

    local dir = (type(angle) == "number" and angle >= 0 and angle < 360) and angle or animal.Transform:GetRotation()
    local rad = dir * DEGREES
    local dx, dz = math.cos(rad), -math.sin(rad)
    local ax, ay, az = animal.Transform:GetWorldPosition()
    local px, _, pz = player.Transform:GetWorldPosition()

    local is_flying = animal.sg ~= nil and animal.sg.currentstate ~= nil and animal.sg.currentstate.name == BIRD_FLY_STATE
    local is_aquatic = animal:HasTag("aquatic") or animal:HasTag("oceanfish") or animal.components.oceanfishable ~= nil
        or animal.prefab == "squid" or animal.prefab == "shark" or animal.prefab == "gnarwail"

    local tx, tz
    for _, dist in ipairs({ 5.5, 4.5, 3.5, 2.5, 1.5 }) do
        local cx, cz = ax + dx * dist, az + dz * dist
        local within_tether = session.ghost_mode or ((cx - px) * (cx - px) + (cz - pz) * (cz - pz) <= TETHER * TETHER)
        if within_tether then
            local passable
            if is_flying then
                passable = TheWorld.Map:IsValidTileAtPoint(cx, 0, cz)
            elseif is_aquatic then
                passable = TheWorld.Map:IsOceanAtPoint(cx, 0, cz)
            else
                passable = TheWorld.Map:IsPassableAtPoint(cx, 0, cz)
            end
            if passable then
                tx, tz = cx, cz
                break
            end
        end
    end
    if tx == nil then
        return false
    end

    local puff1 = SpawnPrefab("small_puff")
    if puff1 ~= nil then
        puff1.Transform:SetPosition(ax, ay, az)
    end
    if animal.components.locomotor ~= nil then
        animal.components.locomotor:Stop()
    end
    animal.Physics:Teleport(tx, ay, tz)
    animal.Transform:SetRotation(dir)
    local puff2 = SpawnPrefab("small_puff")
    if puff2 ~= nil then
        puff2.Transform:SetPosition(tx, ay, tz)
    end
    local emitter = animal.SoundEmitter or player.SoundEmitter
    if emitter ~= nil then
        emitter:PlaySound("dontstarve/wilson/attack_whoosh")
    end

    if animal.components.health ~= nil then
        if session.blink_iframe_task ~= nil then
            session.blink_iframe_task:Cancel()
        else
            session.blink_was_invincible = animal.components.health:IsInvincible() == true
        end
        animal.components.health:SetInvincible(true)
        session.blink_iframe_task = animal:DoTaskInTime(0.4, function(ent)
            if ent:IsValid() and ent.components.health ~= nil then
                ent.components.health:SetInvincible(session.blink_was_invincible == true)
            end
            session.blink_iframe_task = nil
            session.blink_was_invincible = nil
        end)
    end
    return true
end

return Spirit
