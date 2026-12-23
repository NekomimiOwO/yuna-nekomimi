local Blink = {}
local DISTANCES = { 5.5, 4.5, 3.5, 2.5, 1.5 }
local FACING_TIME = .2

local function StopFacing(player)
    if player._yuna_blink_face_update ~= nil then
        player.components.updatelooper:RemovePostUpdateFn(player._yuna_blink_face_update)
        player._yuna_blink_face_update = nil
    end
end

local function FaceArrival(player)
    if player ~= ThePlayer or player:HasTag("playerghost") then return end
    local angle = player._yuna_blink_angle:value() / 10
    local expires = GetTime() + FACING_TIME
    StopFacing(player)
    if not TheWorld.ismastersim then
        local locomotor = player.components.locomotor
        if locomotor ~= nil and locomotor:HasDestination() then
            locomotor:Stop()
            locomotor:Clear()
        end
        local controller = player.components.playercontroller
        if controller ~= nil then controller:RemoteStopWalking() end
    end
    player.Transform:SetRotation(angle)
    local loop = player.components.updatelooper or player:AddComponent("updatelooper")
    player._yuna_blink_face_update = function(inst)
        if inst ~= ThePlayer or inst:HasTag("playerghost") or GetTime() >= expires then
            StopFacing(inst)
        else
            -- Apply after client locomotion and the network transform update.
            inst.Transform:SetRotation(angle)
        end
    end
    loop:AddPostUpdateFn(player._yuna_blink_face_update)
end

function Blink.AttachFacing(player)
    player._yuna_blink_angle = net_ushortint(player.GUID, "yuna.blink_angle", "yunablinkangledirty")
    if not TheNet:IsDedicated() then
        player:ListenForEvent("yunablinkangledirty", FaceArrival)
        player:ListenForEvent("playerdeactivated", StopFacing)
        player:ListenForEvent("attacked", StopFacing)
    end
end

function Blink.SendArrivalFacing(player, direction)
    -- Mark every blink dirty, even when the player repeats the same angle.
    player._yuna_blink_angle:set_local(65535)
    player._yuna_blink_angle:set(math.floor(direction % 360 * 10 + .5) % 3600)
    if player == ThePlayer then FaceArrival(player) end
end

local function IsOldPosition(controller, x, z, platform)
    local blink = controller._yuna_blink_walk
    if blink == nil or x == nil or z == nil then return false end
    if GetTime() >= blink.expires then
        controller._yuna_blink_walk = nil
        return false
    end
    if platform ~= nil then
        if not platform:IsValid() then return false end
        local wx, _, wz = platform.entity:LocalToWorldSpace(x, 0, z)
        if wx == nil or wz == nil then return false end
        x, z = wx, wz
    end
    -- A prediction on the departure side of the midpoint still belongs to
    -- the pre-blink walk. New points around the landing remain usable.
    local dx, dz = blink.tx - blink.x, blink.tz - blink.z
    return (x - blink.x) * dx + (z - blink.z) * dz < (dx * dx + dz * dz) * .5
end

function Blink.ResetWalking(controller, landing)
    controller:OnRemoteStopWalking()
    controller._yuna_blink_walk = {
        x = landing.x, z = landing.z, tx = landing.tx, tz = landing.tz,
        expires = GetTime() + FACING_TIME,
    }
    if controller._yuna_blink_walk_filter then return end
    controller._yuna_blink_walk_filter = true
    local predict_walk = controller.OnRemotePredictWalking
    function controller:OnRemotePredictWalking(x, z, direct, start, platform, ...)
        if not IsOldPosition(self, x, z, platform) then
            return predict_walk(self, x, z, direct, start, platform, ...)
        end
    end
    local drag_walk = controller.OnRemoteDragWalking
    function controller:OnRemoteDragWalking(x, z, ...)
        if not IsOldPosition(self, x, z) then
            return drag_walk(self, x, z, ...)
        end
    end
end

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
    inst.Transform:SetRotation(landing.direction)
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
