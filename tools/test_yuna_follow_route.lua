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

-- Giant-detour regression: progress resets retry counters; small clear retarget keeps route;
-- large retarget across regions clears tiles_failed and replans.
Land = function(x, z) return z >= 60 or x < -10 or x > 10 end
cat.position = Vector3(-30, 0, 0)
owner.position = Vector3(30, 0, 0)
local detour_travel = Start()
for _ = 1, 40 do
    if detour_travel.follow_route and detour_travel.follow_route.points then break end
    Step(detour_travel, .5)
end
local ds = detour_travel.follow_route
assert(ds.points and #ds.points > 1)
local kept_points = ds.points
ds.attempts, ds.edge_retries, ds.tiles_failed = 2, 3, true
ds.plan_goal = Vector3(30, 0, 0)
ds.plan_start = Vector3(-30, 0, 0)
-- 20u move with clear line must NOT discard active route.
owner.position = Vector3(50, 0, 0)
time = time + 1.0
Routes.Step(cat, detour_travel, owner)
assert(ds.points == kept_points and ds.tiles_failed == true, "20u clear move should keep active route")
-- Advancing a waypoint >= 24u from plan_start resets retry budget and tiles_failed.
local wp1 = ds.points[ds.index].point
cat.position = Vector3(wp1.x, 0, wp1.z)
ds.plan_start = Vector3(wp1.x - 25, 0, wp1.z)
time = time + .1
Routes.Step(cat, detour_travel, owner)
assert(ds.attempts == 0 and ds.edge_retries == 0 and ds.tiles_failed == nil, "24u progress must reset retry counters")
-- 72u move to a different region (blocked from cat) triggers retarget and clears tiles_failed.
cat.position = Vector3(-30, 0, 0)
ds.anchor = cat.position
ds.tiles_failed = true
ds.plan_goal = Vector3(30, 0, 72)
owner.position = Vector3(30, 0, 0)
time = time + 1.0
Routes.Step(cat, detour_travel, owner)
assert(ds.points == nil and ds.plan == true and ds.tiles_failed == nil, "32u+ blocked retarget must clear tiles_failed and replan")
Routes.Cancel(detour_travel)
print("OK: giant-detour retarget threshold, tiles_failed clear, and 24u progress counter reset")

-- Coastal overhang Follow regression: passable grass overhang (not a land tile)
-- right next to dry land must still accept Follow and CanArrive, while ocean stays blocked.
local prev_is_land = TheWorld.Map.IsLandTileAtPoint
local prev_is_pass = TheWorld.Map.IsPassableAtPoint
local prev_pf_clear = TheWorld.Pathfinder.IsClear
local overhang_pt = Vector3(11.0, 0, -15.4) -- 0.6u off dry land at z=-16, x>10
local function OnOverhang(x, z)
    return x >= 10.5 and x <= 11.5 and z >= -16 and z <= -14.8
end
TheWorld.Map.IsLandTileAtPoint = function(_, x, y, z)
    return (z >= 60 or x < -10 or x > 10) and not OnOverhang(x, z)
end
TheWorld.Map.IsPassableAtPoint = function(_, x, y, z)
    return (z >= 60 or x < -10 or x > 10) or OnOverhang(x, z)
end
TheWorld.Pathfinder.IsClear = function(_, x, y, z, tx, ty, tz)
    for i = 0, 40 do
        local t = i / 40
        local px, pz = x + (tx - x) * t, z + (tz - z) * t
        if not ((pz >= 60 or px < -10 or px > 10) or OnOverhang(px, pz)) then return false end
    end
    return true
end
cat.position = Vector3(20, 0, -25)
owner.position = Vector3(overhang_pt.x, 0, overhang_pt.z)
local oh_travel = {}
local oh_pt, oh_blocked
for _ = 1, 10 do
    time = time + .5
    oh_pt, oh_blocked = Routes.Step(cat, oh_travel, owner)
    assert(not oh_blocked, "coastal overhang must NOT be rejected as blocked")
    if oh_pt then break end
end
assert(oh_pt ~= nil)
assert(Routes.CanArrive(cat, owner), "CanArrive must accept coastal overhang on same side")
-- Ocean point (not passable) must still block.
owner.position = Vector3(0, 0, 0)
local oc_travel = {}
time = time + .5
local oc_pt, oc_blocked = Routes.Step(cat, oc_travel, owner)
assert(oc_pt == nil and oc_blocked)
-- Strict DrySegment stepping off overhang onto dry land passes.
assert(Routes.DrySegment(overhang_pt, Vector3(11.0, 0, -18.0)))
Routes.Cancel(oh_travel)
Routes.Cancel(oc_travel)
TheWorld.Map.IsLandTileAtPoint = prev_is_land
TheWorld.Map.IsPassableAtPoint = prev_is_pass
TheWorld.Pathfinder.IsClear = prev_pf_clear
print("OK: coastal overhang accepted for Follow/CanArrive/DrySegment step-off, ocean still blocked")

-- Strict PlanRegions + Portal + TileBridge regression: cove blocks straight line between centers.
local prev_tc = TheWorld.Map.GetTileCoordsAtPoint
local prev_tcenter = TheWorld.Map.GetTileCenterPoint
local saved_nodes = TheWorld.topology.nodes
local saved_land = Land
-- Two regions linked with a pond at (0, 20) blocking the direct center-to-center line.
local bridge_nodes = {
    { x = -20, y = 20, neighbours = { 2 }, validedges = {} },
    { x = 20, y = 20, neighbours = { 1 }, validedges = {} },
}
TheWorld.topology.nodes = bridge_nodes
Land = function(x, z)
    return not (x >= -6 and x <= 6 and z >= 12 and z <= 28)
end
local strict_travel = { kind = "home" }
Routes.RestrictMovement(cat, strict_travel)
cat.position = Vector3(-20, 0, 20)
local goal_pt = Vector3(20, 0, 20)
local got_bridge = false
for _ = 1, 60 do
    time = time + .3
    local wp = Routes.Step(cat, strict_travel, goal_pt, true)
    if wp and strict_travel.follow_route.points then
        got_bridge = true
        break
    end
end
assert(got_bridge, "strict PlanRegions + TileBridge must detour around pond between centers")
local pprev = cat.position
for _, wp in ipairs(strict_travel.follow_route.points) do
    assert(Routes.DrySegment(pprev, wp.point), "strict bridge segment must stay dry")
    pprev = wp.point
end
Routes.Cancel(strict_travel)
TheWorld.topology.nodes = saved_nodes
TheWorld.Map.GetTileCoordsAtPoint = prev_tc
TheWorld.Map.GetTileCenterPoint = prev_tcenter
Land = saved_land
print("OK: strict PlanRegions + TileBridge detours cleanly around pond")

-- Frame-pump & >120u TilePlan skip regression.
local prev_frames, prev_periodic = FRAMES, TheWorld.DoPeriodicTask
local active_tasks = {}
FRAMES = 1 / 30
TheWorld.DoPeriodicTask = function(_, period, fn)
    local t = { period = period, fn = fn, cancelled = false }
    t.Cancel = function(self) self.cancelled = true end
    active_tasks[#active_tasks + 1] = t
    return t
end
local far_nodes = {
    { x = -80, y = 0, neighbours = { 2 } },
    { x = -80, y = 80, neighbours = { 1, 3 } },
    { x = 80, y = 80, neighbours = { 2, 4 } },
    { x = 80, y = 0, neighbours = { 3 } },
}
local orig_nodes_fp = TheWorld.topology.nodes
local orig_land_fp = Land
TheWorld.topology.nodes = far_nodes
Land = function(x, z) return z >= 60 or x < -10 or x > 10 end
cat.position = Vector3(-80, 0, 0) -- 160u (>120u) from owner
owner.position = Vector3(80, 0, 0)
local fp_travel = { follow_route = { last_progress = time, attempts = 0, plan = true } }
time = time + .1
Routes.Step(cat, fp_travel, owner)
assert(#active_tasks == 1 and active_tasks[1].period == FRAMES, "expected FRAMES periodic pump task")
-- Pump frames without calling Routes.Step until task self-cancels.
for _ = 1, 20 do
    time = time + FRAMES
    if not active_tasks[1].cancelled then active_tasks[1].fn() end
end
assert(active_tasks[1].cancelled, "pump task must self-cancel when plan finishes")
local fp_wp = Routes.Step(cat, fp_travel, owner)
assert(fp_wp ~= nil and fp_travel.follow_route.method == "regions", "160u route must skip TilePlan and use regions")
Routes.Cancel(fp_travel)
-- Also verify Cancel stops an in-flight pump task.
TUNING = TUNING or {}
local prev_speed_lt = TUNING.YUNA_CATCOON_ROUTE_SPEED
TUNING.YUNA_CATCOON_ROUTE_SPEED = "light"
local fp_travel2 = { follow_route = { last_progress = time, attempts = 0, plan = true } }
time = time + .1
Routes.Step(cat, fp_travel2, owner)
assert(#active_tasks == 2 and not active_tasks[2].cancelled)
Routes.Cancel(fp_travel2)
assert(active_tasks[2].cancelled, "Routes.Cancel must cancel active pump task")

-- last_touch regression: >2.2s strict Retreat job survives when FRAMES pump runs
-- BEFORE Routes.Step on the exact same timestamp (last_slice == now).
local orig_land_lt = Land
local orig_nodes_lt = TheWorld.topology.nodes
Land = function(x, z)
    if x >= -2 and x <= 2 and z >= -180 and z <= 136 then return false end
    return true
end
TheWorld.topology.nodes = {
    { x = -40, y = 0, neighbours = { 2 } },
    { x = -40, y = 144, neighbours = { 1, 3 } },
    { x = 40, y = 144, neighbours = { 2, 4 } },
    { x = 40, y = 0, neighbours = { 3 } },
}
local long_retreat = { kind = "home" }
Routes.RestrictMovement(cat, long_retreat)
cat.position = Vector3(-40, 0, 0)
local long_goal = Vector3(40, 0, 0)
time = time + .1
local t0 = time
local lt_wp = Routes.Step(cat, long_retreat, long_goal, true)
assert(lt_wp == nil and #active_tasks == 3)
local lt_task = active_tasks[3]
for frame = 1, 200 do
    time = time + FRAMES
    if not lt_task.cancelled then lt_task.fn() end
    if frame % 8 == 0 then
        lt_wp = Routes.Step(cat, long_retreat, long_goal, true)
        if lt_wp then break end
    end
end
assert(lt_wp ~= nil, "strict >2.2s FRAMES-pumped retreat must complete instead of expiring")
assert(time - t0 > 2.2, "expected regression job to run >2.2s, got " .. tostring(time - t0))
assert(long_retreat.follow_route.attempts == 1, "active job must not be killed/restarted, got attempts=" .. tostring(long_retreat.follow_route.attempts))
assert(lt_task.cancelled, "pump task must self-cancel when retreat plan completes")
Routes.Cancel(long_retreat)

-- Same strict detour under "high" preset must finish in <1.0s.
TUNING.YUNA_CATCOON_ROUTE_SPEED = "high"
local high_retreat = { kind = "home" }
Routes.RestrictMovement(cat, high_retreat)
cat.position = Vector3(-40, 0, 0)
time = time + .1
local t0_high = time
local high_wp = Routes.Step(cat, high_retreat, long_goal, true)
assert(high_wp == nil and #active_tasks == 4)
local high_task = active_tasks[4]
for frame = 1, 60 do
    time = time + FRAMES
    if not high_task.cancelled then high_task.fn() end
    if high_task.cancelled then
        high_wp = Routes.Step(cat, high_retreat, long_goal, true)
        if high_wp then break end
    end
end
assert(high_wp ~= nil, "high-preset strict retreat must complete")
assert(time - t0_high < 1.0, "expected high-preset retreat <1.0s, got " .. tostring(time - t0_high))
assert(high_retreat.follow_route.attempts == 1)
assert(high_task.cancelled)
Routes.Cancel(high_retreat)
TUNING.YUNA_CATCOON_ROUTE_SPEED = prev_speed_lt
TheWorld.topology.nodes = orig_nodes_lt
Land = orig_land_lt

TheWorld.topology.nodes = orig_nodes_fp
Land = orig_land_fp
FRAMES = prev_frames
TheWorld.DoPeriodicTask = prev_periodic
print("OK: >120u skips TilePlan to regions, FRAMES pump completes (>2.2s last_touch safe) and cancels cleanly")

-- C++-first Pathfinder:SubmitSearch, fallback, mid-trip handoff, and handle cleanup.
do
    local pf = TheWorld.Pathfinder
    local prev_sub, prev_st, prev_res, prev_kill = pf.SubmitSearch, pf.GetSearchStatus, pf.GetSearchResult, pf.KillSearch
    local prev_clear = pf.IsClear
    local prev_frames_c, prev_periodic_c = FRAMES, TheWorld.DoPeriodicTask
    local prev_land_c, prev_nodes_c = Land, TheWorld.topology.nodes
    local prev_speed_c = TUNING and TUNING.YUNA_CATCOON_ROUTE_SPEED
    TUNING = TUNING or {}
    TUNING.YUNA_CATCOON_ROUTE_SPEED = "high"
    FRAMES = 1 / 30
    local tasks_c = {}
    TheWorld.DoPeriodicTask = function(_, period, fn)
        local t = { period = period, fn = fn, cancelled = false }
        t.Cancel = function(self) self.cancelled = true end
        tasks_c[#tasks_c + 1] = t
        return t
    end
    local next_h, killed, searches = 1, {}, {}
    local mode = "found"
    local found_steps = nil
    pf.SubmitSearch = function(_, x0, y0, z0, x1, y1, z1)
        local h = next_h
        next_h = next_h + 1
        searches[h] = { polls = 0, mode = mode, x0 = x0, z0 = z0, x1 = x1, z1 = z1, steps = found_steps }
        return h
    end
    pf.GetSearchStatus = function(_, h)
        local s = searches[h]
        s.polls = s.polls + 1
        if s.mode == "hang" then return 0 end
        if s.polls < 2 then return 0 end
        return s.mode == "found" and 1 or 2
    end
    pf.GetSearchResult = function(_, h)
        local s = searches[h]
        if s.steps then return { steps = s.steps } end
        return { steps = { { x = s.x0, y = 0, z = s.z0 }, { x = (s.x0 + s.x1) * .5, y = 0, z = 40 }, { x = s.x1, y = 0, z = s.z1 } } }
    end
    pf.KillSearch = function(_, h)
        killed[h] = true
    end
    Land = function(x, z) return z >= 60 or x < -10 or x > 10 end
    TheWorld.topology.nodes = {
        { x = -80, y = 0, neighbours = { 2 } },
        { x = -80, y = 80, neighbours = { 1, 3 } },
        { x = 80, y = 80, neighbours = { 2, 4 } },
        { x = 80, y = 0, neighbours = { 3 } },
    }
    -- 1. C++ FOUNDPATH bypasses Lua planning entirely.
    cat.position = Vector3(-20, 0, 0)
    owner.position = Vector3(20, 0, 0)
    mode = "found"
    local c1 = {}
    time = time + .1
    assert(Routes.Step(cat, c1, owner, true) == nil)
    local t1 = tasks_c[#tasks_c]
    for _ = 1, 4 do
        time = time + FRAMES
        if not t1.cancelled then t1.fn() end
    end
    assert(t1.cancelled and killed[1], "FOUNDPATH must kill handle and cancel task")
    local wp1 = Routes.Step(cat, c1, owner, true)
    assert(wp1 and c1.follow_route.method == "cpp", "expected method=cpp on FOUNDPATH")
    assert(c1.follow_route.attempts == 0, "C++ path must not invoke Lua planner")
    Routes.Cancel(c1)

    -- 2. C++ FAILED kills handle and immediately starts Lua planner (no STALL_TIME wait).
    cat.position = Vector3(-80, 0, 0)
    owner.position = Vector3(80, 0, 0)
    mode = "failed"
    local c2 = {}
    time = time + .1
    assert(Routes.Step(cat, c2, owner, false) == nil)
    local t2 = tasks_c[#tasks_c]
    for _ = 1, 10 do
        time = time + FRAMES
        if not t2.cancelled then t2.fn() end
    end
    assert(killed[2] and c2.follow_route.plan == true and c2.follow_route.attempts == 1,
        "FAILED must kill handle and start Lua plan immediately")
    for _ = 1, 30 do
        time = time + FRAMES
        for _, t in ipairs(tasks_c) do
            if not t.cancelled then t.fn() end
        end
    end
    local wp2 = Routes.Step(cat, c2, owner, false)
    assert(wp2 and c2.follow_route.method == "regions", "fallback must produce regions route")

    -- 3. Mid-trip handoff swaps regions -> cpp in the background without stopping.
    mode = "found"
    found_steps = {
        { x = -80, y = 0, z = 0 },
        { x = 0, y = 0, z = 65 },
        { x = 80, y = 0, z = 0 },
    }
    time = time + 1.0 -- trigger SAMPLE_PERIOD inside 220u
    local wp_mid = Routes.Step(cat, c2, owner, false)
    assert(wp_mid ~= nil, "Catcoon must keep walking during background C++ handoff")
    assert(c2.follow_route.cpp_probe ~= nil, "expected background handoff probe")
    local t_ho = c2.follow_route.cpp_probe.task
    for _ = 1, 4 do
        time = time + FRAMES
        if not t_ho.cancelled then t_ho.fn() end
    end
    assert(t_ho.cancelled and killed[3])
    local wp_after = Routes.Step(cat, c2, owner, false)
    assert(wp_after ~= nil and c2.follow_route.method == "cpp", "handoff must switch method to cpp seamlessly")
    Routes.Cancel(c2)

    -- 4. Cancel during in-flight STATUS_CALCULATING kills handle and cancels task.
    cat.position = Vector3(-20, 0, 0)
    owner.position = Vector3(20, 0, 0)
    mode = "hang"
    found_steps = nil
    local c4 = {}
    time = time + .1
    assert(Routes.Step(cat, c4, owner, true) == nil)
    local h4 = c4.follow_route.cpp_probe.handle
    local t4 = c4.follow_route.cpp_probe.task
    Routes.Cancel(c4)
    assert(t4.cancelled and killed[h4], "Routes.Cancel must cancel task and kill in-flight C++ handle")

    -- 5. Adopting C++ handoff/ready points immediately releases active_job so a 2nd Yuna can plan without waiting 3s.
    local function CheckImmediateRelease(field)
        TUNING.YUNA_CATCOON_ROUTE_SPEED = "light"
        cat.position = Vector3(-28, 0, 0)
        owner.position = Vector3(28, 0, 0)
        mode = "failed"
        found_steps = nil
        local trA = {}
        time = time + 1.0
        assert(Routes.Step(cat, trA, owner, false) == nil)
        local probe_tA = trA.follow_route.cpp_probe.task
        local lua_task_A
        for _ = 1, 3 do
            time = time + FRAMES
            if not probe_tA.cancelled then probe_tA.fn() end
            if trA.follow_route.plan then
                lua_task_A = tasks_c[#tasks_c]
                break
            end
        end
        assert(lua_task_A and lua_task_A ~= probe_tA and trA.follow_route.attempts == 1 and not lua_task_A.cancelled,
            "expected Cat A Lua job active before C++ adoption (" .. field .. ")")
        trA.follow_route[field] = { { point = Vector3(0, 0, 65), cpp = true }, { point = Vector3(28, 0, 0), cpp = true } }
        trA.follow_route[field == "cpp_handoff_points" and "cpp_handoff_goal" or "cpp_ready_goal"] = owner.position
        local wpA = Routes.Step(cat, trA, owner, false)
        assert(wpA ~= nil and trA.follow_route.method == "cpp", "Cat A must adopt " .. field)
        assert(lua_task_A.cancelled, "Cat A Lua job_task must be cancelled on " .. field .. " adoption")

        -- 2nd Yuna Cat B must immediately start planning (dt = 0.1s << 3s timeout).
        local trB = {}
        time = time + 0.1
        assert(Routes.Step(cat, trB, owner, false) == nil)
        local probe_tB = trB.follow_route.cpp_probe.task
        for _ = 1, 3 do
            time = time + FRAMES
            if not probe_tB.cancelled then probe_tB.fn() end
        end
        assert(trB.follow_route.attempts == 1, "Cat B must plan immediately after Cat A releases on " .. field)
        Routes.Cancel(trA)
        Routes.Cancel(trB)
    end
    CheckImmediateRelease("cpp_handoff_points")
    CheckImmediateRelease("cpp_ready_points")

    -- Also verify PollCppProbe releases active_job directly on background C++ handoff FOUNDPATH.
    TUNING.YUNA_CATCOON_ROUTE_SPEED = "light"
    cat.position = Vector3(-28, 0, 0)
    owner.position = Vector3(28, 0, 0)
    mode = "failed"
    local trH = {}
    time = time + 1.0
    assert(Routes.Step(cat, trH, owner, false) == nil)
    local probe_init = trH.follow_route.cpp_probe.task
    local lua_task_H
    for _ = 1, 3 do
        time = time + FRAMES
        if not probe_init.cancelled then probe_init.fn() end
        if trH.follow_route.plan then
            lua_task_H = tasks_c[#tasks_c]
            break
        end
    end
    assert(lua_task_H and lua_task_H ~= probe_init and trH.follow_route.attempts == 1 and not lua_task_H.cancelled)
    trH.follow_route.points = { { point = Vector3(-28, 0, 64) }, { point = Vector3(28, 0, 0) } }
    trH.follow_route.index = 1
    trH.follow_route.plan_goal = owner.position
    trH.follow_route.cpp_failed_at = nil
    mode = "found"
    found_steps = { { x = -28, y = 0, z = 0 }, { x = 0, y = 0, z = 65 }, { x = 28, y = 0, z = 0 } }
    time = time + 1.0
    assert(Routes.Step(cat, trH, owner, false) ~= nil and trH.follow_route.cpp_probe ~= nil)
    local t_ho_rel = trH.follow_route.cpp_probe.task
    for _ = 1, 4 do
        time = time + FRAMES
        if not t_ho_rel.cancelled then t_ho_rel.fn() end
    end
    assert(lua_task_H.cancelled and trH.follow_route.cpp_handoff_points ~= nil,
        "PollCppProbe handoff FOUNDPATH must release active_job immediately")
    Routes.Cancel(trH)
    TUNING.YUNA_CATCOON_ROUTE_SPEED = "high"

    pf.SubmitSearch, pf.GetSearchStatus, pf.GetSearchResult, pf.KillSearch = prev_sub, prev_st, prev_res, prev_kill
    pf.IsClear = prev_clear
    FRAMES, TheWorld.DoPeriodicTask = prev_frames_c, prev_periodic_c
    Land, TheWorld.topology.nodes = prev_land_c, prev_nodes_c
    TUNING.YUNA_CATCOON_ROUTE_SPEED = prev_speed_c
    print("OK: C++ SubmitSearch first, immediate Lua fallback, mid-trip handoff, and handle cleanup")
end

-- Coastal strict goal (margin=0) on Lua fallback must succeed; mid-route coastal leg >3.0u or non-goal stays rejected.
do
    local prev_land, prev_clear = Land, TheWorld.Pathfinder.IsClear
    local prev_nodes = TheWorld.topology.nodes
    -- Dry land covers x <= 10.2, ocean for x > 10.2.
    -- Tile center (10, 0) to goal (10.1, 2.25): dist=2.25 <= 3.0, DrySegment(...,0.85)=false (x+0.85 > 10.2), DrySegment(...,0)=true.
    Land = function(x, z) return x <= 10.2 end
    TheWorld.Pathfinder.IsClear = function(_, x0, _, z0, x1, _, z1) return x0 <= 10.2 and x1 <= 10.2 end
    TheWorld.topology.nodes = { { x = 8, y = 0, neighbours = {} } }
    local goal = Vector3(10.1, 0, 2.25)
    local start = Vector3(10, 0, 0)
    assert(Routes.DrySegment(start, goal) == false, "expected default 0.85 margin to reject coastal goal")
    assert(Routes.DrySegment(start, goal, 0) == true, "expected margin=0 to accept dry coastal goal")
    cat.position = start
    local tr = {}
    time = time + 1.0
    local wp = Routes.Step(cat, tr, goal, true)
    assert(wp and wp:DistSq(goal) <= .01, "strict ClearLeg must allow dry coastal final goal leg within 3.0u")
    assert(tr.follow_route.attempts == 0 and tr.follow_route.wait_goal == nil, "must not replan or enter Wait on dry coastal goal")

    -- Same coastal segment beyond 3.0u must still be rejected by strict ClearLeg.
    local far_goal = Vector3(10.1, 0, 3.5)
    assert(Routes.DrySegment(start, far_goal) == false and Routes.DrySegment(start, far_goal, 0) == true)
    local tr_far = { follow_route = { plan = true, points = { { point = far_goal } }, index = 1, plan_goal = far_goal, last_progress = time, attempts = 0 } }
    time = time + 0.1
    local wp_far = Routes.Step(cat, tr_far, far_goal, true)
    assert(wp_far == nil or wp_far:DistSq(far_goal) > .01, "strict ClearLeg must reject coastal segment >3.0u")
    Routes.Cancel(tr)
    Routes.Cancel(tr_far)

    -- Non-goal waypoint on a coastal margin (even <= 3.0u) must still be rejected with margin 0.85.
    local mid_wp = Vector3(10.1, 0, 2.0)
    local real_goal = Vector3(6, 0, 2.0)
    local tr_mid = { follow_route = { points = { { point = mid_wp }, { point = real_goal } }, index = 1, plan_goal = real_goal, last_progress = time, attempts = 0 } }
    time = time + 0.1
    local wp_mid = Routes.Step(cat, tr_mid, real_goal, true)
    assert(wp_mid == nil or wp_mid:DistSq(mid_wp) > .01, "strict ClearLeg must reject non-goal coastal waypoint")
    Routes.Cancel(tr_mid)

    Land, TheWorld.Pathfinder.IsClear = prev_land, prev_clear
    TheWorld.topology.nodes = prev_nodes
    print("OK: strict Lua fallback accepts dry coastal final goal <=3.0u (margin=0) and rejects mid-route/far coastal legs")
end
