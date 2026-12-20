-- player_common already loads the six-facing run. Only its motion and
-- footsteps are shared. Yuna's prefab owns the speed and hunger modifiers.
local function EnterRun(inst)
    inst.Transform:SetPredictedSixFaced()
    inst.components.locomotor:RunForward()
    if not inst.AnimState:IsCurrentAnimation("run_monkey_loop") then
        inst.AnimState:OverrideSymbol("hand", "yuna", "yuna_run_hand")
        inst.AnimState:PlayAnimation("run_monkey_loop", true)
    end
    inst.sg:SetTimeout(inst.AnimState:GetCurrentAnimationLength())
end

local function KeepRunning(inst)
    inst.components.locomotor:RunForward()
end

local function RepeatRun(inst)
    inst.sg:GoToState("yuna_feral_run")
end

local function ExitRun(inst, nextstate)
    if nextstate ~= "yuna_feral_run" then
        inst.AnimState:ClearOverrideSymbol("hand")
        inst.Transform:ClearPredictedFacingModel()
    end
end

local function AddYunaRun(sg)
    -- The monkey tag selects the matching recovery in the game's run_stop.
    local tags = { "moving", "running", "canrotate", "monkey" }
    if sg.name == "wilson" then
        tags[#tags + 1] = "autopredict"
    end
    local run = GLOBAL.State {
        name = "yuna_feral_run",
        tags = tags,
        onenter = EnterRun,
        onupdate = KeepRunning,
        ontimeout = RepeatRun,
        onexit = ExitRun,
        timeline = sg.states.run_monkey.timeline,
    }
    -- Use the same transitions for storms, cautious walking and ice.
    run.events = sg.states.run_monkey.events
    sg.states[run.name] = run
end

AddStategraphPostInit("wilson", AddYunaRun)
AddStategraphPostInit("wilson_client", AddYunaRun)

-- Preserve DST's buffered attack, hit frame, cooldown and interruption logic.
-- Clients predict the same motion. The built-in punch and swipe both last 31 frames.
local function AddYunaClawSwipe(sg)
    local attack = sg.states.attack
    local enter_attack = attack.onenter
    attack.onenter = function(inst, ...)
        enter_attack(inst, ...)
        if inst.prefab == "yuna" and inst.sg.currentstate == attack
            and inst:HasTag("yuna_quadruped") and not inst:HasTag("playerghost")
            and inst._projection == nil and inst._projectionview == nil
            and inst.AnimState:IsCurrentAnimation("punch")
            and inst.replica.inventory ~= nil
            and inst.replica.inventory:GetEquippedItem(GLOBAL.EQUIPSLOTS.HANDS) == nil then
            inst.AnimState:PlayAnimation("yuna_claw_swipe")
        end
    end
end

AddStategraphPostInit("wilson", AddYunaClawSwipe)
AddStategraphPostInit("wilson_client", AddYunaClawSwipe)
