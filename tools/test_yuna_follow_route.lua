-- Deterministic checks for the planner and its per-order lifecycle.
package.path = "yuna_nekomimi/scripts/?.lua;" .. package.path

local Vector = {}
Vector.__index = Vector
function Vector:DistSq(other)
    return (self.x - other.x)^2 + (self.z - other.z)^2
end
function Vector3(x, y, z)
    return setmetatable({ x = x, y = y, z = z }, Vector)
end

local time = 0
function GetTime() return time end
local function Land(x, z)
    return z >= 60 or x < -10 or x > 10
end
local function Clear(_, x, y, z, tx, ty, tz)
    for i = 0, 40 do
        local t = i / 40
        if not Land(x + (tx - x) * t, z + (tz - z) * t) then return false end
    end
    return true
end

local nodes = {
    { x = -30, y = 0, neighbours = { 2 } },
    { x = -30, y = 72, neighbours = { 1, 3 } },
    { x = 30, y = 72, neighbours = { 2, 4 } },
    { x = 30, y = 0, neighbours = { 3 } },
}
TheWorld = {
    topology = { nodes = nodes },
    Pathfinder = { IsClear = Clear },
    Map = {
        FindNodeAtPoint = function(_, x, y, z)
            local nearest, best
            local p = Vector3(x, 0, z)
            for i, node in ipairs(nodes) do
                local distance = p:DistSq(Vector3(node.x, 0, node.y))
                if not best or distance < best then nearest, best = i, distance end
            end
            return nodes[nearest], nearest
        end,
        IsLandTileAtPoint = function(_, x, y, z) return Land(x, z) end,
        IsPassableAtPoint = function(_, x, y, z) return Land(x, z) end,
    },
}
local Routes = require("yuna_catcoon_follow_route")
local stops = 0
local cat = {
    position = Vector3(-30, 0, 0),
    GetPosition = function(self) return self.position end,
    components = { locomotor = { Stop = function() stops = stops + 1 end } },
}
local owner = { position = Vector3(30, 0, 0), GetPosition = cat.GetPosition }

local function Step(travel, advance)
    time = time + advance
    return Routes.Step(cat, travel, owner)
end
local function Start()
    local travel = {}
    assert(Step(travel, 1) == owner.position)
    for _ = 1, 7 do Step(travel, .5) end
    return travel
end

local find_region = TheWorld.Map.FindNodeAtPoint
TheWorld.Map.FindVisualNodeAtPoint = find_region
TheWorld.Map.FindNodeAtPoint = function(map, x, y, z)
    if x == -30 and z == 0 then return nil, 0 end
    return find_region(map, x, y, z)
end
local travel = Start()
TheWorld.Map.FindNodeAtPoint = find_region
assert(travel.follow_route.points and #travel.follow_route.points == 9)
local last = cat.position
for _, leg in ipairs(travel.follow_route.points) do
    assert(leg.point:DistSq(last) <= 24^2 + .001)
    assert(Clear(nil, last.x, 0, last.z, leg.point.x, 0, leg.point.z))
    last = leg.point
end
assert(travel.follow_route.points[1].point:DistSq(owner.position) > cat.position:DistSq(owner.position))
for _ = 1, 12 do
    local point = Step(travel, .25)
    if point then cat.position = point end
    if Routes.CanArrive(cat, owner) and cat.position:DistSq(owner.position) <= 4^2 then break end
end
assert(cat.position:DistSq(owner.position) <= 4^2)
Routes.Cancel(travel)

cat.position = Vector3(-30, 0, 0)
owner.position = Vector3(0, 0, 0)
local waiting = {}
local point, blocked = Step(waiting, .5)
assert(point == nil and blocked and not Routes.CanArrive(cat, owner))
assert(not Routes.Retry(waiting))
for _ = 1, 30 do
    local p, notice = Step(waiting, .5)
    assert(p == nil and not notice)
end
assert(Routes.Retry(waiting))
assert(waiting.follow_route == nil)

owner.position = Vector3(30, 0, 0)
nodes[1].neighbours = {}
local disconnected = Start()
assert(disconnected.follow_route.wait_goal and disconnected.follow_route.attempts == 1)
assert(disconnected.follow_route.points == nil)
Routes.Cancel(disconnected)
nodes[1].neighbours = { 2 }

local first_order, second_order = {}, {}
assert(Step(first_order, 1) == owner.position)
assert(Step(second_order, 0) == owner.position)
for _ = 1, 5 do
    Step(first_order, .5)
    Step(second_order, 0)
end
assert(first_order.follow_route.attempts == 1 and second_order.follow_route.attempts == 0)
Routes.Cancel(first_order)
for _ = 1, 4 do Step(second_order, .5) end
assert(second_order.follow_route.attempts == 1 and second_order.follow_route.points)
Routes.Cancel(second_order)
collectgarbage("collect")
local before = collectgarbage("count")
for _ = 1, 1000 do
    local order = Start()
    assert(order.follow_route.points)
    Routes.Cancel(order)
    assert(not order.follow_route)
end
collectgarbage("collect")
local after = collectgarbage("count")
assert(after - before < 32, "Lua route state retained after cancellation")
print(("OK: 1000 plans/cancels, %.2f KiB Lua delta after collection"):format(after - before))

-- A dry connection above the in-game graph must win over its long southern route.
local original_land = Land
Land = function(x, z) return z <= -16 or original_land(x, z) end
TheWorld.Map.GetTileCoordsAtPoint = function(_, x, y, z)
    return 100 + math.floor(x / 4 + .5), 100 + math.floor(z / 4 + .5)
end
TheWorld.Map.GetTileCenterPoint = function(_, x, z)
    return (x - 100) * 4, 0, (z - 100) * 4
end
local loco = cat.components.locomotor
loco.allow_platform_hopping = true
loco.SetAllowPlatformHopping = function(self, enabled) self.allow_platform_hopping = enabled end
cat.position, owner.position = Vector3(-30, 0, 0), Vector3(30, 0, 0)
local retreat = { kind = "home" }
Routes.RestrictMovement(cat, retreat)
assert(loco.allow_platform_hopping == false)
assert(not Routes.DrySegment(cat.position, owner.position))
local method, min_z, distance = nil, 0, 0
for _ = 1, 70 do
    time = time + .3
    local point = Routes.Step(cat, retreat, owner.position, true)
    if retreat.follow_route.method then method = retreat.follow_route.method end
    if point then
        assert(Routes.DrySegment(cat.position, point))
        min_z = math.min(min_z, point.z)
        distance = distance + math.sqrt(cat.position:DistSq(point))
        cat.position = point
        if point:DistSq(owner.position) < .1 then break end
    end
end
assert(method == "tiles" and min_z <= -16 and distance < 122)
assert(cat.position:DistSq(owner.position) < .1)
Routes.Cancel(retreat)
assert(loco.allow_platform_hopping == true and retreat.follow_route == nil)
print("OK: land shortcut, no direct water leg, platform hopping restored")

-- P1 regression: follow no-path and stump-blocked strings must be distinct.
local L = require("yuna_strings")
for _, lang in ipairs({ "en", "pt_BR" }) do
    L.SetLanguage(lang)
    assert(L.collar_follow_blocked and L.collar_follow_blocked:find("%s", 1, true),
        "missing %s in collar_follow_blocked (" .. lang .. ")")
    assert(L.collar_call_blocked and not L.collar_call_blocked:find("%s", 1, true),
        "unexpected %s in collar_call_blocked (" .. lang .. ")")
    assert(L.collar_follow_blocked ~= L.collar_call_blocked,
        "collar_follow_blocked collided with collar_call_blocked (" .. lang .. ")")
end
print("OK: distinct collar_follow_blocked and collar_call_blocked strings (en/pt_BR)")

-- P2-a regression: coastal stump within 0.85u of water still allows dry centerline arrival.
local coastal_goal = Vector3(0, 0, -16.35)
local along_shore = Vector3(-2.15, 0, -16.35)
assert(not Routes.DrySegment(along_shore, coastal_goal))
assert(Routes.DrySegment(along_shore, coastal_goal, 0))
assert(not Routes.DrySegment(Vector3(0, 0, 62), coastal_goal, 0))
cat.position = Vector3(-30, 0, 0)
local coastal_retreat = { kind = "home" }
Routes.RestrictMovement(cat, coastal_retreat)
local coastal_method, coastal_arrived = nil, false
for _ = 1, 120 do
    time = time + .3
    if cat.position:DistSq(coastal_goal) <= 3.0^2 and Routes.DrySegment(cat.position, coastal_goal, 0) then
        coastal_arrived = true
        break
    end
    local point = Routes.Step(cat, coastal_retreat, coastal_goal, true)
    if coastal_retreat.follow_route.method then coastal_method = coastal_retreat.follow_route.method end
    if point then
        assert(Routes.DrySegment(cat.position, point))
        cat.position = point
    end
end
assert(coastal_arrived and coastal_method == "tiles")
Routes.Cancel(coastal_retreat)
assert(loco.allow_platform_hopping == true and coastal_retreat.follow_route == nil)
print("OK: coastal stump retreat arrived cleanly via tiles with margin=0 endpoint check")

-- P3-1 regression: Retry allows immediate re-plan when owner steps from water onto land,
-- while keeping the 15s cooldown for disconnected dry land.
local prev_land_p3 = Land
Land = function(x, z) return z >= 60 or x < -10 or x > 10 end
cat.position = Vector3(-30, 0, 0)
owner.position = Vector3(0, 0, 0) -- water
local p3_water = {}
local p3_pt, p3_blocked = Step(p3_water, .5)
assert(p3_pt == nil and p3_blocked and p3_water.follow_route.wait_goal)
assert(not Routes.Retry(p3_water, owner)) -- still on water
time = time + 1.0
owner.position = Vector3(12, 0, 0) -- stepped onto dry land only 1s later
assert(Routes.Retry(p3_water, owner) and p3_water.follow_route == nil)
-- Disconnected dry land still enforces 15s cooldown.
local prev_tile_coords = TheWorld.Map.GetTileCoordsAtPoint
TheWorld.Map.GetTileCoordsAtPoint = nil
nodes[1].neighbours = {}
Land = function(x, z) return x < -10 or x > 10 end
owner.position = Vector3(30, 0, 0)
local p3_disc = Start()
assert(p3_disc.follow_route.wait_goal)
time = time + 1.0
assert(not Routes.Retry(p3_disc, owner))
Routes.Cancel(p3_disc)
nodes[1].neighbours = { 2 }
TheWorld.Map.GetTileCoordsAtPoint = prev_tile_coords
Land = function(x, z) return z >= 60 or x < -10 or x > 10 end
print("OK: Retry clears immediately on water->land and preserves cooldown on dry land")

-- P3-2 regression: TilePlan collapses collinear straight runs (> 256 raw tiles).
local function CorridorTile(tx, tz)
    if tx == 0 and tz >= 0 and tz <= 45 then return true end
    if tz == 45 and tx >= 0 and tx <= 3 then return true end
    if tx == 3 and tz >= -45 and tz <= 45 then return true end
    if tz == -45 and tx >= 3 and tx <= 6 then return true end
    if tx == 6 and tz >= -45 and tz <= 45 then return true end
    if tz == 45 and tx >= 6 and tx <= 9 then return true end
    if tx == 9 and tz >= 0 and tz <= 45 then return true end
    return false
end
Land = function(x, z)
    return CorridorTile(math.floor(x / 4 + .5), math.floor(z / 4 + .5))
end
cat.position = Vector3(0, 0, 0)
local p3_goal = Vector3(36, 0, 0)
local p3_long = { kind = "home" }
Routes.RestrictMovement(cat, p3_long)
for _ = 1, 30 do
    time = time + .3
    local wp = Routes.Step(cat, p3_long, p3_goal, true)
    if wp and p3_long.follow_route.points then break end
end
assert(p3_long.follow_route.method == "tiles", "expected collapsed tiles plan for 280-tile corridor")
local pts = p3_long.follow_route.points
assert(pts and #pts < 120, "expected collinear collapsing (< 120 waypoints), got " .. tostring(pts and #pts))
local prev_pt = cat.position
for _, wp in ipairs(pts) do
    assert(wp.point:DistSq(prev_pt) <= 24^2 + .001)
    assert(Routes.DrySegment(prev_pt, wp.point))
    prev_pt = wp.point
end
Routes.Cancel(p3_long)
Land = prev_land_p3
print(("OK: 280-tile corridor collapsed to %d waypoints (<= 24u dry legs)"):format(#pts))
