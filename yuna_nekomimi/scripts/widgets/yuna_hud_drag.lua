local HudDrag = {}

local STORE_KEY = "yuna_hud_positions_v1"
local DOUBLE_RMB_WINDOW = 0.35
local SCREEN_MARGIN = 24
local DRAG_THRESHOLD = 2

local loaded = false
local loading = false
local saved = {}
local pending = {}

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
    local adj_x, adj_y = 0, 0
    if wp.x < SCREEN_MARGIN then
        adj_x = (SCREEN_MARGIN - wp.x) / sx
    elseif wp.x > sw - SCREEN_MARGIN then
        adj_x = ((sw - SCREEN_MARGIN) - wp.x) / sx
    end
    if wp.y < SCREEN_MARGIN then
        adj_y = (SCREEN_MARGIN - wp.y) / sy
    elseif wp.y > sh - SCREEN_MARGIN then
        adj_y = ((sh - SCREEN_MARGIN) - wp.y) / sy
    end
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
        widget:SetPosition(x, y, 0)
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

    EnsureLoaded(function()
        if widget.inst ~= nil and widget.inst.IsValid ~= nil and not widget.inst:IsValid() then
            return
        end
        local pos = saved[key]
        if pos ~= nil and widget._yuna_custom_pos == nil then
            widget._yuna_custom_pos = { x = pos.x, y = pos.y }
            if widget.SetPosition ~= nil then
                widget:SetPosition(pos.x, pos.y, 0)
            end
        end
    end)

    local move_handler, control_handler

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
                widget:SetPosition(rx, ry, 0)
            end
            SavePositions()
        end
    end

    local function ResetToDefault()
        StopDrag()
        widget._yuna_last_rmb = nil
        widget._yuna_custom_pos = nil
        saved[key] = nil
        SavePositions()
        if widget._yuna_default_pos ~= nil and widget.SetPosition ~= nil then
            widget:SetPosition(widget._yuna_default_pos.x, widget._yuna_default_pos.y, 0)
        end
    end

    local function StartDrag()
        StopDrag()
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

    local old_hide = widget.OnHide
    widget.OnHide = function(self, ...)
        StopDrag()
        if old_hide ~= nil then return old_hide(self, ...) end
    end

    local old_kill = widget.Kill
    widget.Kill = function(self, ...)
        StopDrag()
        if old_kill ~= nil then return old_kill(self, ...) end
    end
end

function HudDrag._ResetCacheForTests()
    loaded = false
    loading = false
    saved = {}
    pending = {}
end

return HudDrag
