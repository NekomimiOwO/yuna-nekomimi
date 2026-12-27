local L = require("yuna_strings")
local Widget = require("widgets/widget")
local Templates = require("widgets/redux/templates")

local Orders = Class(Widget, function(self, owner)
    Widget._ctor(self, "YunaCatcoonOrders")
    self.owner = owner
    self._buttons = {}
    local function Button(label, command, x)
        local button = self:AddChild(Templates.StandardButton(function()
            local now = GetTime()
            if self._last_order_at and now - self._last_order_at < 0.4 then return end
            self._last_order_at = now
            SendModRPCToServer(GetModRPC("yuna_catcoon", "surface_order"), command)
        end, label, { 78, 34 }))
        button:SetPosition(x, 0)
        table.insert(self._buttons, button)
    end
    Button(L.collar_follow, "follow", -80)
    Button(L.collar_free, "free", 0)
    Button(L.collar_retreat, "retreat", 80)
    self:Hide()
    -- Update on the owning client as the bond and the room state replicate.
    self:StartUpdating()
end)

function Orders:OnUpdate()
    local owner = self.owner
    local unavailable = owner == nil or not owner:IsValid() or not owner:HasTag("yuna_catcoon_commands")
        or owner:HasTag("playerghost") or (owner._yuna_den_exit and owner._yuna_den_exit:value())
        or owner._yuna_vessel:value() or not TheWorld or TheWorld:HasTag("cave")
    if unavailable and self.shown then self:Hide()
    elseif not unavailable and not self.shown then self:Show() end
end

return Orders
