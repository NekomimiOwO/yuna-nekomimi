local clothing_slots = { "legs", "body", "feet", "hand" }

local function ApplyBareArms(anim, clothing_names)
    if clothing_names == nil then return end
    local supplied, base, hidden = {}, {}, {}
    for _, slot in ipairs(clothing_slots) do
        local item = CLOTHING[clothing_names[slot]]
        if item ~= nil then
            for _, symbol in ipairs(item.symbol_overrides or {}) do
                supplied[symbol] = true
            end
            local by_character = item.symbol_overrides_by_character
            for symbol in pairs(by_character and (by_character.yuna or by_character.default) or {}) do
                supplied[symbol] = true
            end
            for _, symbol in ipairs(item.base_fallbacks or {}) do
                base[symbol] = true
            end
            for _, symbol in ipairs(item.symbol_hides or {}) do
                hidden[symbol] = true
            end
        end
    end

    local function HasClothingSymbol(symbol)
        return supplied[symbol] and not base[symbol]
            and not ModManager:IsModCharacterClothingSymbolExcluded("yuna", symbol)
    end

    if not HasClothingSymbol("arm_lower") then
        anim:OverrideSymbol("arm_lower", "yuna", "yuna_bare_arm_lower")
    end
    if HasClothingSymbol("arm_upper") or hidden.arm_upper then
        if not HasClothingSymbol("arm_upper_skin") then
            anim:OverrideSymbol("arm_upper_skin", "yuna", "yuna_bare_arm_upper_skin")
        end
    elseif not HasClothingSymbol("arm_upper_skin") then
        anim:OverrideSymbol("arm_upper", "yuna", "yuna_bare_arm_upper")
    else
        anim:HideSymbol("arm_upper")
    end
    if not HasClothingSymbol("arm_lower_cuff") then
        anim:HideSymbol("arm_lower_cuff")
    end
end

return function()
    require("components/skinner")
    local SetBaseSkinsOnAnim = SetSkinsOnAnim
    SetSkinsOnAnim = function(anim, prefab, base_skin, clothing_names, monkey_curse, skintype, default_build)
        local apply = prefab == "yuna" and table.contains(SKIN_TYPES_THAT_RECEIVE_CLOTHING, skintype or "normal_skin")
        if apply then
            anim:ShowSymbol("arm_upper")
            anim:ShowSymbol("arm_lower_cuff")
        end
        SetBaseSkinsOnAnim(anim, prefab, base_skin, clothing_names, monkey_curse, skintype, default_build)
        if apply then
            -- Only the end-on feral poses have these two layers. Workshop
            -- outfits still use their own native torso frames (0 and 6).
            if clothing_names ~= nil and CLOTHING[clothing_names.body] ~= nil then
                anim:Hide("yuna_feral_torso")
                anim:Show("yuna_feral_shirt")
                ApplyBareArms(anim, clothing_names)
            else
                anim:Hide("yuna_feral_shirt")
                anim:Show("yuna_feral_torso")
            end
        end
    end
end
