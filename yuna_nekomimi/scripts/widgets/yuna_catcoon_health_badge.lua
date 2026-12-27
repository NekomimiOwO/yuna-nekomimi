local Badge = require "widgets/badge"
local Image = require "widgets/image"

local CATCOON_HEALTH_TINT = { 214 / 255, 76 / 255, 76 / 255, 1 }

local function ResolveCatcoonIcon()
    if GetInventoryItemAtlas ~= nil then
        local tex = "coontail.tex"
        local atlas = GetInventoryItemAtlas(tex, true)
        if atlas ~= nil then
            return atlas, tex
        end
    end
    return "images/inventoryimages/yuna_catcoon_collar.xml", "yuna_catcoon_collar.tex"
end

local YunaCatcoonHealthBadge = Class(Badge, function(self, owner)
    Badge._ctor(self, nil, owner, CATCOON_HEALTH_TINT, nil, false, nil, true)

    local atlas, tex = ResolveCatcoonIcon()
    if atlas ~= nil then
        self.catcoon_icon = self.underNumber:AddChild(Image(atlas, tex))
        self.catcoon_icon:SetScale(0.55, 0.55, 1)
        self.catcoon_icon:SetTint(1, 0.96, 0.92, 0.88)
        self.catcoon_icon:SetClickable(false)
    end

    self.last_hp = nil
    self.hidden_by_hud = false

    self.inst:ListenForEvent("yuna_catcoon_hpdirty", function()
        self:RefreshCatcoonHealth()
    end, owner)

    self:RefreshCatcoonHealth()
end)

function YunaCatcoonHealthBadge:SetHUDHidden(hidden)
    self.hidden_by_hud = hidden == true
    self:RefreshCatcoonHealth()
end

function YunaCatcoonHealthBadge:RefreshCatcoonHealth()
    if self.owner == nil or not self.owner:IsValid() then return end
    local cur = self.owner._yuna_catcoon_hp ~= nil and self.owner._yuna_catcoon_hp:value() or 0
    local max = self.owner._yuna_catcoon_maxhp ~= nil and self.owner._yuna_catcoon_maxhp:value() or 0

    if self.hidden_by_hud or max <= 0 then
        self:Hide()
        if self.StopWarning ~= nil then
            self:StopWarning()
        end
        self.last_hp = nil
        return
    end

    self:Show()
    local percent = math.clamp(cur / max, 0, 1)
    Badge.SetPercent(self, percent, max)
    self.num:SetString(tostring(cur))

    if self.last_hp ~= nil then
        if cur < self.last_hp then
            self:PulseRed()
        elseif cur > self.last_hp then
            self:PulseGreen()
        end
    end
    self.last_hp = cur

    if percent <= 0.25 then
        if self.StartWarning ~= nil then
            self:StartWarning()
        elseif not self.warningstarted then
            self.warningstarted = true
            self:PulseRed()
        end
    elseif self.StopWarning ~= nil then
        self:StopWarning()
    end
end

return YunaCatcoonHealthBadge
