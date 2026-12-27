local L = require("yuna_strings")
local Screen = require("widgets/screen")
local Text = require("widgets/text")
local TEMPLATES = require("widgets/redux/templates")

local Routine = require("yuna_catcoon_routine")
local Panel = Class(Screen, function(self, guid, trust, care, hungry, personality, name, order, hunt, today, lives, level, xp, xp_next, hp, max_hp, can_pet)
    Screen._ctor(self, "YunaCatcoon")
    self:AddChild(TEMPLATES.BackgroundTint())
    local root = self:AddChild(TEMPLATES.ScreenRoot())
    local dialog = root:AddChild(TEMPLATES.CurlyWindow(620, 390, L.collar_menu, {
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
    local function Button(label, x, y, action, w, h)
        local btn = dialog:AddChild(TEMPLATES.StandardButton(action, label, { w or 170, h or 52 }))
        btn:SetPosition(x, y)
        return btn
    end
    local function Label(text, y, size)
        dialog:AddChild(Text(CHATFONT, size, text, UICOLOURS.WHITE)):SetPosition(0, y)
    end
    local field = dialog:AddChild(TEMPLATES.StandardSingleLineTextEntry("", 310, 44, CHATFONT, 27,
        L.collar_name_hint))
    field:SetPosition(-86, 126)
    field.textbox:SetTextLengthLimit(32)
    -- The template attaches its prompt after constructing the TextEdit.
    -- SetString refreshes prompt visibility, including on the first frame.
    field.textbox:SetString(name or "")
    field.textbox.OnTextEntered = function(value) Send("name", value) end
    Button(L.collar_name, 172, 126, function() Send("name", field.textbox:GetString()) end, 176, 52)
    local xp_line = xp_next == 0 and L.collar_max_level_compact:format(level, lives)
        or L.collar_level_compact:format(level, xp, xp_next, lives)
    Label(xp_line, 78, 25)
    Label(L.collar_status:format(trust), 48, 24)
    local mode = hunt == "support" and "support" or (hunt == "hunt" or hunt == true) and "hunt" or "peace"
    local NEXT_MODE = { peace = "support", support = "hunt", hunt = "peace" }
    local next_mode = NEXT_MODE[mode]
    Label((L["collar_short_" .. personality] or L.collar_short_none) .. "  •  "
        .. (L["collar_" .. order] or L.collar_follow) .. " / " .. L["collar_" .. mode], 18, 23)
    Button(L.collar_follow, -182, -34, function() Send("follow") end, 170, 52)
    Button(L.collar_stay, 0, -34, function() Send("stay") end, 170, 52)
    Button(L.collar_free, 182, -34, function() Send("free") end, 170, 52)
    Button(L.collar_home, -98, -92, function() Send("home") end, 180, 52)
    Button(L["collar_" .. next_mode], 98, -92, function() Send(next_mode) end, 180, 52)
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
