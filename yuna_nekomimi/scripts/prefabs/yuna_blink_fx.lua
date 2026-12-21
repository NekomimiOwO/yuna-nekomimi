-- One short-lived network entity. The clients draw both strands locally.
local MIST = "fx/smoke.tex"
local STAR = "fx/sparkle.tex"
local SHADER = "shaders/vfx_particle.ksh"
local assets = {
    Asset("IMAGE", MIST),
    Asset("IMAGE", STAR),
    Asset("SHADER", SHADER),
}

local function InitEnvelopes()
    EnvelopeManager:AddColourEnvelope("yuna_blink_mist", {
        { 0,   { .57, .91, 1,   .60 } },
        { .36, { .43, .66, .96, .42 } },
        { 1,   { .32, .19, .56, 0   } },
    })
    EnvelopeManager:AddVector2Envelope("yuna_blink_width", {
        { 0,   { .30, .30 } },
        { .32, { .46, .46 } },
        { 1,   { .13, .13 } },
    })
    EnvelopeManager:AddColourEnvelope("yuna_blink_star", {
        { 0,   { .91, 1,   1,   .94 } },
        { .45, { .63, .89, 1,   .73 } },
        { 1,   { .66, .47, .98, 0   } },
    })
    EnvelopeManager:AddVector2Envelope("yuna_blink_glint", {
        { 0,   { .13, .13 } },
        { .24, { .33, .33 } },
        { 1,   { .03, .03 } },
    })
    InitEnvelopes = nil
end

local function AddTrail(inst)
    if InitEnvelopes ~= nil then InitEnvelopes() end
    local fx = inst.entity:AddVFXEffect()
    fx:InitEmitters(2)
    for i = 0, 1 do
        fx:SetRenderResources(i, i == 0 and MIST or STAR, SHADER)
        fx:SetUVFrameSize(i, .25, 1)
        fx:SetMaxNumParticles(i, i == 0 and 64 or 24)
        fx:SetMaxLifetime(i, .4)
        fx:SetColourEnvelope(i, i == 0 and "yuna_blink_mist" or "yuna_blink_star")
        fx:SetScaleEnvelope(i, i == 0 and "yuna_blink_width" or "yuna_blink_glint")
        fx:SetBlendMode(i, BLENDMODE.Premultiplied)
        fx:SetSortOrder(i, 0)
        fx:SetSortOffset(i, i + 1)
    end

    -- Trace the actual displacement, including shorter blinks at shorelines.
    -- The first tick already links the two positions. The tail dissolves first.
    local emitted = false
    EmitterManager:AddEmitter(inst, nil, function()
        if emitted then return end
        local dx, dz = inst._dx:value(), inst._dz:value()
        local length = math.sqrt(dx * dx + dz * dz)
        if length < .01 then return end
        emitted = true
        local ux, uz = dx / length, dz / length
        local steps = math.ceil(length * 5)
        for i = 0, steps do
            local t = i / steps
            local arc = math.sin(math.pi * t)
            local turn = 2 * math.pi * t
            local width = .24 * arc
            local side = width * math.cos(turn)
            local rise = width * math.sin(turn)
            local height = .34 + .32 * arc
            local drift = .035 * (1 - t)
            for sign = -1, 1, 2 do
                fx:AddParticleUV(0, .13 + .16 * t,
                    dx * t - sign * uz * side, height + sign * rise, dz * t + sign * ux * side,
                    ux * drift, .012, uz * drift, ((i + sign + 1) % 4) * .25, 0)
            end
            if i % 4 == 0 then
                fx:AddParticleUV(1, .22 + .13 * t, dx * t, height + rise, dz * t,
                    ux * drift, .024, uz * drift, (i / 4 % 4) * .25, 0)
            end
        end
        -- A small fan of sparks opens at the exit, without tinting the host.
        for i = 0, 7 do
            local a = i * math.pi / 4
            fx:AddParticleUV(1, .36, dx, .38, dz,
                .068 * math.cos(a), .028 + .017 * (i % 3), .068 * math.sin(a),
                (i % 4) * .25, 0)
        end
    end)
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddNetwork()
    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst._dx = net_float(inst.GUID, "yuna_blink.dx")
    inst._dz = net_float(inst.GUID, "yuna_blink.dz")
    inst.entity:SetPristine()
    inst.persists = false
    if not TheNet:IsDedicated() then AddTrail(inst) end
    if TheWorld.ismastersim then
        inst.DoBlink = function(self, x, y, z, dx, dz)
            self.Transform:SetPosition(x, y, z)
            self._dx:set(dx)
            self._dz:set(dz)
        end
        inst:DoTaskInTime(.65, inst.Remove)
    end
    return inst
end

return Prefab("yuna_blink_fx", fn, assets)
