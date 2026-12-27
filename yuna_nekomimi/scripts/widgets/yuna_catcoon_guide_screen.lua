local L = require("yuna_strings")
local Screen = require("widgets/screen")
local Text = require("widgets/text")
local TEMPLATES = require("widgets/redux/templates")

local PAGES = {
    { title = "guide_p1_title", body = "guide_p1_body" },
    { title = "guide_p2_title", body = "guide_p2_body" },
    { title = "guide_p3_title", body = "guide_p3_body" },
    { title = "guide_p4_title", body = "guide_p4_body" },
    { title = "guide_p5_title", body = "guide_p5_body" },
}

local GuideScreen = Class(Screen, function(self)
    Screen._ctor(self, "YunaCatcoonGuide")
    self:AddChild(TEMPLATES.BackgroundTint())
    local root = self:AddChild(TEMPLATES.ScreenRoot())
    local dialog = root:AddChild(TEMPLATES.CurlyWindow(760, 520, L.guide_item, {
        { text = L.collar_close, cb = function() TheFrontEnd:PopScreen(self) end },
    }))

    local title = dialog:AddChild(Text(CHATFONT, 28, "", UICOLOURS.GOLD_SELECTED or UICOLOURS.WHITE))
    title:SetPosition(0, 192)

    local body = dialog:AddChild(Text(CHATFONT, 20, "", UICOLOURS.WHITE))
    body:SetPosition(0, 16)
    if body.EnableWordWrap then body:EnableWordWrap(true) end
    if body.SetRegionSize then body:SetRegionSize(660, 310) end
    if body.SetHAlign and ANCHOR_LEFT ~= nil then body:SetHAlign(ANCHOR_LEFT) end
    if body.SetVAlign and ANCHOR_TOP ~= nil then body:SetVAlign(ANCHOR_TOP) end

    local indicator = dialog:AddChild(Text(CHATFONT, 22, "", UICOLOURS.WHITE))
    indicator:SetPosition(0, -162)

    local prev_btn, next_btn
    local page = 1

    local function ShowPage(index)
        page = math.max(1, math.min(#PAGES, index))
        local entry = PAGES[page]
        title:SetString(L[entry.title])
        body:SetString(L[entry.body])
        indicator:SetString(L.guide_page_fmt:format(page, #PAGES))
        if prev_btn then
            if page <= 1 then prev_btn:Disable() else prev_btn:Enable() end
        end
        if next_btn then
            if page >= #PAGES then next_btn:Disable() else next_btn:Enable() end
        end
    end

    prev_btn = dialog:AddChild(TEMPLATES.StandardButton(function()
        ShowPage(page - 1)
    end, L.guide_prev, { 165, 48 }))
    prev_btn:SetPosition(-220, -162)

    next_btn = dialog:AddChild(TEMPLATES.StandardButton(function()
        ShowPage(page + 1)
    end, L.guide_next, { 165, 48 }))
    next_btn:SetPosition(220, -162)

    self._yuna_page = function() return page end
    self._yuna_total = #PAGES
    self._yuna_goto = ShowPage

    ShowPage(1)
    self.default_focus = dialog
end)

function GuideScreen:OnControl(control, down)
    if GuideScreen._base and GuideScreen._base.OnControl(self, control, down) then return true end
    if not down and control == CONTROL_CANCEL then
        TheFrontEnd:PopScreen(self)
        return true
    end
end

return GuideScreen
