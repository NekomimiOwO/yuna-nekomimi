local L = require("yuna_strings")
local Screen = require("widgets/screen")
local Text = require("widgets/text")
local TEMPLATES = require("widgets/redux/templates")

local Routine = require("yuna_catcoon_routine")
local Panel = Class(Screen, function(self, guid, trust, care, hungry, personality, name, order, hunt, today, lives, level, xp, xp_next, hp, max_hp, can_pet)
    Screen._ctor(self, "YunaCatcoon")
    self:AddChild(TEMPLATES.BackgroundTint())
    local root = self:AddChild(TEMPLATES.ScreenRoot())
    local dialog = root:AddChild(TEMPLATES.CurlyWindow(700, 480, L.collar_menu, {
        { text = L.collar_close, cb = function() TheFrontEnd:PopScreen(self) end },
    }))
    local sent = false
    local function Dispatch(action, value)
        if TheWorld ~= nil and ThePlayer ~= nil and ThePlayer:IsValid() then
            local rpc = GetModRPC("yuna_catcoon", "command")
            if rpc ~= nil then
                SendModRPCToServer(rpc, guid, action, value)
            end
        end
    end
    local function Send(action, value)
        if sent then return end
        sent = true
        Dispatch(action, value)
        TheFrontEnd:PopScreen(self)
    end
    local function Button(label, x, y, action)
        local btn = dialog:AddChild(TEMPLATES.StandardButton(action, label, { 190, 56 }))
        btn:SetPosition(x, y)
        return btn
    end
    local function Label(text, y, size)
        dialog:AddChild(Text(CHATFONT, size, text, UICOLOURS.WHITE)):SetPosition(0, y)
    end
    local field = dialog:AddChild(TEMPLATES.StandardSingleLineTextEntry("", 350, 46, CHATFONT, 29,
        L.collar_name_hint))
    field:SetPosition(-87, 174)
    field.textbox:SetTextLengthLimit(32)
    -- The template attaches its prompt after constructing the TextEdit.
    -- SetString refreshes prompt visibility, including on the first frame.
    field.textbox:SetString(name or "")
    field.textbox.OnTextEntered = function(value) Send("name", value) end
    Button(L.collar_name, 191, 174, function() Send("name", field.textbox:GetString()) end)
    Label(L.collar_status:format(trust, care), 129, 28)
    local xp_line = xp_next == 0 and L.collar_max_level:format(level, hp, max_hp)
        or L.collar_level:format(level, xp, xp_next, hp, max_hp)
    Label(xp_line, 98, 25)
    Label(L.collar_progress:format(today, lives, level, xp, xp_next, hp, max_hp), 68, 25)
    Label(L["collar_" .. personality], 36, 24)
    Label(L["collar_" .. Routine.Tier(trust)] .. "  •  " .. (L["collar_" .. order] or L.collar_follow) .. "  /  "
        .. (hunt and L.collar_hunt or L.collar_peace), 5, 24)
    Button(L.collar_follow, -202, -42, function() Send("follow") end)
    Button(L.collar_stay, 0, -42, function() Send("stay") end)
    Button(L.collar_home, 202, -42, function() Send("home") end)
    if can_pet ~= false then
        Button(hunt and L.collar_peace or L.collar_hunt, -202, -102,
            function() Send(hunt and "peace" or "hunt") end)
        Button(L.collar_free, 0, -102, function() Send("free") end)
        Button(L.bond_pet, 202, -102, function() Send("pet") end)
    else
        Button(hunt and L.collar_peace or L.collar_hunt, -101, -102,
            function() Send(hunt and "peace" or "hunt") end)
        Button(L.collar_free, 101, -102, function() Send("free") end)
    end
    if hungry then Label(L.collar_hungry, -154, 25) end
    self._yuna_notify_close = function()
        if sent then return end
        sent = true
        Dispatch("close")
    end
    self.default_focus = dialog
end)

function Panel:OnDestroy()
    if self._yuna_notify_close then self._yuna_notify_close() end
    if Panel._base and Panel._base.OnDestroy then
        Panel._base.OnDestroy(self)
    end
end

function Panel:OnControl(control, down)
    if Panel._base.OnControl(self, control, down) then return true end
    if not down and control == CONTROL_CANCEL then
        TheFrontEnd:PopScreen(self)
        return true
    end
end

return Panel
