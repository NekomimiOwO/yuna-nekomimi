local HudDrag = {}

local STORE_KEY = "yuna_hud_positions_v1"
local DOUBLE_RMB_WINDOW = 0.35
local SCREEN_MARGIN = 4
local DRAG_THRESHOLD = 2
local VIEWPORT_CHECK_INTERVAL = 0.1
local METER_BOUNDS = { left = 48, right = 48, bottom = 66, top = 48 }
local HUD_BOUNDS = {
    mana = { left = 125, right = 48, bottom = 66, top = 48 },
    orders = { left = 122, right = 122, bottom = 20, top = 20 },
}

local loaded = false
local loading = false
local saved = {}
local pending = {}
local registry = {}

-- Keep draggable badges above sibling HUD widgets (such as the clocks) so they
-- can always be seen and right-clicked again, without covering menus/screens.
local function BringToFront(widget)
    if widget == nil then return end
    if widget.parent ~= nil and widget.parent.MoveToFront ~= nil then
        widget.parent:MoveToFront()
    end
    if widget.MoveToFront ~= nil then
        widget:MoveToFront()
    end
end

local function SafeScale(widget)
    local sx, sy = 1, 1
    local p = widget and widget.parent or nil
    while p ~= nil do
        if p.GetScale ~= nil then
            local sc = p:GetScale()
            if type(sc) == "table" and sc.x ~= nil and sc.y ~= nil then
                sx = sx * (sc.x ~= 0 and sc.x or 1)
                sy = sy * (sc.y ~= 0 and sc.y or 1)
            elseif type(sc) == "number" and sc ~= 0 then
                sx = sx * sc
                sy = sy * sc
            end
        end
        p = p.parent
    end
    if sx == 0 then sx = 1 end
    if sy == 0 then sy = 1 end
    return sx, sy
end

local function MeasureScale(widget, x, y)
    if widget ~= nil and widget.GetWorldPosition ~= nil and widget.SetPosition ~= nil then
        local p0 = widget:GetWorldPosition()
        widget:SetPosition(x + 1, y + 1, 0)
        local p1 = widget:GetWorldPosition()
        widget:SetPosition(x, y, 0)
        if p0 ~= nil and p1 ~= nil and p0.x ~= nil and p0.y ~= nil
            and p1.x ~= nil and p1.y ~= nil and p1.x ~= p0.x and p1.y ~= p0.y then
            return p1.x - p0.x, p1.y - p0.y
        end
    end
    return SafeScale(widget)
end

local function Serialize()
    local keys = {}
    for k in pairs(saved) do
        table.insert(keys, k)
    end
    table.sort(keys)
    local lines = {}
    for _, k in ipairs(keys) do
        local pos = saved[k]
        if pos and pos.x ~= nil and pos.y ~= nil then
            table.insert(lines, string.format("%s=%d,%d", k, pos.x, pos.y))
        end
    end
    return table.concat(lines, "\n")
end

local function SavePositions()
    if TheSim ~= nil and TheSim.SetPersistentString ~= nil then
        TheSim:SetPersistentString(STORE_KEY, Serialize(), false)
    end
end

local function ParsePositions(raw)
    local result = {}
    if type(raw) ~= "string" then return result end
    for line in raw:gmatch("[^\r\n]+") do
        local key, xs, ys = line:match("^([%w_]+)=(%-?%d+%.?%d*),(%-?%d+%.?%d*)$")
        if key and xs and ys then
            local x, y = tonumber(xs), tonumber(ys)
            if x and y then
                result[key] = { x = x, y = y }
            end
        end
    end
    return result
end

local function EnsureLoaded(cb)
    if loaded then
        if cb then cb() end
        return
    end
    if cb then table.insert(pending, cb) end
    if loading then return end
    if TheSim == nil or TheSim.GetPersistentString == nil then
        loaded = true
        local list = pending
        pending = {}
        for _, fn in ipairs(list) do fn() end
        return
    end
    loading = true
    TheSim:GetPersistentString(STORE_KEY, function(ok, str)
        if ok and str then
            saved = ParsePositions(str)
        end
        loaded = true
        loading = false
        local list = pending
        pending = {}
        for _, fn in ipairs(list) do fn() end
    end)
end

local function ScreenLimits(size, before, after)
    local low, high = before + SCREEN_MARGIN, size - after - SCREEN_MARGIN
    if low > high then
        local center = size * before / (before + after)
        return center, center
    end
    return low, high
end

local function ClampToScreen(widget, x, y, sx, sy)
    widget:SetPosition(x, y, 0)
    if TheSim == nil or TheSim.GetScreenSize == nil or widget.GetWorldPosition == nil then
        return x, y
    end
    local sw, sh = TheSim:GetScreenSize()
    if not sw or not sh or sw <= 0 or sh <= 0 then
        return x, y
    end
    local wp = widget:GetWorldPosition()
    if not wp or wp.x == nil or wp.y == nil then
        return x, y
    end
    if sx == nil or sy == nil then
        sx, sy = MeasureScale(widget, x, y)
    end
    local bounds = HUD_BOUNDS[widget._yuna_drag_key] or METER_BOUNDS
    local wx, wy = 1, 1
    if widget.GetLooseScale ~= nil then
        wx, wy = widget:GetLooseScale()
    end
    wx, wy = math.abs(sx * (wx or 1)), math.abs(sy * (wy or 1))
    local min_x, max_x = ScreenLimits(sw, bounds.left * wx, bounds.right * wx)
    local min_y, max_y = ScreenLimits(sh, bounds.bottom * wy, bounds.top * wy)
    local adj_x = (math.max(min_x, math.min(max_x, wp.x)) - wp.x) / sx
    local adj_y = (math.max(min_y, math.min(max_y, wp.y)) - wp.y) / sy
    if adj_x ~= 0 or adj_y ~= 0 then
        x = x + adj_x
        y = y + adj_y
        widget:SetPosition(x, y, 0)
    end
    return x, y
end

function HudDrag.ApplyDefault(widget, x, y)
    if widget == nil then return end
    widget._yuna_default_pos = { x = x, y = y }
    if widget._yuna_custom_pos == nil and widget.SetPosition ~= nil then
        if widget._yuna_drag_key ~= nil then
            ClampToScreen(widget, x, y)
        else
            widget:SetPosition(x, y, 0)
        end
    end
end

function HudDrag.Attach(widget, key, extra_targets)
    if widget == nil or key == nil or TheInput == nil or CONTROL_SECONDARY == nil then
        return
    end
    if widget._yuna_drag_key == key then
        return
    end
    widget._yuna_drag_key = key
    BringToFront(widget)

    EnsureLoaded(function()
        if widget.inst ~= nil and widget.inst.IsValid ~= nil and not widget.inst:IsValid() then
            return
        end
        local pos = saved[key]
        if pos ~= nil and widget._yuna_custom_pos == nil then
            widget._yuna_custom_pos = { x = pos.x, y = pos.y }
            if widget.SetPosition ~= nil then
                ClampToScreen(widget, pos.x, pos.y)
            end
        end
        BringToFront(widget)
    end)

    local move_handler, control_handler
    local ResetToDefault

    local function StopDrag(commit)
        if move_handler ~= nil then
            move_handler:Remove()
            move_handler = nil
        end
        if control_handler ~= nil then
            control_handler:Remove()
            control_handler = nil
        end
        if commit ~= nil and commit.moved then
            local rx = math.floor(commit.x + 0.5)
            local ry = math.floor(commit.y + 0.5)
            widget._yuna_last_rmb = nil
            widget._yuna_custom_pos = { x = rx, y = ry }
            saved[key] = { x = rx, y = ry }
            if widget.SetPosition ~= nil then
                ClampToScreen(widget, rx, ry)
            end
            SavePositions()
        end
    end

    ResetToDefault = function()
        StopDrag()
        widget._yuna_last_rmb = nil
        widget._yuna_custom_pos = nil
        saved[key] = nil
        SavePositions()
        if widget._yuna_default_pos ~= nil and widget.SetPosition ~= nil then
            ClampToScreen(widget, widget._yuna_default_pos.x, widget._yuna_default_pos.y)
        end
    end
    widget._yuna_reset = ResetToDefault
    registry[key] = widget

    local function StartDrag()
        StopDrag()
        BringToFront(widget)
        if TheInput.GetScreenPosition == nil or TheInput.AddMoveHandler == nil or TheInput.AddControlHandler == nil then
            return
        end
        local start_mouse = TheInput:GetScreenPosition()
        local start_pos = widget:GetPosition()
        if start_mouse == nil or start_pos == nil then
            return
        end
        local sx, sy = MeasureScale(widget, start_pos.x, start_pos.y)
        local state = { x = start_pos.x, y = start_pos.y, moved = false }

        move_handler = TheInput:AddMoveHandler(function(mx, my)
            local dx = mx - start_mouse.x
            local dy = my - start_mouse.y
            if not state.moved and (math.abs(dx) >= DRAG_THRESHOLD or math.abs(dy) >= DRAG_THRESHOLD) then
                state.moved = true
                widget._yuna_last_rmb = nil
            end
            if state.moved then
                local nx = start_pos.x + dx / sx
                local ny = start_pos.y + dy / sy
                state.x, state.y = ClampToScreen(widget, nx, ny, sx, sy)
            end
        end)

        control_handler = TheInput:AddControlHandler(CONTROL_SECONDARY, function(is_down)
            if not is_down then
                StopDrag(state)
            end
        end)
    end

    local function WrapTarget(target)
        if target == nil then return end
        local old_oncontrol = target.OnControl
        target.OnControl = function(self, control, down, ...)
            if control == CONTROL_SECONDARY and down then
                local now = GetTime ~= nil and GetTime() or 0
                if widget._yuna_last_rmb ~= nil and now - widget._yuna_last_rmb < DOUBLE_RMB_WINDOW then
                    ResetToDefault()
                else
                    widget._yuna_last_rmb = now
                    StartDrag()
                end
                return true
            end
            if old_oncontrol ~= nil then
                return old_oncontrol(self, control, down, ...)
            end
            return false
        end
    end

    WrapTarget(widget)
    if extra_targets ~= nil then
        for _, target in ipairs(extra_targets) do
            WrapTarget(target)
        end
    end

    local function Refit()
        if widget.SetPosition == nil then return end
        local position = widget._yuna_custom_pos or widget._yuna_default_pos
        if position ~= nil then
            ClampToScreen(widget, position.x, position.y)
        end
    end

    -- Preserve the saved coordinates so returning to a larger viewport restores the layout.
    local check_in = 0
    local function GetViewport()
        if TheSim == nil or TheSim.GetScreenSize == nil then return end
        local width, height = TheSim:GetScreenSize()
        local scale = 1
        if TheFrontEnd ~= nil and TheFrontEnd.GetHUDScale ~= nil then
            local ok, value = pcall(TheFrontEnd.GetHUDScale, TheFrontEnd)
            if ok and value ~= nil then scale = value end
        end
        return width, height, scale
    end
    local last_width, last_height, last_scale = GetViewport()
    local old_update = widget.OnUpdate
    widget.OnUpdate = function(self, dt, ...)
        if old_update ~= nil then old_update(self, dt, ...) end
        check_in = check_in - (dt or 0)
        if check_in > 0 or not self.shown then return end
        check_in = VIEWPORT_CHECK_INTERVAL
        local width, height, scale = GetViewport()
        if width ~= last_width or height ~= last_height or scale ~= last_scale then
            last_width, last_height, last_scale = width, height, scale
            StopDrag()
            Refit()
        end
    end
    if widget.StartUpdating ~= nil then widget:StartUpdating() end

    local old_show = widget.OnShow
    widget.OnShow = function(self, ...)
        if old_show ~= nil then old_show(self, ...) end
        BringToFront(self)
        Refit()
    end
    Refit()

    local old_hide = widget.OnHide
    widget.OnHide = function(self, ...)
        StopDrag()
        if old_hide ~= nil then return old_hide(self, ...) end
    end

    local old_kill = widget.Kill
    widget.Kill = function(self, ...)
        StopDrag()
        if registry[key] == widget then registry[key] = nil end
        if old_kill ~= nil then return old_kill(self, ...) end
    end
end

-- Emergency layout reset (chat command or hotkey). It does not depend on
-- right-clicking a widget, so a badge that was hidden can always be recovered.
function HudDrag.ResetAll(done)
    EnsureLoaded(function()
        for _, widget in pairs(registry) do
            local inst = widget.inst
            if widget._yuna_reset ~= nil and (inst == nil or inst.IsValid == nil or inst:IsValid()) then
                widget._yuna_reset()
            end
        end
        saved = {}
        SavePositions()
        if done ~= nil then done() end
    end)
end

function HudDrag._ResetCacheForTests()
    loaded = false
    loading = false
    saved = {}
    pending = {}
    registry = {}
end

return HudDrag
