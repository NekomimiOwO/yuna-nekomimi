local assets =
{
    Asset("ANIM", "anim/yuna.zip"),
    Asset("ANIM", "anim/ghost_yuna_build.zip"),
    Asset("IMAGE", "bigportraits/yuna_none.tex"),
    Asset("ATLAS", "bigportraits/yuna_none.xml"),
}

local skins =
{
    normal_skin = "yuna",
    ghost_skin = "ghost_yuna_build",
}

return CreatePrefabSkin("yuna_none",
{
    base_prefab = "yuna",
    type = "base",
    assets = assets,
    skins = skins,
    skin_tags = {"YUNA", "CHARACTER", "BASE"},
    build_name_override = "yuna",
    rarity = "Character",
})
