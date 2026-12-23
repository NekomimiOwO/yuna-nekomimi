local Bond = require("yuna_catcoon_bond")
local BANK = "yuna_catcoon_soul"
local FRAGMENT = "yuna_catcoon_fragment"
local ATLAS = "images/inventoryimages/" .. FRAGMENT .. ".xml"
local ANIM = Asset("ANIM", "anim/" .. BANK .. ".zip")

-- A saved record for a companion whose stump was destroyed or never existed.
local function LostSoul()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst:AddTag("CLASSIFIED")
    inst:AddTag("NOCLICK")
    inst:AddTag("FX")
    inst.OnSave = function(soul, data)
        data.bond = soul._yuna_bond
        data.spirit = soul._yuna_house
    end
    inst.OnLoad = function(soul, data)
        if data then
            soul._yuna_house = data.spirit
            Bond.Restore(soul, data.bond)
        end
    end
    inst:ListenForEvent("onremove", Bond.Forget)
    return inst
end

local function MakeSpiritFX(animation, opacity, scale)
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    inst:AddTag("FX")
    inst:AddTag("NOCLICK")
    inst.AnimState:SetBank(BANK)
    inst.AnimState:SetBuild(BANK)
    inst.AnimState:PlayAnimation(animation, true)
    inst.AnimState:SetMultColour(1, 1, 1, opacity)
    inst.Transform:SetScale(scale, scale, scale)
    inst.entity:SetPristine()
    if TheWorld.ismastersim then
        inst.persists = false
    end
    return inst
end

local function FadeSpirit(inst, duration)
    inst:AddComponent("fader")
    inst.components.fader:Fade(.88, 0, duration, function(alpha, fx)
        fx.AnimState:SetMultColour(1, 1, 1, alpha)
    end, inst.Remove)
end

local function DeathSpirit()
    local inst = MakeSpiritFX("spirit_float", .88, 1.08)
    if TheWorld.ismastersim then inst.FadeOut = FadeSpirit end
    return inst
end

local function RestingSpirit()
    return MakeSpiritFX("spirit_rest", .76, 1.62)
end

local function SoulFragment()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddNetwork()
    MakeInventoryPhysics(inst)
    inst.AnimState:SetBank(BANK)
    inst.AnimState:SetBuild(BANK)
    inst.AnimState:PlayAnimation("fragment_idle")
    MakeInventoryFloatable(inst, "small", .08, .68)
    inst.entity:SetPristine()
    if not TheWorld.ismastersim then return inst end
    inst:AddComponent("inspectable")
    inst:AddComponent("inventoryitem")
    inst.components.inventoryitem.atlasname = ATLAS
    return inst
end

return Prefab("yuna_catcoon_lost_soul", LostSoul),
    Prefab("yuna_catcoon_spirit_fx", DeathSpirit, { ANIM }),
    Prefab("yuna_catcoon_spirit_rest", RestingSpirit, { ANIM }),
    Prefab(FRAGMENT, SoulFragment, {
        ANIM, Asset("ATLAS", ATLAS), Asset("IMAGE", "images/inventoryimages/" .. FRAGMENT .. ".tex"),
    })
