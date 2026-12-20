local Badge = require "widgets/badge"
local UIAnim = require "widgets/uianim"
local Image = require "widgets/image"

local STAMINA_TINT = { 235 / 255, 185 / 255, 45 / 255, 1 }

local RATE_ANIMS = {
    [0] = "neutral",
    [1] = "arrow_loop_increase",
    [2] = "arrow_loop_decrease",
    [3] = "arrow_loop_decrease_more",
    [4] = "arrow_loop_decrease_most",
    [5] = "arrow_loop_increase_more",
}

local function ResolveStaminaIcon()
    if GetInventoryItemAtlas == nil then
        return nil, nil
    end
    local tex = "coontail.tex"
    local atlas = GetInventoryItemAtlas(tex, true)
    if atlas == nil then
        tex = "feather_canary.tex"
        atlas = GetInventoryItemAtlas(tex, true)
    end
    if atlas ~= nil then
        return atlas, tex
    end
    return nil, nil
end

local YunaStaminaBadge = Class(Badge, function(self, owner)
    Badge._ctor(self, nil, owner, STAMINA_TINT, nil, false, nil, true)

    local atlas, tex = ResolveStaminaIcon()
    if atlas ~= nil then
        self.stamina_icon = self.underNumber:AddChild(Image(atlas, tex))
        self.stamina_icon:SetScale(0.55, 0.55, 1)
        self.stamina_icon:SetTint(1, 0.96, 0.85, 0.88)
        self.stamina_icon:SetClickable(false)
    end

    self.stamina_arrow = self.underNumber:AddChild(UIAnim())
    self.stamina_arrow:GetAnimState():SetBank("sanity_arrow")
    self.stamina_arrow:GetAnimState():SetBuild("sanity_arrow")
    self.stamina_arrow:GetAnimState():PlayAnimation("neutral")
    self.stamina_arrow:GetAnimState():AnimateWhilePaused(false)
    self.stamina_arrow:SetClickable(false)
    self.arrowdir = "neutral"

    self.inst:ListenForEvent("yuna_staminadirty", function()
        self:RefreshStamina()
    end, owner)

    self:RefreshStamina()
    self:StartUpdating()
end)

function YunaStaminaBadge:RefreshStamina()
    local max_stamina = TUNING.YUNA_MAX_STAMINA or 100
    if max_stamina <= 0 then
        max_stamina = 100
    end
    local raw = self.owner._yuna_stamina ~= nil and self.owner._yuna_stamina:value() or (max_stamina * 10)
    local val = raw * 0.1
    local percent = math.clamp(val / max_stamina, 0, 1)

    Badge.SetPercent(self, percent, max_stamina)
    self.num:SetString(tostring(math.floor(val + 0.5)))

    local rate = self.owner._yuna_stamina_rate ~= nil and self.owner._yuna_stamina_rate:value() or 0
    local anim = RATE_ANIMS[rate] or "neutral"
    if self.arrowdir ~= anim then
        self.arrowdir = anim
        self.stamina_arrow:GetAnimState():PlayAnimation(anim, true)
    end

    if percent <= 0.2 and rate >= 2 then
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

function YunaStaminaBadge:OnUpdate(dt)
    if TheNet:IsServerPaused() then
        return
    end
    self:RefreshStamina()
end

return YunaStaminaBadge
