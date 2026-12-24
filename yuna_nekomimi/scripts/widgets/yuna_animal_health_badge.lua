local Badge = require "widgets/badge"
local Text = require "widgets/text"

local ANIMAL_HEALTH_TINT = { 188 / 255, 38 / 255, 42 / 255, 1 }

local YunaAnimalHealthBadge = Class(Badge, function(self, owner)
    Badge._ctor(self, nil, owner, ANIMAL_HEALTH_TINT, "status_health", false, nil, true)

    self.hp_label = self:AddChild(Text(NUMBERFONT, 20, ""))
    self.hp_label:SetPosition(0, -44, 0)
    self.hp_label:SetClickable(false)

    self.last_hp = nil
    self.last_vessel = nil

    self.inst:ListenForEvent("yuna_animal_hpdirty", function()
        self:RefreshAnimalHealth()
    end, owner)
    self.inst:ListenForEvent("yuna_vesseldirty", function()
        self:RefreshAnimalHealth()
    end, owner)

    self:RefreshAnimalHealth()
end)

function YunaAnimalHealthBadge:RefreshAnimalHealth()
    if self.owner == nil or not self.owner:IsValid() then return end
    local vessel = self.owner._yuna_vessel ~= nil and self.owner._yuna_vessel:value() or nil
    if vessel ~= self.last_vessel then
        self.last_vessel = vessel
        self.last_hp = nil
    end

    local cur = self.owner._yuna_animal_hp ~= nil and self.owner._yuna_animal_hp:value() or 0
    local max = self.owner._yuna_animal_maxhp ~= nil and self.owner._yuna_animal_maxhp:value() or 0

    if max > 0 then
        local percent = math.clamp(cur / max, 0, 1)
        Badge.SetPercent(self, percent, max)
        self.num:SetString(tostring(cur))
        self.hp_label:SetString(tostring(cur) .. "/" .. tostring(max))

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
    else
        Badge.SetPercent(self, 1, 1)
        self.num:SetString("∞")
        self.hp_label:SetString("∞")
        self.last_hp = nil
        if self.StopWarning ~= nil then
            self:StopWarning()
        end
    end
end

return YunaAnimalHealthBadge
