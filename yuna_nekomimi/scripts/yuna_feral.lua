-- The stride lasts twelve frames. Keep DST's ground checks, step timing
-- and predicted directions, with Yuna's own hand and wrist transforms.
local function EnterRun(inst)
    inst.Transform:SetPredictedSixFaced()
    inst.components.locomotor:RunForward()
    if not inst.AnimState:IsCurrentAnimation("yuna_feral_run") then
        inst.AnimState:PlayAnimation("yuna_feral_run", true)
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
        inst.Transform:ClearPredictedFacingModel()
    end
end

local function AddYunaRun(sg)
    local tags = { "moving", "running", "canrotate" }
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

local function FinishRise(inst)
    inst.sg:GoToState("idle")
end

-- The server signals the short recovery to the predicting client. Interruptions
-- leave the stance disabled and discard the timeout along with the state.
AddStategraphState("wilson", GLOBAL.State {
    name = "yuna_feral_rise",
    tags = { "busy", "pausepredict", "nomorph", "nodangle" },
    onenter = function(inst)
        inst.components.locomotor:Stop()
        inst.Physics:Stop()
        if inst.components.playercontroller ~= nil then
            inst.components.playercontroller:RemotePausePrediction()
        end
        inst.AnimState:PlayAnimation("yuna_feral_rise")
        inst.sg:SetTimeout(inst.AnimState:GetCurrentAnimationLength() + 2 * GLOBAL.FRAMES)
    end,
    events = {
        GLOBAL.EventHandler("animover", function(inst)
            if inst.AnimState:AnimDone() then
                FinishRise(inst)
            end
        end),
    },
    ontimeout = FinishRise,
})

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
