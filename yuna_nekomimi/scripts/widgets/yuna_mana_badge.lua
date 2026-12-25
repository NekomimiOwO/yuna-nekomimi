local L = require("yuna_strings")
local Badge = require "widgets/badge"
local UIAnim = require "widgets/uianim"
local Image = require "widgets/image"
local Text = require "widgets/text"
local Bell = require "yuna_bell"

local MANA_TINT = { 72 / 255, 168 / 255, 255 / 255, 1 }

local RATE_ANIMS = {
    [0] = "neutral",
    [1] = "arrow_loop_increase",
    [2] = "arrow_loop_decrease",
    [3] = "arrow_loop_decrease_more",
    [4] = "arrow_loop_decrease_most",
    [5] = "arrow_loop_increase_more",
}

local function ResolveManaIcon()
    if GetInventoryItemAtlas == nil then
        return nil, nil
    end
    local tex = "ghostflower.tex"
    local atlas = GetInventoryItemAtlas(tex, true)
    if atlas == nil then
        tex = "bluegem.tex"
        atlas = GetInventoryItemAtlas(tex, true)
    end
    if atlas ~= nil then
        return atlas, tex
    end
    return nil, nil
end

local YunaManaBadge = Class(Badge, function(self, owner)
    Badge._ctor(self, nil, owner, MANA_TINT, nil, false, nil, true)

    -- Keep the icon inside underNumber so it stays visible above the liquid fill and below the number.
    local atlas, tex = ResolveManaIcon()
    if atlas ~= nil then
        self.mana_icon = self.underNumber:AddChild(Image(atlas, tex))
        self.mana_icon:SetScale(0.55, 0.55, 1)
        self.mana_icon:SetTint(0.9, 0.96, 1, 0.85)
        self.mana_icon:SetClickable(false)
    end

    self.mana_arrow = self.underNumber:AddChild(UIAnim())
    self.mana_arrow:GetAnimState():SetBank("sanity_arrow")
    self.mana_arrow:GetAnimState():SetBuild("sanity_arrow")
    self.mana_arrow:GetAnimState():PlayAnimation("neutral")
    self.mana_arrow:GetAnimState():AnimateWhilePaused(false)
    self.mana_arrow:SetClickable(false)
    self.arrowdir = "neutral"

    self.exhaustion = self:AddChild(Text(UIFONT, 20, ""))
    self.exhaustion:SetPosition(-82, 0)
    self.exhaustion:SetClickable(false)
    self.inst:ListenForEvent("yuna_manadirty", function()
        self:RefreshMana()
    end, owner)

    self:RefreshMana()
    self:StartUpdating()
end)

-- Use the native inverted meter behind the numbers and arrows. This layer
-- stays separate from permanent health and sanity penalties.
local function AddFrozenMeter(badge)
    if badge == nil or badge.underNumber == nil then return nil end
    local overlay = badge.underNumber:AddChild(UIAnim())
    overlay:SetScale(1, -1, 1)
    overlay:SetClickable(false)
    overlay:MoveToBack()
    local anim = overlay:GetAnimState()
    anim:SetBank("status_meter")
    anim:SetBuild("status_meter")
    anim:PlayAnimation("anim")
    anim:AnimateWhilePaused(false)
    anim:SetMultColour(.32, .64, .88, .72)
    overlay:Hide()
    return overlay
end

local function UpdateFrozenMeter(overlay, stat, seconds, kind)
    if overlay == nil then return end
    if seconds == 0 or stat == nil then
        overlay:Hide()
        return
    end
    local base = stat:Max()
    if base <= 0 then return end
    overlay:GetAnimState():SetPercent("anim", Bell.Ceiling(base, seconds, kind) / base)
    overlay:Show()
end

function YunaManaBadge:AttachFrozenMeters(heart, stomach, brain)
    self.frozen_health = AddFrozenMeter(heart)
    self.frozen_hunger = AddFrozenMeter(stomach)
    self.frozen_sanity = AddFrozenMeter(brain)
    self.last_seconds = nil
    self:RefreshMana()
end

function YunaManaBadge:RefreshMana()
    if self.owner == nil or not self.owner:IsValid() then return end
    local seconds = self.owner._yuna_exhaustion ~= nil and self.owner._yuna_exhaustion:value() or 0
    if self.last_seconds ~= seconds then
        self.last_seconds = seconds
        local replica = self.owner.replica
        if replica ~= nil and (self.frozen_health ~= nil or self.frozen_hunger ~= nil or self.frozen_sanity ~= nil) then
            UpdateFrozenMeter(self.frozen_health, replica.health, seconds)
            UpdateFrozenMeter(self.frozen_hunger, replica.hunger, seconds, true)
            UpdateFrozenMeter(self.frozen_sanity, replica.sanity, seconds, "sanity")
        end
        self.exhaustion:SetString(seconds > 0 and (L.exhaustion .. Bell.Time(seconds)) or "")
    end
    local max_mana = TUNING.YUNA_MAX_MANA or 100
    if max_mana <= 0 then
        max_mana = 100
    end
    local raw = self.owner._yuna_mana ~= nil and self.owner._yuna_mana:value() or (max_mana * 10)
    local val = raw * 0.1
    local percent = math.clamp(val / max_mana, 0, 1)

    Badge.SetPercent(self, percent, max_mana)
    self.num:SetString(tostring(math.floor(val + 0.5)))

    local rate = self.owner._yuna_mana_rate ~= nil and self.owner._yuna_mana_rate:value() or 0
    local anim = RATE_ANIMS[rate] or "neutral"
    if self.arrowdir ~= anim then
        self.arrowdir = anim
        self.mana_arrow:GetAnimState():PlayAnimation(anim, true)
    end

    if percent <= 0.2 and rate >= 2 and rate <= 4 then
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

function YunaManaBadge:OnUpdate(dt)
    if TheNet:IsServerPaused() then
        return
    end
    self:RefreshMana()
end

return YunaManaBadge
