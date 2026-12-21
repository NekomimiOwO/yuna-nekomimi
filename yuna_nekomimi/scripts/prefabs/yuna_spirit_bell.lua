local assets = {
    Asset("ANIM", "anim/yuna_spirit_bell.zip"),
    Asset("ATLAS", "images/inventoryimages/yuna_spirit_bell.xml"),
    Asset("IMAGE", "images/inventoryimages/yuna_spirit_bell.tex"),
}

local function UpdateArt(inst, data)
    local charged = data.percent > 0
    inst.AnimState:PlayAnimation(charged and "charged" or "idle")
    inst.components.inventoryitem:ChangeImageName(charged and "yuna_spirit_bell_charged" or "yuna_spirit_bell")
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    MakeInventoryPhysics(inst)
    inst.AnimState:SetBank("yuna_spirit_bell")
    inst.AnimState:SetBuild("yuna_spirit_bell")
    inst.AnimState:PlayAnimation("idle")
    MakeInventoryFloatable(inst, "small", .05, .8)

    inst.entity:SetPristine()
    if not TheWorld.ismastersim then return inst end

    inst:AddComponent("inspectable")
    inst:AddComponent("inventoryitem")
    inst.components.inventoryitem.atlasname = "images/inventoryimages/yuna_spirit_bell.xml"
    inst.components.inventoryitem.keepondeath = true
    -- Backpacks are dropped by DST, so this item uses the player's own slots.
    inst.components.inventoryitem.canonlygoinpocket = true

    inst:AddComponent("equippable")
    inst.components.equippable.equipslot = EQUIPSLOTS.YUNA_SPIRIT_BELL
    inst.components.equippable.restrictedtag = "yuna"

    inst:AddComponent("finiteuses")
    inst.components.finiteuses:SetMaxUses(1)
    inst.components.finiteuses:SetDoesNotStartFull(true)
    inst:ListenForEvent("percentusedchange", UpdateArt)
    inst.components.finiteuses:SetUses(0)

    MakeHauntableLaunch(inst)
    return inst
end

return Prefab("yuna_spirit_bell", fn, assets)
