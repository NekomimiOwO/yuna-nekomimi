local SPARKLE_TEXTURE = "fx/sparkle.tex"
local ADD_SHADER = "shaders/vfx_particle_add.ksh"

local COLOUR_ENVELOPE_NAME = "yuna_meditate_colourenvelope"
local SCALE_ENVELOPE_NAME = "yuna_meditate_scaleenvelope"

local assets =
{
    Asset("IMAGE", SPARKLE_TEXTURE),
    Asset("SHADER", ADD_SHADER),
}

local function IntColour(r, g, b, a)
    return { r / 255, g / 255, b / 255, a / 255 }
end

local function InitEnvelope()
    EnvelopeManager:AddColourEnvelope(
        COLOUR_ENVELOPE_NAME,
        {
            { 0,   IntColour(40, 150, 255, 0) },
            { .18, IntColour(70, 195, 255, 210) },
            { .55, IntColour(125, 225, 255, 190) },
            { .85, IntColour(60, 165, 255, 110) },
            { 1,   IntColour(30, 120, 255, 0) },
        }
    )

    local max_scale = .42
    EnvelopeManager:AddVector2Envelope(
        SCALE_ENVELOPE_NAME,
        {
            { 0,   { .15, .15 } },
            { .25, { max_scale, max_scale } },
            { .75, { .36, .36 } },
            { 1,   { .18, .18 } },
        }
    )

    InitEnvelope = nil
    IntColour = nil
end

local MAX_LIFETIME = 1.6

local function emit_particle_fn(effect, sphere_emitter)
    local px, py, pz = sphere_emitter()
    py = math.abs(py) * 0.6 + 0.15
    local vx = .008 * UnitRand()
    local vy = .032 + .022 * math.random()
    local vz = .008 * UnitRand()
    local lifetime = MAX_LIFETIME * (.75 + UnitRand() * .25)
    local angle = math.random() * 360
    local ang_vel = (UnitRand() - .5) * 4
    local uv_offset = math.random(0, 3) * .25

    effect:AddRotatingParticleUV(
        0,
        lifetime,
        px, py, pz,
        vx, vy, vz,
        angle, ang_vel,
        uv_offset, 0
    )
end

local function fn()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddNetwork()

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst.entity:SetPristine()
    inst.persists = false

    -- Dedicated server does not need to spawn local particle fx
    if TheNet:IsDedicated() then
        return inst
    elseif InitEnvelope ~= nil then
        InitEnvelope()
    end

    local effect = inst.entity:AddVFXEffect()
    effect:InitEmitters(1)

    effect:SetRenderResources(0, SPARKLE_TEXTURE, ADD_SHADER)
    effect:SetRotationStatus(0, true)
    effect:SetUVFrameSize(0, .25, 1)
    effect:SetMaxNumParticles(0, 128)
    effect:SetMaxLifetime(0, MAX_LIFETIME)
    effect:SetColourEnvelope(0, COLOUR_ENVELOPE_NAME)
    effect:SetScaleEnvelope(0, SCALE_ENVELOPE_NAME)
    effect:SetBlendMode(0, BLENDMODE.Additive)
    effect:EnableBloomPass(0, true)
    effect:SetSortOrder(0, 0)
    effect:SetSortOffset(0, 2)
    effect:SetDragCoefficient(0, .02)

    local tick_time = TheSim:GetTickTime()
    local desired_pps = 14
    local per_tick = desired_pps * tick_time
    local num_to_emit = 0
    local sphere_emitter = CreateSphereEmitter(.65)

    EmitterManager:AddEmitter(inst, nil, function()
        num_to_emit = num_to_emit + per_tick
        while num_to_emit > 1 do
            emit_particle_fn(effect, sphere_emitter)
            num_to_emit = num_to_emit - 1
        end
    end)

    return inst
end

local function MakeBurstFx()
    local inst = CreateEntity()

    inst.entity:AddTransform()
    inst.entity:AddNetwork()

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")

    inst.entity:SetPristine()
    inst.persists = false

    if TheWorld.ismastersim then
        inst:DoTaskInTime(1.0, inst.Remove)
    end

    if TheNet:IsDedicated() then
        return inst
    elseif InitEnvelope ~= nil then
        InitEnvelope()
    end

    local effect = inst.entity:AddVFXEffect()
    effect:InitEmitters(1)

    local burst_lifetime = 0.75
    effect:SetRenderResources(0, SPARKLE_TEXTURE, ADD_SHADER)
    effect:SetRotationStatus(0, true)
    effect:SetUVFrameSize(0, .25, 1)
    effect:SetMaxNumParticles(0, 32)
    effect:SetMaxLifetime(0, burst_lifetime)
    effect:SetColourEnvelope(0, COLOUR_ENVELOPE_NAME)
    effect:SetScaleEnvelope(0, SCALE_ENVELOPE_NAME)
    effect:SetBlendMode(0, BLENDMODE.Additive)
    effect:EnableBloomPass(0, true)
    effect:SetSortOrder(0, 0)
    effect:SetSortOffset(0, 2)
    effect:SetDragCoefficient(0, .02)

    local tick_time = TheSim:GetTickTime()
    local remaining = 0.25
    local desired_pps = 56
    local per_tick = desired_pps * tick_time
    local num_to_emit = 0
    local sphere_emitter = CreateSphereEmitter(.65)

    EmitterManager:AddEmitter(inst, nil, function()
        if remaining <= 0 then
            return
        end
        remaining = remaining - tick_time
        num_to_emit = num_to_emit + per_tick
        while num_to_emit >= 1 do
            local px, py, pz = sphere_emitter()
            py = math.abs(py) * 0.6 + 0.15
            local vx = .012 * UnitRand()
            local vy = .04 + .025 * math.random()
            local vz = .012 * UnitRand()
            local lifetime = burst_lifetime * (.75 + UnitRand() * .25)
            local angle = math.random() * 360
            local ang_vel = (UnitRand() - .5) * 4
            local uv_offset = math.random(0, 3) * .25
            effect:AddRotatingParticleUV(
                0,
                lifetime,
                px, py, pz,
                vx, vy, vz,
                angle, ang_vel,
                uv_offset, 0
            )
            num_to_emit = num_to_emit - 1
        end
    end)

    return inst
end

return Prefab("yuna_meditate_fx", fn, assets),
    Prefab("yuna_blink_ready_fx", MakeBurstFx, assets)
