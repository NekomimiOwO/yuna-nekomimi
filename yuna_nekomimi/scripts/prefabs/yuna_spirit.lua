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

return Prefab("yuna_spirit", fn, assets)
