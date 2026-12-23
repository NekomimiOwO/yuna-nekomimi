local Home = require("yuna_catcoon_home")

local assets = {
    Asset("ANIM", "anim/catcoon_den.zip"),
    Asset("ATLAS", "images/inventoryimages/yuna_catcoon_kit.xml"),
    Asset("IMAGE", "images/inventoryimages/yuna_catcoon_kit.tex"),
}

local function Dismantle(inst)
    inst.components.lootdropper:DropLoot()
    local fx = SpawnPrefab("collapse_small")
    fx.Transform:SetPosition(inst.Transform:GetWorldPosition())
    fx:SetMaterial("wood")
    inst:Remove()
end

local function MakeStump(kit)
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    MakeSmallObstaclePhysics(inst, .5)
    inst:AddTag("structure")
    inst.AnimState:SetBank("catcoon_den")
    inst.AnimState:SetBuild("catcoon_den")
    inst.AnimState:PlayAnimation("dead", true)
    if kit then
        inst.AnimState:SetMultColour(1, .83, .57, 1)
    end
    MakeSnowCoveredPristine(inst)
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then return inst end

    -- Both shells are inert. Neither has a childspawner or regrowth timer.
    inst:AddComponent("inspectable")
    inst:AddComponent("lootdropper")
    inst.components.lootdropper:SetLoot(kit and { "boards", "boards", "rope" } or { "log", "log" })
    inst:AddComponent("workable")
    inst.components.workable:SetWorkAction(ACTIONS.HAMMER)
    inst.components.workable:SetWorkLeft(4)
    inst.components.workable:SetOnFinishCallback(Dismantle)
    MakeSnowCovered(inst)
    if kit then
        inst:ListenForEvent("onbuilt", function(item, data)
            item._builderid = data.builder.userid
        end)
        inst:ListenForEvent("onremove", Home.Cancel)
        inst.OnSave = function(item, data) data.builderid = item._builderid end
        inst.OnLoad = function(item, data) item._builderid = data and data.builderid end
    else
        inst.OnSave = function(item, data) data.yuna_origin_owner = item._yuna_origin_owner end
        inst.OnLoad = function(item, data) item._yuna_origin_owner = data and data.yuna_origin_owner end
    end
    return inst
end

return Prefab("yuna_catcoon_kit", function() return MakeStump(true) end, assets,
        { "catcoonden", "yuna_abandoned_stump", "boards", "rope", "collapse_small" }),
    Prefab("yuna_abandoned_stump", function() return MakeStump(false) end, assets,
        { "log", "collapse_small" }),
    MakePlacer("yuna_catcoon_kit_placer", "catcoon_den", "catcoon_den", "dead")
