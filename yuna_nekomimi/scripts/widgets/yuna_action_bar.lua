local L = require("yuna_strings")
local Widget = require("widgets/widget")
local Image = require("widgets/image")
local Text = require("widgets/text")
local ATLAS = "images/yuna_actions.xml"
local SIZE = 52
local SPACING = 86

local LABELS = L.actions

local function Picture(parent, icon, width, height, y)
    local image = parent:AddChild(Image(ATLAS, "yuna_" .. icon .. ".tex"))
    image:SetClickable(false)
    image:SetSize(width, height)
    image:SetPosition(0, y)
    return image
end

local function Caption(parent, text, size, y)
    local label = parent:AddChild(Text(UIFONT, size, text))
    label:SetClickable(false)
    label:SetPosition(0, y)
    return label
end

local function AddSlot(bar, icon, key, timer)
    local slot = bar:AddChild(Widget("YunaAction"))
    slot:SetClickable(false)
    slot.icon = Picture(slot, icon, SIZE, SIZE, 0)
    if timer ~= nil then
        slot.timer = timer
        slot.shade = Picture(slot, "shade16", SIZE, SIZE, 0)
        slot.shade:Hide()
        slot.shadow = Caption(slot, "", 25, -1)
        slot.shadow:SetColour(0, 0, 0, 1)
        slot.number = Caption(slot, "", 25, 0)
        table.insert(bar.timers, slot)
    end
    Picture(slot, "key", 76, 24, -33)
    Caption(slot, key, 18, -33):SetColour(1, .88, .57, 1)
    slot.outline = Caption(slot, LABELS[icon], 18, -56)
    slot.outline:SetColour(.05, .03, .05, 1)
    slot.label = Caption(slot, LABELS[icon], 18, -55)
    table.insert(bar.slots, slot)
    return slot
end

local function UpdateTimer(slot)
    local ticks = slot.timer:value()
    if ticks == slot.ticks then return end
    slot.ticks = ticks
    if ticks == 0 then
        slot.duration = nil
        slot.shade:Hide()
        slot.number:SetString("")
        slot.shadow:SetString("")
        return
    end
    slot.duration = math.max(ticks, slot.duration or 0)
    local step = math.ceil(16 * ticks / slot.duration)
    slot.shade:SetTexture(ATLAS, "yuna_shade" .. step .. ".tex")
    slot.shade:SetSize(SIZE, SIZE)
    slot.shade:Show()
    local seconds = ticks / 10
    local countdown
    if seconds >= 60 then
        local whole = math.ceil(seconds)
        countdown = string.format("%d:%02d", math.floor(whole / 60), whole % 60)
    else
        countdown = string.format("%.1f", seconds)
    end
    slot.number:SetString(countdown)
    slot.shadow:SetString(countdown)
end

local function UpdateSpecial(bar, icon)
    if bar.current == icon then return end
    bar.current = icon
    local special = bar.special
    special.ticks, special.duration = nil, nil
    local visible = icon ~= ""
    if visible then
        if LABELS[icon] == nil then icon = "generic" end
        special.icon:SetTexture(ATLAS, "yuna_" .. icon .. ".tex")
        special.icon:SetSize(SIZE, SIZE)
        special.outline:SetString(LABELS[icon])
        special.label:SetString(LABELS[icon])
        special:Show()
    else
        special:Hide()
    end
    local count = #bar.slots - (visible and 0 or 1)
    local x = -(count - 1) * SPACING / 2
    for _, slot in ipairs(bar.slots) do
        if slot ~= special or visible then
            slot:SetPosition(x, 0)
            x = x + SPACING
        end
    end
end

local function Refresh(bar)
    local player = bar.owner
    UpdateSpecial(bar, player._yuna_special_icon:value() or "")
    for _, slot in ipairs(bar.timers) do
        UpdateTimer(slot)
    end
    local low_mana = player._yuna_mana:value() < (TUNING.YUNA_BLINK_MANA_COST or 20) * 10
    if bar.low_mana ~= low_mana then
        bar.low_mana = low_mana
        local shade = low_mana and .4 or 1
        bar.blink.icon:SetTint(shade, shade, shade, 1)
    end
end

return function(player, view)
    local bar = Widget("YunaActionBar")
    bar:SetClickable(false)
    bar.owner = player
    bar.slots = {}
    bar.timers = {}
    AddSlot(bar, "move", "WASD")
    AddSlot(bar, "sprint", "Shift")
    if view.can_attack then
        AddSlot(bar, "target", "Mouse 1")
        AddSlot(bar, "attack", "F", player._yuna_attack_time)
    end
    bar.special = AddSlot(bar, "generic", view.can_attack and L.space or L.space_f, player._yuna_special_time)
    local dodge = TUNING.YUNA_DODGE_KEY
    local key = dodge == "MOUSEBUTTON_MIDDLE" and "Mouse 3" or dodge:sub(5)
    bar.blink = AddSlot(bar, "blink", key, player._yuna_blink_time)
    local spirit = TUNING.YUNA_SPIRIT_KEY:sub(5)
    AddSlot(bar, "release", view.ghost and ("M2 / " .. spirit) or "Mouse 2")
    if not view.ghost then
        AddSlot(bar, "return", spirit)
    end
    bar.Refresh = Refresh
    bar:Refresh()
    return bar
end
