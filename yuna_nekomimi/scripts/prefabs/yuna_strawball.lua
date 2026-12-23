local Fetch = require("yuna_fetch")

local assets = {
    Asset("ANIM", "anim/yuna_strawball.zip"),
    Asset("ATLAS", "images/inventoryimages/yuna_strawball.xml"),
    Asset("IMAGE", "images/inventoryimages/yuna_strawball.tex"),
}

local function OnSave(inst, data)
    local landing = inst._yuna_landing
    if landing ~= nil then data.landing_x, data.landing_z = landing.x, landing.z end
end

local function OnLoad(inst, data)
    if data ~= nil and data.landing_x ~= nil and data.landing_z ~= nil then
        inst.Physics:Teleport(data.landing_x, 0, data.landing_z)
    end
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    MakeInventoryPhysics(inst)
    inst.AnimState:SetBank("yuna_strawball")
    inst.AnimState:SetBuild("yuna_strawball")
    inst.AnimState:PlayAnimation("idle")
    MakeInventoryFloatable(inst, "small", .07, .68)

    inst:AddTag("projectile")
    inst:AddTag("complexprojectile")
    inst:AddTag("special_action_toss")
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then return inst end

    inst:AddComponent("inspectable")
    inst:AddComponent("inventoryitem")
    inst.components.inventoryitem.atlasname = "images/inventoryimages/yuna_strawball.xml"
    inst.components.inventoryitem:SetOnPickupFn(Fetch.Stop)

    inst:AddComponent("equippable")
    inst.components.equippable.equipslot = EQUIPSLOTS.HANDS
    inst.components.equippable.restrictedtag = "yuna"
    inst.components.equippable:SetOnEquip(Fetch.Equip)
    inst.components.equippable:SetOnUnequip(Fetch.Unequip)

    inst:AddComponent("complexprojectile")
    inst.components.complexprojectile.usehigharc = false
    inst.components.complexprojectile:SetHorizontalSpeed(13)
    inst.components.complexprojectile:SetGravity(-27)
    inst.components.complexprojectile:SetOnHit(Fetch.Land)

    inst:AddComponent("cattoy")
    inst.components.cattoy:SetOnPlay(Fetch.OnPlay)
    inst.OnSave = OnSave
    inst.OnLoad = OnLoad
    inst:ListenForEvent("onremove", Fetch.Stop)
    return inst
end

local function carry()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddFollower()
    inst.entity:AddNetwork()
    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst:AddTag("notarget")
    inst.AnimState:SetBank("yuna_strawball")
    inst.AnimState:SetBuild("yuna_strawball")
    inst.AnimState:PlayAnimation("idle")
    inst.AnimState:SetFinalOffset(1)
    inst.entity:SetPristine()
    if TheWorld.ismastersim then inst.persists = false end
    return inst
end

return Prefab("yuna_strawball", fn, assets),
    Prefab("yuna_strawball_carry", carry, assets)
