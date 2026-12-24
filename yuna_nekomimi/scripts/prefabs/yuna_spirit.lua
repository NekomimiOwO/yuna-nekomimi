-- This entity represents a living player's projection. It never owns inventory.
local assets = {
    Asset("ANIM", "anim/player_ghost_withhat.zip"),
    Asset("ANIM", "anim/ghost_yuna_build.zip"),
}

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    inst.entity:SetCanSleep(false)
    MakeGhostPhysics(inst, 1, .25)
    inst.Physics:SetCollisionMask(TheWorld:CanFlyingCrossBarriers() and COLLISION.GROUND or COLLISION.WORLD)
    inst.Transform:SetFourFaced()
    inst.Transform:SetScale(.82, .82, .82)
    inst.AnimState:SetBank("ghost")
    inst.AnimState:SetBuild("ghost_yuna_build")
    inst.AnimState:SetLightOverride(TUNING.GHOST_LIGHT_OVERRIDE)
    inst.AnimState:SetMultColour(.86, .95, 1, .83)
    inst.AnimState:PlayAnimation("appear")
    inst.AnimState:PushAnimation("idle", true)
    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst:AddTag("notarget")
    inst:AddTag("flying")
    inst:AddTag("ignorewalkableplatformdrowning")
    inst.entity:SetPristine()

    if TheWorld.ismastersim then
        inst.persists = false
        inst.Dissipate = function(self)
            if self._dissipating then
                return
            end
            self._dissipating = true
            self.Physics:Stop()
            self.AnimState:PlayAnimation("dissipate")
            self:ListenForEvent("animover", self.Remove)
            self:DoTaskInTime(1, self.Remove)
        end
    end
    return inst
end

-- Overhead marker for other clients and the pilot. Parenting lets it follow
-- flight and Blink without a position update task.
local function possession_marker()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()

    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst:AddTag("notarget")
    inst.Transform:SetScale(.32, .32, .32)
    inst.AnimState:SetBank("ghost")
    inst.AnimState:SetBuild("ghost_yuna_build")
    inst.AnimState:SetLightOverride(.42)
    inst.AnimState:SetMultColour(.68, .94, .98, .86)
    inst.AnimState:SetFinalOffset(1)
    inst.AnimState:PlayAnimation("idle", true)
    inst.entity:SetPristine()

    if TheWorld.ismastersim then
        inst.persists = false
        inst.AttachToHost = function(self, host)
            if host == nil or not host:IsValid() then return end
            local _, top
            if host.AnimState ~= nil then
                _, top = host.AnimState:GetVisualBB()
            end
            -- AnimState bounds use a screen axis with negative Y above the feet.
            local y = math.clamp(-(top or 0), .68, 6) + .24
            self.entity:SetParent(host.entity)
            self.Transform:SetPosition(0, y, 0)
        end
    end
    return inst
end

return Prefab("yuna_spirit", fn, assets),
    Prefab("yuna_possession_marker", possession_marker, assets)
