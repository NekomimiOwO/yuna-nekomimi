local NAME = "yuna_catcoon_guide"
local ATLAS = "images/inventoryimages/" .. NAME .. ".xml"
local assets = {
    Asset("ATLAS", ATLAS),
    Asset("IMAGE", "images/inventoryimages/" .. NAME .. ".tex"),
    Asset("ANIM", "anim/" .. NAME .. ".zip"),
}

local function Item()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.Transform:SetScale(1.85, 1.85, 1.85)
    inst.entity:AddAnimState()
    inst.AnimState:SetBank(NAME)
    inst.AnimState:SetBuild(NAME)
    inst.AnimState:PlayAnimation("idle")
    inst.entity:AddNetwork()
    MakeInventoryPhysics(inst)
    MakeInventoryFloatable(inst, "small", .08, .7)
    inst:AddTag(NAME)
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then return inst end
    inst:AddComponent("inspectable")
    inst:AddComponent("inventoryitem")
    inst.components.inventoryitem.atlasname = ATLAS
    return inst
end

return Prefab(NAME, Item, assets)
