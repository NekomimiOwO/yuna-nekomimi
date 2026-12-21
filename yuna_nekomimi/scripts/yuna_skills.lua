local L = require("yuna_strings")
-- Server-authoritative active skills for Yuna: Feline Dodge Roll, Blink & Meditation.
local Spirit = require("yuna_projection")
local Bell = require("yuna_bell")
local Skills = {}

local DODGE_STATE = "yuna_dodge"
local MEDITATE_STATE = "yuna_meditate"
local DODGE_COOLDOWN = 1.5
local DODGE_MANA_COST = 10

local function NeedsCarryPose(player)
    local rider, inventory = player.components.rider, player.components.inventory
    return (rider ~= nil and rider:IsRiding()) or (inventory ~= nil and inventory:IsHeavyLifting())
end

local function CanAct(player, allow_meditate, allow_carry_pose)
    if player == nil or player.prefab ~= "yuna" or player.sg == nil then
        return false
    end
    if player:HasTag("playerghost") or player._projection ~= nil then
        return false
    end
    if player.components.health ~= nil and player.components.health:IsDead() then
        return false
    end
    if not allow_carry_pose and NeedsCarryPose(player) then
        return false
    end
    if player.sg:HasStateTag("sleeping") or player.sg:HasStateTag("jumping") or player.sg:HasStateTag("frozen") then
        return false
    end
    local cur = player.sg.currentstate ~= nil and player.sg.currentstate.name or nil
    if allow_meditate and cur == MEDITATE_STATE then
        return true
    end
    if player.sg:HasStateTag("busy") or player.sg:HasStateTag("attack") then
        return false
    end
    return true
end

-- The two 25-frame clips share the same midpoint. Commit once on the server
-- so an interrupted gesture and a save always reflect the visible hood.
local HOOD_STATE = "yuna_adjust_hood"

function Skills.ToggleHood(player)
    if not CanAct(player, false, true) or player.SetYunaHood == nil then
        return
    end
    local up = not player._yuna_hood_up
    -- Keep the active pose if a hat covers the hood or the hands are unavailable.
    if player.components.inventory:GetEquippedItem(EQUIPSLOTS.HEAD) ~= nil
        or NeedsCarryPose(player) or player.sg:HasStateTag("yuna_meditating") then
        player:SetYunaHood(up, true)
        return
    end
    player.sg:GoToState(HOOD_STATE, up)
end

local function FinishHood(inst)
    inst.sg:GoToState("idle")
end

Skills.hood_state = State {
    name = HOOD_STATE,
    tags = { "busy", "nopredict", "nomorph" },
    onenter = function(inst, up)
        inst.sg.statemem.hood_up = up == true
        inst.components.locomotor:Stop()
        inst:ClearBufferedAction()
        if inst.components.playercontroller ~= nil then
            inst.components.playercontroller:RemotePausePrediction()
        end
        inst.AnimState:PlayAnimation(up and "yuna_hood_on" or "yuna_hood_off")
        inst.sg:SetTimeout(27 * FRAMES)
    end,
    timeline = {
        TimeEvent(12 * FRAMES, function(inst)
            inst:SetYunaHood(inst.sg.statemem.hood_up, true)
        end),
    },
    events = {
        EventHandler("animover", FinishHood),
    },
    ontimeout = FinishHood,
}

function Skills.Dodge(player, angle)
    if player ~= nil and player.prefab == "yuna" and player._projection ~= nil and player._projection.animal ~= nil then
        if angle ~= nil and (type(angle) ~= "number" or angle < 0 or angle >= 360) then
            return
        end
        local now = GetTime()
        if now < (player._yuna_dodge_cd or 0) then
            return
        end
        if player.GetYunaMana ~= nil and player:GetYunaMana() < DODGE_MANA_COST then
            if player.components.talker ~= nil then
                player.components.talker:Say(L.need_blink)
            end
            return
        end
        if Spirit.BlinkAnimal(player, angle) then
            if player.DoYunaManaDelta ~= nil then
                player:DoYunaManaDelta(-DODGE_MANA_COST)
            end
            player._yuna_dodge_cd = now + DODGE_COOLDOWN
        end
        return
    end
    if not CanAct(player, true) then
        return
    end
    if angle ~= nil and (type(angle) ~= "number" or angle < 0 or angle >= 360) then
        return
    end
    local now = GetTime()
    if now < (player._yuna_dodge_cd or 0) then
        return
    end
    if player.GetYunaMana ~= nil and player:GetYunaMana() < DODGE_MANA_COST then
        if player.components.talker ~= nil then
            player.components.talker:Say(L.need_roll)
        end
        return
    end
    if player.DoYunaManaDelta ~= nil then
        player:DoYunaManaDelta(-DODGE_MANA_COST)
    end
    player._yuna_dodge_cd = now + DODGE_COOLDOWN
    player.sg:GoToState(DODGE_STATE, angle)
end

function Skills.ToggleMeditate(player, ritual)
    if player == nil or player.prefab ~= "yuna" or player.sg == nil then
        return
    end
    local sitting = player.sg.currentstate ~= nil and player.sg.currentstate.name == MEDITATE_STATE
    if sitting and ritual ~= true then
        player.sg:GoToState("idle")
        return
    end
    if not CanAct(player, true) then return end
    local bell
    if ritual == true then
        if player._yuna_ritual ~= nil then return end
        bell = Bell.CanCharge(player)
        if bell == nil then return end
    end
    if not sitting then
        if player.SetYunaQuadruped ~= nil then
            player:SetYunaQuadruped(false)
        end
        player.sg:GoToState(MEDITATE_STATE)
    end
    if bell ~= nil then Bell.Channel(player, bell) end
end

Skills.dodge_state = State {
    name = DODGE_STATE,
    tags = { "busy", "evade", "noattack", "nopredict", "nomorph" },
    onenter = function(inst, angle)
        inst.components.locomotor:Stop()
        inst:ClearBufferedAction()
        if inst.components.playercontroller ~= nil then
            inst.components.playercontroller:RemotePausePrediction()
        end
        if type(angle) == "number" and angle >= 0 and angle < 360 then
            inst.Transform:SetRotation(angle)
        end
        local health = inst.components.health
        inst.sg.statemem.was_invincible = health ~= nil and health:IsInvincible() or false
        if health ~= nil then
            health:SetInvincible(true)
        end
        inst.components.locomotor:EnableGroundSpeedMultiplier(false)
        if inst.Physics ~= nil then
            inst.Physics:SetCollisionMask(COLLISION.WORLD, COLLISION.OBSTACLES, COLLISION.LIMITS)
            inst.Physics:SetMotorVelOverride(18, 0, 0)
        end
        inst.AnimState:PlayAnimation("jumpout")
        local fx = SpawnPrefab("small_puff")
        if fx ~= nil then
            fx.Transform:SetPosition(inst.Transform:GetWorldPosition())
        end
        if inst.SoundEmitter ~= nil then
            inst.SoundEmitter:PlaySound("dontstarve/wilson/attack_whoosh")
        end
        inst.sg:SetTimeout(0.6)
    end,
    timeline = {
        TimeEvent(6 * FRAMES, function(inst)
            if inst.Physics ~= nil then
                inst.Physics:SetMotorVelOverride(11, 0, 0)
            end
        end),
        TimeEvent(10 * FRAMES, function(inst)
            if inst.Physics ~= nil then
                inst.Physics:ClearMotorVelOverride()
                inst.Physics:Stop()
            end
        end),
        TimeEvent(12 * FRAMES, function(inst)
            if inst.components.health ~= nil then
                inst.components.health:SetInvincible(inst.sg.statemem.was_invincible == true)
            end
        end),
        TimeEvent(14 * FRAMES, function(inst)
            inst.sg:GoToState("idle")
        end),
    },
    ontimeout = function(inst)
        inst.sg:GoToState("idle")
    end,
    onexit = function(inst)
        if inst.Physics ~= nil then
            inst.Physics:ClearMotorVelOverride()
        end
        if inst.components.locomotor ~= nil then
            inst.components.locomotor:EnableGroundSpeedMultiplier(true)
        end
        ChangeToCharacterPhysics(inst)
        if inst.components.health ~= nil then
            inst.components.health:SetInvincible(inst.sg.statemem.was_invincible == true)
        end
    end,
}

Skills.meditate_state = State {
    name = MEDITATE_STATE,
    tags = { "idle", "canrotate", "yuna_meditating" },
    onenter = function(inst)
        inst.components.locomotor:Stop()
        inst:ClearBufferedAction()
        inst._yuna_meditating = true
        inst.AnimState:PlayAnimation("emote_pre_sit2")
        inst.AnimState:PushAnimation("emote_loop_sit2", true)
        if inst.components.sanity ~= nil then
            inst.components.sanity.externalmodifiers:SetModifier(inst, 2.5 / 60, "yuna_meditate")
        end
        local fx = SpawnPrefab("yuna_meditate_fx")
        if fx ~= nil then
            fx.entity:SetParent(inst.entity)
            fx.Transform:SetPosition(0, 0.25, 0)
            inst.sg.statemem.meditate_fx = fx
        end
        inst.sg.statemem.meditate_task = inst:DoPeriodicTask(0.2, function(ent)
            if ent == nil or not ent:IsValid() or ent.components.health == nil or ent.components.health:IsDead() then
                return
            end
            local hunger = ent.components.hunger
            if hunger ~= nil then
                local has_food = hunger.current > 0
                if has_food then
                    hunger:DoDelta(-0.1, true)
                    if ent.components.health:IsHurt() then
                        ent.components.health:DoDelta(0.1, true, "yuna_meditate")
                    end
                end
            elseif ent.components.health:IsHurt() then
                ent.components.health:DoDelta(0.1, true, "yuna_meditate")
            end
        end)
        if inst.SoundEmitter ~= nil then
            inst.SoundEmitter:PlaySound("dontstarve/common/together/celestial_orb/active")
        end
    end,
    events = {
        -- SGwilson's default talk event leaves idle states, cancelling the ritual.
        EventHandler("ontalk", function() return true end),
        EventHandler("locomote", function(inst)
            if inst.components.locomotor ~= nil and inst.components.locomotor:WantsToMoveForward() then
                inst.sg:GoToState("run_start")
            end
        end),
        EventHandler("attacked", function(inst)
            if inst.components.health == nil or not inst.components.health:IsDead() then
                inst.sg:GoToState("hit")
            end
        end),
        EventHandler("doattack", function(inst)
            inst.sg:GoToState("idle")
        end),
    },
    onexit = function(inst)
        Bell.Cancel(inst)
        inst._yuna_meditating = false
        if inst.components.sanity ~= nil then
            inst.components.sanity.externalmodifiers:RemoveModifier(inst, "yuna_meditate")
        end
        if inst.sg.statemem.meditate_task ~= nil then
            inst.sg.statemem.meditate_task:Cancel()
            inst.sg.statemem.meditate_task = nil
        end
        if inst.sg.statemem.meditate_fx ~= nil and inst.sg.statemem.meditate_fx:IsValid() then
            inst.sg.statemem.meditate_fx:Remove()
        end
        inst.sg.statemem.meditate_fx = nil
    end,
}

local function ApplyFeralBleed(attacker, target)
    if target == nil or not target:IsValid() then
        return
    end
    if target._yuna_bleed_task ~= nil then
        target._yuna_bleed_task:Cancel()
        target._yuna_bleed_task = nil
    end
    target._yuna_bleed_ticks = 4
    target._yuna_bleed_task = target:DoPeriodicTask(1.0, function(ent)
        if not ent:IsValid() or ent.components.health == nil or ent.components.health:IsDead() then
            if ent._yuna_bleed_task ~= nil then
                ent._yuna_bleed_task:Cancel()
                ent._yuna_bleed_task = nil
            end
            return
        end
        local ticks = (ent._yuna_bleed_ticks or 0) - 1
        ent._yuna_bleed_ticks = ticks
        ent.components.health:DoDelta(-6, true, "yuna_bleed", nil, attacker)
        local blood = SpawnPrefab("minotaur_blood1")
        if blood ~= nil then
            blood.Transform:SetPosition(ent.Transform:GetWorldPosition())
        end
        if ticks <= 0 and ent._yuna_bleed_task ~= nil then
            ent._yuna_bleed_task:Cancel()
            ent._yuna_bleed_task = nil
        end
    end)
end

-- Both the local controller and the server resolve a left click through this picker.
-- Structures with combat (e.g. hives) accept ATTACK like a melee weapon.
-- Keep normal interactions first. Claws never provide tool actions.
local function CanClaw(player, target)
    if target == nil or target == player or not target:IsValid()
        or target.replica.combat == nil or target.isplayer
        or (player.TargetForceAttackOnly ~= nil and player:TargetForceAttackOnly(target))
        or target:HasAnyTag("player", "playerghost", "wall", "companion",
            "stealth", "mustforceattack", "INLIMBO", "noattack", "notarget")
        or player:HasAnyTag("playerghost", "dead")
        or player._projection ~= nil or player._projectionview ~= nil
        or (player._yuna_vessel ~= nil and player._yuna_vessel:value() ~= nil) then
        return false
    end
    local inv, combat, rider = player.replica.inventory, player.replica.combat, player.replica.rider
    if inv == nil or inv:GetActiveItem() ~= nil or inv:GetEquippedItem(EQUIPSLOTS.HANDS) ~= nil
        or inv:IsHeavyLifting() or inv:IsFloaterHeld() or (rider ~= nil and rider:IsRiding()) then
        return false
    end
    local follower = target.replica.follower
    local leader = follower ~= nil and follower:GetLeader() or nil
    return (leader == nil or not leader:HasTag("player"))
        and combat ~= nil and combat:CanTarget(target) and not combat:IsAlly(target)
end

function Skills.AttachClawActions(picker, inst)
    if inst.prefab ~= "yuna" then
        return
    end
    local get_left = picker.GetLeftClickActions
    function picker:GetLeftClickActions(position, target, ...)
        local actions = get_left(self, position, target, ...)
        if actions ~= nil and (#actions == 0 or (#actions == 1 and
            (actions[1].action == ACTIONS.WALKTO or actions[1].action == ACTIONS.LOOKAT)))
            and target ~= nil and not inst.components.playercontroller:IsControlPressed(CONTROL_FORCE_INSPECT)
            and CanClaw(inst, target) then
            local attack = self:SortActionList({ ACTIONS.ATTACK }, target)
            if #attack > 0 then
                return attack
            end
        end
        return actions
    end
end

function Skills.AttachCombatPassives(inst)
    inst._yuna_last_combat_time = -100
    inst._yuna_claw_combo = 0
    inst._yuna_claw_combo_time = 0
    inst._yuna_ambush_cd = 0

    local function IsAmbushReady(player)
        if player == nil or not player:IsValid() or player:HasTag("playerghost") or player._projection ~= nil then
            return false
        end
        if player.components.health ~= nil and player.components.health:IsDead() then
            return false
        end
        local has_hat = player.components.inventory ~= nil and player.components.inventory:GetEquippedItem(EQUIPSLOTS.HEAD) ~= nil
        local is_dark = TheWorld:HasTag("cave") or not TheWorld.state.isday
        local now = GetTime()
        return player._yuna_hood_up and not has_hat and is_dark
            and (now - (player._yuna_last_combat_time or -100)) >= 8
            and now >= (player._yuna_ambush_cd or 0)
    end

    local function RefreshAmbushFX(player)
        if IsAmbushReady(player) then
            if player._yuna_ambush_fx == nil or not player._yuna_ambush_fx:IsValid() then
                local fx = SpawnPrefab("yuna_ambush_fx")
                if fx ~= nil then
                    fx.entity:SetParent(player.entity)
                    fx.Transform:SetPosition(0, 0.35, 0)
                    player._yuna_ambush_fx = fx
                end
            end
        elseif player._yuna_ambush_fx ~= nil then
            if player._yuna_ambush_fx:IsValid() then
                player._yuna_ambush_fx:Remove()
            end
            player._yuna_ambush_fx = nil
        end
    end

    inst._yuna_ambush_fx_task = inst:DoPeriodicTask(0.4, RefreshAmbushFX)
    inst:ListenForEvent("equip", RefreshAmbushFX)
    inst:ListenForEvent("unequip", RefreshAmbushFX)
    inst:ListenForEvent("ms_becameghost", RefreshAmbushFX)
    inst:ListenForEvent("onremove", function(player)
        if player._yuna_ambush_fx_task ~= nil then
            player._yuna_ambush_fx_task:Cancel()
            player._yuna_ambush_fx_task = nil
        end
        if player._yuna_ambush_fx ~= nil then
            if player._yuna_ambush_fx:IsValid() then
                player._yuna_ambush_fx:Remove()
            end
            player._yuna_ambush_fx = nil
        end
    end)

    inst:ListenForEvent("attacked", function(player)
        player._yuna_last_combat_time = GetTime()
        RefreshAmbushFX(player)
    end)

    inst:ListenForEvent("onhitother", function(player, data)
        if player._yuna_proc_guard or data == nil then
            return
        end
        local target = data.target
        if target == nil or not target:IsValid() or target.components.health == nil or target.components.health:IsDead()
            or target.isplayer or target:HasAnyTag("player", "playerghost", "structure", "wall", "INLIMBO") then
            return
        end

        local now = GetTime()
        local out_of_combat = (now - (player._yuna_last_combat_time or -100)) >= 8
        player._yuna_last_combat_time = now

        -- Passive A: Hood Night Ambush Strike
        local has_hat = player.components.inventory ~= nil and player.components.inventory:GetEquippedItem(EQUIPSLOTS.HEAD) ~= nil
        local is_dark = TheWorld:HasTag("cave") or not TheWorld.state.isday
        if out_of_combat and now >= (player._yuna_ambush_cd or 0) and player._yuna_hood_up and not has_hat and is_dark then
            player._yuna_ambush_cd = now + 10
            local bonus = math.max(15, math.floor((data.damageresolved or data.damage or 34) * 0.75 + 0.5))
            player._yuna_proc_guard = true
            target.components.health:DoDelta(-bonus, false, "yuna_ambush", nil, player)
            player._yuna_proc_guard = nil
            local fx = SpawnPrefab("shadowstrike_slash2_fx")
            if fx ~= nil then
                fx.Transform:SetPosition(target.Transform:GetWorldPosition())
            end
            if player.SoundEmitter ~= nil then
                player.SoundEmitter:PlaySound("dontstarve/wilson/attack_whoosh")
            end
            if player.components.talker ~= nil then
                player.components.talker:Say(L.ambush)
            end
        end
        RefreshAmbushFX(player)

        -- Passive B: Feral 3-Hit Claw Bleed Combo
        if player:HasTag("yuna_quadruped") and not player:HasTag("playerghost")
            and player._projection == nil and data.from_doattack and data.weapon == nil and not data.redirected
            and player.components.inventory:GetEquippedItem(EQUIPSLOTS.HANDS) == nil
            and target:IsValid() and target.components.health ~= nil and not target.components.health:IsDead() then
            if (now - (player._yuna_claw_combo_time or 0)) > 3.5 then
                player._yuna_claw_combo = 0
            end
            player._yuna_claw_combo = (player._yuna_claw_combo or 0) + 1
            player._yuna_claw_combo_time = now
            if player._yuna_claw_combo >= 3 then
                player._yuna_claw_combo = 0
                player._yuna_proc_guard = true
                target.components.health:DoDelta(-15, false, "yuna_feral_rend", nil, player)
                player._yuna_proc_guard = nil
                if target:IsValid() and target.components.health ~= nil and not target.components.health:IsDead() then
                    ApplyFeralBleed(player, target)
                end
                if player.DoYunaStaminaDelta ~= nil then
                    player:DoYunaStaminaDelta(2)
                end
                local fx = SpawnPrefab("shadowstrike_slash_fx")
                if fx ~= nil then
                    fx.Transform:SetPosition(target.Transform:GetWorldPosition())
                end
                if player.SoundEmitter ~= nil then
                    player.SoundEmitter:PlaySound("dontstarve/wilson/attack_whoosh")
                end
            end
        end
    end)
end

return Skills
