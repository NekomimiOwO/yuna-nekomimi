local Blink = {}
local DISTANCES = { 5.5, 4.5, 3.5, 2.5, 1.5 }

function Blink.FindLanding(inst, angle, can_land)
    local x, y, z = inst.Transform:GetWorldPosition()
    local direction = angle or inst.Transform:GetRotation()
    local rad = direction * DEGREES
    local dx, dz = math.cos(rad), -math.sin(rad)
    for _, distance in ipairs(DISTANCES) do
        local tx, tz = x + dx * distance, z + dz * distance
        if can_land(tx, tz, x, y, z) then
            return { x = x, y = y, z = z, tx = tx, tz = tz, direction = direction }
        end
    end
end

function Blink.Move(inst, landing, fallback_emitter)
    inst.Physics:Teleport(landing.tx, landing.y, landing.tz)
    inst.Transform:SetRotation(landing.direction)

    local trail = SpawnPrefab("yuna_blink_fx")
    if trail ~= nil then
        trail:DoBlink(landing.x, landing.y, landing.z, landing.tx - landing.x, landing.tz - landing.z)
    end
    local emitter = inst.SoundEmitter or fallback_emitter
    if emitter ~= nil then
        emitter:PlaySound("dontstarve/wilson/attack_whoosh")
    end
end

function Blink.EndImmunity(inst, owner)
    if owner.blink_iframe_task ~= nil then
        owner.blink_iframe_task:Cancel()
        owner.blink_iframe_task = nil
        if inst:IsValid() and inst.components.health ~= nil then
            inst.components.health:SetInvincible(owner.blink_was_invincible)
        end
        owner.blink_was_invincible = nil
    end
end

function Blink.GrantImmunity(inst, owner)
    local health = inst.components.health
    if health == nil then return end
    if owner.blink_iframe_task ~= nil then
        owner.blink_iframe_task:Cancel()
    else
        -- Save the component flag. IsInvincible() also includes temporary
        -- state tags that should never be restored as a permanent flag.
        owner.blink_was_invincible = health.invincible == true
    end
    health:SetInvincible(true)
    owner.blink_iframe_task = inst:DoTaskInTime(.4, function(entity)
        Blink.EndImmunity(entity, owner)
    end)
end

return Blink
