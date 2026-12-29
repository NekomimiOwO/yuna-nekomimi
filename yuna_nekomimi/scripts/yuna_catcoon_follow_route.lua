-- Server-side recovery for explicit Follow and Retreat orders.
local Routes = {}
local SAMPLE_PERIOD, STALL_TIME, LEG_STALL_TIME = .5, 2.5, 4.5
local MAX_LEG, ARRIVAL_RADIUS = 24, 2
local SHORTCUT_RANGE, SHORTCUT_LOOKAHEAD = 56, 8
local STATUS_CALCULATING, STATUS_FOUNDPATH = 0, 1
local CPP_HANDOFF_RANGE, CPP_HANDOFF_PERIOD, CPP_TIMEOUT = 220, 4, 1.5
local MAX_NODES, MAX_WAYPOINTS, MAX_WORK = 512, 256, 8192
local MAX_REPLANS, MAX_EDGE_RETRIES, RETRY_DELAY = 3, 6, 15
local REGION_CAPS = { ignorewalls = true, ignorecreep = true }
local DRY_CAPS = { allowocean = false, allowplatformhopping = false, ignorecreep = true }
local GRID_MARGIN, GRID_LIMIT, GRID_LIMIT_STRICT = 49, 7200, 2000
local SPEED_PRESETS = {
    light  = { slice = 20,  grid = 48,  strict = 24 },
    medium = { slice = 48,  grid = 96,  strict = 56 },
    high   = { slice = 120, grid = 192, strict = 128 },
}
local function GetSpeedPreset()
    local mode = TUNING and TUNING.YUNA_CATCOON_ROUTE_SPEED
    return SPEED_PRESETS[mode] or SPEED_PRESETS.medium
end
local CARDINAL = { {1, 0}, {-1, 0}, {0, 1}, {0, -1} }
local DIAGONAL = { {1, 1}, {1, -1}, {-1, 1}, {-1, -1} }

local active_job, last_slice, job_task

local function PassableLand(point)
    return TheWorld.Map:IsPassableAtPoint(point.x, 0, point.z, false, true)
end

local function Land(point)
    local map = TheWorld.Map
    return map:IsLandTileAtPoint(point.x, 0, point.z)
        and map:IsPassableAtPoint(point.x, 0, point.z, false, true)
end

local function SnapLand(point)
    if Land(point) then return point end
    if not PassableLand(point) then return end
    local best, best_d
    for _, radius in ipairs({ .8, 1.6, 2.4, 3.2 }) do
        for i = 0, 11 do
            local angle = i * (math.pi / 6)
            local candidate = Vector3(point.x + math.cos(angle) * radius, 0, point.z + math.sin(angle) * radius)
            if Land(candidate) then
                local ok = true
                for step = 1, 3 do
                    local t = step / 4
                    local mid = Vector3(point.x + (candidate.x - point.x) * t, 0, point.z + (candidate.z - point.z) * t)
                    if not PassableLand(mid) then
                        ok = false
                        break
                    end
                end
                if ok then
                    local d = point:DistSq(candidate)
                    if not best_d or d < best_d then best, best_d = candidate, d end
                end
            end
        end
        if best then return best end
    end
end

local function Clear(a, b, caps)
    return TheWorld.Pathfinder:IsClear(a.x, 0, a.z, b.x, 0, b.z, caps)
end

Routes.IsLand = PassableLand
Routes.IsClear = Clear

-- The native ray also respects walls. Explicit tile samples keep the
-- segment off ocean and platforms, even if the ray accepts an overhang.
function Routes.DrySegment(from, to, margin)
    if not Land(to) or not Clear(from, to, DRY_CAPS) then return false end
    local dx, dz = to.x - from.x, to.z - from.z
    local length = math.sqrt(dx * dx + dz * dz)
    if length <= .05 then return true end
    local count = math.max(1, math.ceil(length / .8))
    local pad = margin == nil and .85 or margin
    local side_x, side_z = -dz / length * pad, dx / length * pad
    local map = TheWorld.Map
    local from_overhang = not map:IsLandTileAtPoint(from.x, 0, from.z)
        and map:IsPassableAtPoint(from.x, 0, from.z, false, true)
    for i = 1, count do
        local t = i / count
        local x, z = from.x + dx * t, from.z + dz * t
        local dist = i * length / count
        local on_ground = map:IsLandTileAtPoint(x, 0, z)
            or (from_overhang and dist < 1.25 and map:IsPassableAtPoint(x, 0, z, false, true))
        if not on_ground then return false end
        -- Leave space for the moving body and for a turn at the next point.
        if pad > 0 and dist >= 1.25
            and (not map:IsLandTileAtPoint(x + side_x, 0, z + side_z)
                or not map:IsLandTileAtPoint(x - side_x, 0, z - side_z)) then
            return false
        end
    end
    return true
end

local function Region(point)
    local map = TheWorld.Map
    local node, index = map:FindNodeAtPoint(point.x, 0, point.z)
    if not node and map:IsPassableAtPoint(point.x, 0, point.z, false, true) then
        -- The coast can have walkable overhang beyond the tile's region ID.
        node, index = map:FindVisualNodeAtPoint(point.x, 0, point.z)
    end
    return node and index or nil
end

local function Center(node)
    return Vector3(node.x, 0, node.y)
end

local function Length(a, b)
    return math.sqrt(a:DistSq(b))
end

local function EdgeKey(a, b)
    return math.min(a, b) .. ":" .. math.max(a, b)
end

local function Push(heap, item)
    local index = #heap + 1
    while index > 1 do
        local parent = math.floor(index / 2)
        if heap[parent].score <= item.score then break end
        heap[index], index = heap[parent], parent
    end
    heap[index] = item
end

local function Pop(heap)
    local first, last = heap[1], table.remove(heap)
    if #heap == 0 then return first end
    local index = 1
    while index * 2 <= #heap do
        local child = index * 2
        if heap[child + 1] and heap[child + 1].score < heap[child].score then child = child + 1 end
        if last.score <= heap[child].score then break end
        heap[index], index = heap[child], child
    end
    heap[index] = last
    return first
end

-- The world graph can omit a land connection that does not link the region
-- sites. Search the actual terrain near the endpoints before using that graph.
local function TilePlan(start, goal, strict, failed_tile, margin_override, limit_override)
    local map = TheWorld.Map
    if not map.GetTileCoordsAtPoint or not map.GetTileCenterPoint then return end
    if not margin_override and start:DistSq(goal) > 120 * 120 then return end
    local x0, z0 = map:GetTileCoordsAtPoint(start.x, 0, start.z)
    local x1, z1 = map:GetTileCoordsAtPoint(goal.x, 0, goal.z)
    if not x0 or not x1 or not z0 or not z1 or math.abs(x0 - x1) + math.abs(z0 - z1) > 150 then return end
    local margin = margin_override or GRID_MARGIN
    local limit = limit_override or (strict and GRID_LIMIT_STRICT or GRID_LIMIT)
    local xmin, zmin = math.max(0, math.min(x0, x1) - margin), math.max(0, math.min(z0, z1) - margin)
    local xmax, zmax = math.max(x0, x1) + margin, math.max(z0, z1) + margin
    local width = xmax - xmin + 1
    local function Key(x, z) return (z - zmin) * width + x - xmin end
    local function Coords(key) return xmin + key % width, zmin + math.floor(key / width) end
    local function Heuristic(x, z)
        local dx, dz = math.abs(x - x1), math.abs(z - z1)
        return math.max(dx, dz) + .41421356 * math.min(dx, dz)
    end
    local excluded
    if failed_tile then
        local fx, fz = map:GetTileCoordsAtPoint(failed_tile.x, 0, failed_tile.z)
        if fx and fz and (fx ~= x0 or fz ~= z0) then excluded = Key(fx, fz) end
    end
    local cells = {}
    local function Cell(x, z)
        if x < xmin or z < zmin or x > xmax or z > zmax then return end
        local key = Key(x, z)
        if cells[key] == nil then
            local px, _, pz = map:GetTileCenterPoint(x, z)
            local point = px and pz and Vector3(px, 0, pz)
            cells[key] = point and Land(point) and key ~= excluded and point or false
        end
        return cells[key]
    end
    local function Endpoint(point, x, z, from_shore)
        local cell = Cell(x, z)
        if cell and (not strict or Routes.DrySegment(point, cell)
            or (not from_shore and Routes.DrySegment(point, cell, 0))) then return x, z end
        local best, best_x, best_z
        for dx = -2, 2 do
            for dz = -2, 2 do
                local candidate = Cell(x + dx, z + dz)
                if candidate then
                    local distance = point:DistSq(candidate)
                    if not best or distance < best then
                        local reachable = Routes.DrySegment(point, candidate)
                        if not reachable and from_shore and not strict then
                            reachable = true
                            for step = 1, 8 do
                                local t = step / 8
                                local px = point.x + (candidate.x - point.x) * t
                                local pz = point.z + (candidate.z - point.z) * t
                                if not map:IsPassableAtPoint(px, 0, pz, false, true) then
                                    reachable = false
                                    break
                                end
                            end
                        elseif not reachable and not from_shore and strict and distance <= 3.0^2 then
                            reachable = Routes.DrySegment(point, candidate, 0)
                        end
                        if reachable then best, best_x, best_z = distance, x + dx, z + dz end
                    end
                end
            end
        end
        return best_x, best_z
    end
    x0, z0 = Endpoint(start, x0, z0, true)
    x1, z1 = Endpoint(goal, x1, z1, false)
    if not x0 or not x1 then return end
    local first, last = Key(x0, z0), Key(x1, z1)

    local heap, costs, previous = {}, { [first] = 0 }, {}
    Push(heap, { key = first, cost = 0, score = Heuristic(x0, z0) })
    local visited = 0
    local preset = GetSpeedPreset()
    local slice = strict and preset.strict or preset.grid
    while #heap > 0 and visited < limit do
        local entry = Pop(heap)
        if entry.cost == costs[entry.key] then
            visited = visited + 1
            if visited % slice == 0 then coroutine.yield() end
            if entry.key == last then
                local raw, cursor = {}, last
                while cursor do
                    raw[#raw + 1] = cursor
                    cursor = previous[cursor]
                    if #raw > GRID_LIMIT then return end
                end
                local n = #raw
                local ordered = {}
                for i = n, 1, -1 do ordered[#ordered + 1] = raw[i] end
                local points = { { point = cells[ordered[1]], tile = ordered[1] } }
                local anchor = cells[ordered[1]]
                local max_leg_sq = MAX_LEG * MAX_LEG
                for i = 2, n - 1 do
                    local x0, z0 = Coords(ordered[i - 1])
                    local x1, z1 = Coords(ordered[i])
                    local x2, z2 = Coords(ordered[i + 1])
                    local same_dir = (x1 - x0 == x2 - x1) and (z1 - z0 == z2 - z1)
                    local nxt = cells[ordered[i + 1]]
                    local can_skip = same_dir and anchor:DistSq(nxt) <= max_leg_sq
                        and (not strict or Routes.DrySegment(anchor, nxt))
                    if not can_skip then
                        points[#points + 1] = { point = cells[ordered[i]], tile = ordered[i] }
                        anchor = cells[ordered[i]]
                    end
                end
                if n > 1 then
                    points[#points + 1] = { point = cells[ordered[n]], tile = ordered[n] }
                end
                if points[#points].point:DistSq(goal) > .25^2 then
                    points[#points + 1] = { point = goal }
                end
                if #points > MAX_WAYPOINTS then return end
                return points
            end
            local x, z = Coords(entry.key)
            local function Visit(dx, dz, cost)
                local nx, nz = x + dx, z + dz
                local candidate = Cell(nx, nz)
                if not candidate then return end
                local key, total = Key(nx, nz), entry.cost + cost
                if costs[key] and costs[key] <= total then return end
                if strict and not Routes.DrySegment(cells[entry.key], candidate) then return end
                costs[key], previous[key] = total, entry.key
                Push(heap, { key = key, cost = total, score = total + Heuristic(nx, nz) })
            end
            for _, d in ipairs(CARDINAL) do Visit(d[1], d[2], 1) end
            for _, d in ipairs(DIAGONAL) do
                if Cell(x + d[1], z) and Cell(x, z + d[2]) then Visit(d[1], d[2], 1.41421356) end
            end
        end
    end
end

local function PlanRegions(start, goal, blocked, strict)
    local topology = TheWorld.topology
    local nodes = topology and topology.nodes
    local first, last = Region(start), Region(goal)
    if not nodes or not first or not last or not nodes[first] or not nodes[last] then return end
    local work = 0
    local region_slice = GetSpeedPreset().slice
    local function Spend()
        if work >= MAX_WORK then return false end
        work = work + 1
        if work % region_slice == 0 then coroutine.yield() end
        return true
    end

    -- A* uses distance between region sites. The physical route is checked below.
    local target = Center(nodes[last])
    local open, queued, costs, previous = { first }, { [first] = true }, { [first] = 0 }, {}
    local scores = { [first] = Length(Center(nodes[first]), target) }
    local discovered = 1
    local reached = false
    while #open > 0 do
        if not Spend() then return end
        local best = 1
        for i = 2, #open do
            if scores[open[i]] < scores[open[best]] then best = i end
        end
        local index = open[best]
        open[best] = open[#open]
        open[#open] = nil
        queued[index] = nil
        if index == last then
            reached = true
            break
        end
        local current = nodes[index]
        for _, neighbour in ipairs(current.neighbours or {}) do
            if not Spend() then return end
            local next_node = nodes[neighbour]
            if next_node and not blocked[EdgeKey(index, neighbour)] then
                local center = Center(next_node)
                local cost = costs[index] + Length(Center(current), center)
                if not costs[neighbour] or cost < costs[neighbour] then
                    if not costs[neighbour] then
                        if discovered >= MAX_NODES then return end
                        discovered = discovered + 1
                    end
                    costs[neighbour], previous[neighbour] = cost, index
                    scores[neighbour] = cost + Length(center, target)
                    if not queued[neighbour] then
                        queued[neighbour] = true
                        open[#open + 1] = neighbour
                    end
                end
            end
        end
    end
    if not reached then return end

    local reverse = { last }
    while reverse[#reverse] ~= first do
        reverse[#reverse + 1] = previous[reverse[#reverse]]
    end
    local function ValidSeg(a, b)
        return strict and Routes.DrySegment(a, b) or not strict and Clear(a, b, REGION_CAPS)
    end
    local function SafeCenter(node)
        local c = Center(node)
        if Land(c) then return c end
        for _, radius in ipairs({ 4, 8, 12 }) do
            for i = 0, 7 do
                local angle = i * (math.pi / 4)
                local candidate = Vector3(c.x + math.cos(angle) * radius, 0, c.z + math.sin(angle) * radius)
                if Land(candidate) then return candidate end
            end
        end
    end
    local points, from = {}, start
    local function Append(to, edge, straight, allow_bridge)
        local distance = Length(from, to)
        if distance < .25 then return true end
        local dry_ok = not strict or Routes.DrySegment(from, to)
            or (to == goal and distance <= 3.0 and Routes.DrySegment(from, to, 0))
        if Land(to) and dry_ok then
            local count = straight and math.ceil(distance / MAX_LEG) or 1
            if #points + count <= MAX_WAYPOINTS then
                local added = {}
                local split_ok = true
                for i = 1, count do
                    if not Spend() then return false end
                    local ratio = i / count
                    local point = Vector3(from.x + (to.x - from.x) * ratio, 0, from.z + (to.z - from.z) * ratio)
                    if not Land(point) then
                        split_ok = false
                        break
                    end
                    added[#added + 1] = { point = point, edge = edge }
                end
                if split_ok then
                    for _, item in ipairs(added) do points[#points + 1] = item end
                    from = to
                    return true
                end
            end
        end
        if allow_bridge and Land(to) and distance <= 96 then
            local bridge = TilePlan(from, to, strict, nil, 16, 600)
            if bridge and #bridge > 0 and #points + #bridge <= MAX_WAYPOINTS then
                for _, wp in ipairs(bridge) do
                    points[#points + 1] = { point = wp.point, edge = edge, tile = wp.tile }
                end
                from = to
                return true
            end
        end
        return false
    end

    local function Portal(a, b, center, next_center)
        if not Spend() then return end
        if ValidSeg(center, next_center) then return next_center end
        local edges, vertices, owners = topology.flattenedEdges, topology.flattenedPoints, topology.edgeToNodes
        if edges and vertices and owners then
            for _, id in ipairs(nodes[a].validedges or {}) do
                if not Spend() then return end
                local pair, edge = owners[id], edges[id]
                if pair and edge and ((pair[1] == a and pair[2] == b) or (pair[1] == b and pair[2] == a)) then
                    local left, right = vertices[edge[1]], vertices[edge[2]]
                    local count = math.min(24, math.ceil(Length(Vector3(left[1], 0, left[2]), Vector3(right[1], 0, right[2])) / 4))
                    for i = 1, count do
                        if not Spend() then return end
                        local t = (i - .5) / count
                        local gate = Vector3(left[1] + (right[1] - left[1]) * t, 0, left[2] + (right[2] - left[2]) * t)
                        if Land(gate) and ValidSeg(center, gate) and ValidSeg(gate, next_center) then
                            return gate
                        end
                    end
                end
            end
        end
        if Length(center, next_center) <= 96 then return next_center end
    end

    local center = SafeCenter(nodes[first])
    if not center or not Append(center, nil, Clear(start, center, REGION_CAPS), true) then return end
    for i = #reverse, 2, -1 do
        local a, b = reverse[i], reverse[i - 1]
        local edge = EdgeKey(a, b)
        local next_center = SafeCenter(nodes[b])
        if not next_center then return nil, edge end
        local gate = Portal(a, b, center, next_center)
        if not gate then return nil, edge end
        if gate ~= next_center then
            if not Append(gate, edge, true, true) or not Append(next_center, edge, true, true) then
                return nil, edge
            end
        elseif not Append(next_center, edge, true, true) then
            return nil, edge
        end
        center = next_center
    end
    if not Append(goal, nil, Clear(from, goal, REGION_CAPS), true) then return end
    return points
end

local function Plan(start, goal, state, strict)
    if not state.tiles_failed then
        local points = TilePlan(start, goal, strict, state.failed_tile)
        if points then return points, nil, "tiles" end
        state.tiles_failed = true
    end
    local region_points, blocked_edge = PlanRegions(start, goal, state.blocked, strict)
    return region_points, blocked_edge, "regions"
end

local function StopJobTask()
    if job_task then
        job_task:Cancel()
        job_task = nil
    end
end

local function HasCppSearch()
    local pf = TheWorld and TheWorld.Pathfinder
    return pf and pf.SubmitSearch and pf.GetSearchStatus and pf.GetSearchResult and pf.KillSearch
end

local function CanTryCpp(state, position)
    return HasCppSearch() and (not state.cpp_failed_at or position:DistSq(state.cpp_failed_at) >= 24 * 24)
end

local function KillCppProbe(state)
    local probe = state and state.cpp_probe
    if not probe then return end
    state.cpp_probe = nil
    if probe.task then
        probe.task:Cancel()
        probe.task = nil
    end
    if probe.handle and TheWorld and TheWorld.Pathfinder and TheWorld.Pathfinder.KillSearch then
        pcall(TheWorld.Pathfinder.KillSearch, TheWorld.Pathfinder, probe.handle)
    end
end

local function BuildCppPoints(steps, goal)
    if not steps or #steps < 2 then return nil end
    local last = steps[#steps]
    local dx, dz = last.x - goal.x, last.z - goal.z
    if dx * dx + dz * dz > 16 then return nil end
    local points = {}
    for i = 2, #steps do
        local s = steps[i]
        points[#points + 1] = { point = Vector3(s.x, 0, s.z), cpp = true }
    end
    if #points == 0 or points[#points].point:DistSq(goal) > .25^2 then
        points[#points + 1] = { point = goal, cpp = true }
    end
    return points
end

local function Release(travel)
    KillCppProbe(travel and travel.follow_route)
    if active_job and active_job.travel == travel then
        active_job = nil
        StopJobTask()
    end
end

local function PumpActiveJob()
    local job = active_job
    if not job or job.done then
        StopJobTask()
        return
    end
    local now = GetTime()
    if last_slice == now then return end
    if (job.cat and job.cat.IsValid and not job.cat:IsValid())
        or job.travel.follow_route ~= job.state
        or now - job.last_touch > 3 then
        active_job = nil
        StopJobTask()
        return
    end
    last_slice = now
    local ok, points, blocked_edge, method = coroutine.resume(job.worker, job.start, job.goal, job.state, job.strict)
    if not ok or coroutine.status(job.worker) == "dead" then
        job.done = { ok = ok, points = points, blocked_edge = blocked_edge, method = method }
        StopJobTask()
    end
end

local function StartLuaJob(cat, travel, state, position, goal, strict, now)
    if (cat and cat.IsValid and not cat:IsValid()) or travel.follow_route ~= state then
        return "abort"
    end
    if active_job and active_job.travel ~= travel and now - active_job.last_touch < 3 then
        return "busy"
    end
    if last_slice == now and (not active_job or active_job.travel ~= travel or not active_job.done) then
        return "busy"
    end
    if not active_job or active_job.travel ~= travel then
        if state.retry_edge then
            if (state.edge_retries or 0) >= MAX_EDGE_RETRIES then return "wait" end
            state.edge_retries = (state.edge_retries or 0) + 1
            state.retry_edge = nil
        else
            if state.attempts >= MAX_REPLANS then return "wait" end
            state.attempts = state.attempts + 1
            state.edge_retries = 0
        end
        local plan_goal = SnapLand(goal) or goal
        local plan_start = SnapLand(position) or position
        state.plan_goal = goal
        state.plan_start = position
        state.blocked = state.blocked or {}
        active_job = {
            travel = travel,
            cat = cat,
            state = state,
            strict = strict,
            worker = coroutine.create(Plan),
            start = plan_start,
            goal = plan_goal,
            last_touch = now,
        }
        if TheWorld and TheWorld.DoPeriodicTask and FRAMES then
            StopJobTask()
            job_task = TheWorld:DoPeriodicTask(FRAMES, PumpActiveJob)
        end
    end
    active_job.last_touch = now
    if not active_job.done then PumpActiveJob() end
    return "running"
end

local function PollCppProbe(cat, travel, state, now)
    local probe = state and state.cpp_probe
    if not probe then return end
    if (cat and cat.IsValid and not cat:IsValid()) or travel.follow_route ~= state then
        KillCppProbe(state)
        return
    end
    local pf = TheWorld.Pathfinder
    local ok, status = pcall(pf.GetSearchStatus, pf, probe.handle)
    if not ok then
        KillCppProbe(state)
        if not probe.handoff then
            state.cpp_failed_at = probe.start
            state.plan = true
        end
        return
    end
    if status == STATUS_CALCULATING and now - probe.started < CPP_TIMEOUT then
        return
    end
    local points
    if status == STATUS_FOUNDPATH then
        local r_ok, res = pcall(pf.GetSearchResult, pf, probe.handle)
        if r_ok and res then points = BuildCppPoints(res.steps, probe.goal) end
    end
    KillCppProbe(state)
    if probe.handoff then
        if points then
            Release(travel)
            state.cpp_handoff_points = points
            state.cpp_handoff_goal = probe.goal
        end
        return
    end
    if points then
        Release(travel)
        state.cpp_ready_points = points
        state.cpp_ready_goal = probe.goal
        return
    end
    state.cpp_failed_at = probe.start
    state.plan = true
    if not active_job or active_job.travel ~= travel then
        local pos = cat and cat.GetPosition and cat:GetPosition() or probe.start
        StartLuaJob(cat, travel, state, pos, probe.goal, probe.strict, now)
    end
end

local function StartCppProbe(cat, travel, state, position, goal, strict, handoff, now)
    local pf = TheWorld.Pathfinder
    local caps = strict and DRY_CAPS or (cat.components.locomotor and cat.components.locomotor.pathcaps) or DRY_CAPS
    local ok, handle = pcall(pf.SubmitSearch, pf, position.x, 0, position.z, goal.x, 0, goal.z, caps)
    if not ok or not handle then
        if not handoff then
            state.cpp_failed_at = position
            state.plan = true
        end
        return false
    end
    local probe = {
        handle = handle,
        start = position,
        goal = goal,
        strict = strict,
        handoff = handoff,
        started = now,
    }
    state.cpp_probe = probe
    if TheWorld and TheWorld.DoPeriodicTask and FRAMES then
        probe.task = TheWorld:DoPeriodicTask(FRAMES, function()
            PollCppProbe(cat, travel, state, GetTime())
        end)
    end
    return true
end

function Routes.Cancel(travel)
    Release(travel)
    travel.follow_route = nil
    if travel.retreat_locomotor then
        travel.retreat_locomotor:SetAllowPlatformHopping(travel.retreat_hopping)
        travel.retreat_locomotor, travel.retreat_hopping = nil, nil
    end
end

function Routes.RestrictMovement(cat, travel)
    local loco = cat.components.locomotor
    if not travel.retreat_locomotor and loco.SetAllowPlatformHopping then
        travel.retreat_locomotor, travel.retreat_hopping = loco, loco.allow_platform_hopping
        loco:SetAllowPlatformHopping(false)
    end
end

local function Stop(cat, travel)
    cat.components.locomotor:Stop()
    travel.destination = nil
end

local function Wait(cat, travel, state, goal, now)
    Release(travel)
    Stop(cat, travel)
    state.plan, state.points, state.index, state.anchor = nil, nil, nil, nil
    state.wait_goal, state.retry_at = goal, now + RETRY_DELAY
    return nil, true
end

-- Return a destination, or nil while planning or after bounded failure.
function Routes.CanArrive(cat, owner)
    local goal, from = owner:GetPosition(), cat:GetPosition()
    if not PassableLand(goal) then return false end
    -- Keep the usual arrival radius around buildings. Check the land between
    -- the two entities so opposite banks do not count as an arrival.
    for i = 1, 3 do
        local t = i / 4
        if not PassableLand(Vector3(from.x + (goal.x - from.x) * t, 0, from.z + (goal.z - from.z) * t)) then
            return false
        end
    end
    return true
end

function Routes.Step(cat, travel, target, strict)
    local now = GetTime()
    local goal = target.GetPosition and target:GetPosition() or target
    local state = travel.follow_route
    if not state then
        state = { last_progress = now, attempts = 0 }
        travel.follow_route = state
    end

    if state.wait_goal then
        if now < state.retry_at or state.wait_goal:DistSq(goal) < 12 * 12 then return end
        Routes.Cancel(travel)
        return Routes.Step(cat, travel, target, strict)
    end

    if state.cpp_probe and not state.cpp_probe.task then
        PollCppProbe(cat, travel, state, now)
    end

    local position = cat:GetPosition()
    if state.cpp_handoff_points then
        Release(travel)
        state.points = state.cpp_handoff_points
        state.index = 1
        state.method = "cpp"
        state.plan_goal = state.cpp_handoff_goal
        state.plan = nil
        state.shortcut_from = nil
        state.anchor = position
        state.last_progress = now
        state.cpp_handoff_points = nil
        state.cpp_handoff_goal = nil
    end
    local leg = state.points and state.points[state.index]
    if state.cpp_ready_points then
        Release(travel)
        state.points = state.cpp_ready_points
        state.index = 1
        state.method = "cpp"
        state.plan_goal = state.cpp_ready_goal
        state.plan = nil
        state.shortcut_from = nil
        state.anchor = position
        state.last_progress = now
        state.cpp_ready_points = nil
        state.cpp_ready_goal = nil
        return state.points[1].point
    end
    local radius = strict and .8 or ARRIVAL_RADIUS
    local function IsGoalPoint(point)
        return point == goal
            or point:DistSq(goal) <= .25^2
            or (state.plan_goal ~= nil and (point == state.plan_goal or point:DistSq(state.plan_goal) <= .25^2))
    end
    local function ClearLeg(point, is_cpp)
        if strict then
            if is_cpp then return Clear(position, point, DRY_CAPS) end
            if Routes.DrySegment(position, point) then return true end
            return IsGoalPoint(point) and position:DistSq(point) <= 3.0^2
                and Routes.DrySegment(position, point, 0)
        end
        return Clear(position, point, cat.components.locomotor.pathcaps)
    end
    if leg and position:DistSq(leg.point) <= radius * radius then
        if state.plan_start and position:DistSq(state.plan_start) >= 24 * 24 then
            state.attempts = 0
            state.edge_retries = 0
            state.tiles_failed = nil
            state.plan_start = position
        end
        state.index = state.index + 1
        state.shortcut_from = nil
        leg = state.points[state.index]
        state.anchor, state.last_progress = nil, now
        if not leg then
            state.points, state.plan_goal = nil, nil
        end
    end
    if now >= (state.sample_at or 0) then
        if state.sample_at and now - state.sample_at > 1.5 then
            state.anchor, state.last_progress = nil, now
        end
        state.sample_at = now + SAMPLE_PERIOD
        if not PassableLand(goal) then
            return Wait(cat, travel, state, goal, now)
        end
        if leg then
            if position:DistSq(goal) <= SHORTCUT_RANGE^2 and ClearLeg(goal, false) then
                KillCppProbe(state)
                state.points, state.plan_goal, state.anchor, state.last_progress = nil, nil, nil, now
                return goal
            end
            if state.method ~= "cpp" and HasCppSearch() and not state.cpp_probe
                and position:DistSq(goal) <= CPP_HANDOFF_RANGE * CPP_HANDOFF_RANGE
                and now >= (state.cpp_handoff_at or 0) then
                state.cpp_handoff_at = now + CPP_HANDOFF_PERIOD
                StartCppProbe(cat, travel, state, position, goal, strict, true, now)
            end
            -- Look ahead only while progressing. A clear ray can bypass
            -- redundant region centers without asking C++ to search a long leg.
            if not state.anchor or state.anchor:DistSq(position) >= 1.5^2 then
                local farthest = math.min(#state.points, state.index + SHORTCUT_LOOKAHEAD)
                for i = farthest, state.index + 1, -1 do
                    local candidate = state.points[i]
                    if position:DistSq(candidate.point) <= SHORTCUT_RANGE^2 and ClearLeg(candidate.point, false) then
                        state.shortcut_from = state.shortcut_from or state.index
                        state.index, leg = i, candidate
                        break
                    end
                end
            end
        end
        if not state.anchor or state.anchor:DistSq(position) >= 1.5 * 1.5 then
            state.anchor, state.last_progress = position, now
        end
        local retarget = state.plan_goal and state.plan_goal:DistSq(goal) >= 32 * 32
            and (Region(state.plan_goal) ~= Region(goal) or not Clear(state.plan_goal, goal, REGION_CAPS))
        if leg and (retarget or now - state.last_progress >= LEG_STALL_TIME) then
            KillCppProbe(state)
            if retarget then
                state.tiles_failed = nil
                state.cpp_failed_at = nil
            else
                if leg.edge then state.blocked[leg.edge] = true end
                if leg.tile then state.failed_tile = leg.point end
                if leg.cpp then state.cpp_failed_at = position end
            end
            state.points, state.index, state.plan, state.shortcut_from = nil, nil, true, nil
            Stop(cat, travel)
            leg = nil
        elseif not leg and not state.plan and not state.cpp_probe and
            (now - state.last_progress >= STALL_TIME
                or (strict and not ClearLeg(goal, false) and not CanTryCpp(state, position))) then
            state.plan = true
            Stop(cat, travel)
        end
    end

    if leg and strict and not leg.cpp and not ClearLeg(leg.point, false) then
        -- A move can advance the cursor between progress samples. Validate
        -- each new segment and fall back to an earlier point of the shortcut.
        if state.shortcut_from then
            for i = state.index - 1, state.shortcut_from, -1 do
                local candidate = state.points[i]
                if ClearLeg(candidate.point, candidate.cpp) then
                    state.index, state.shortcut_from = i, nil
                    return candidate.point
                end
            end
        end
        KillCppProbe(state)
        if leg.edge then state.blocked[leg.edge] = true end
        if leg.tile then state.failed_tile = leg.point end
        if leg.cpp then state.cpp_failed_at = position end
        state.points, state.index, state.plan, state.shortcut_from = nil, nil, true, nil
        Stop(cat, travel)
        leg = nil
    end
    if leg then return leg.point end
    if not state.plan then
        if ClearLeg(goal, false) then return goal end
        if CanTryCpp(state, position) then
            if not state.cpp_probe then
                StartCppProbe(cat, travel, state, position, goal, strict, false, now)
            end
            if not state.plan then return end
        elseif strict then
            Stop(cat, travel)
            state.plan = true
        else
            return goal
        end
    end
    if active_job and active_job.travel == travel then
        active_job.last_touch = now
    end
    if active_job and active_job.travel ~= travel and now - active_job.last_touch < 3 then return end
    if last_slice == now and (not active_job or active_job.travel ~= travel or not active_job.done) then return end
    local status = StartLuaJob(cat, travel, state, position, goal, strict, now)
    if status == "wait" then return Wait(cat, travel, state, goal, now) end
    if not active_job or not active_job.done then return end
    local res = active_job.done
    local ok, points, blocked_edge, method = res.ok, res.points, res.blocked_edge, res.method
    Release(travel)
    if ok and points and #points > 0 then
        if strict and not ClearLeg(points[1].point, false) then
            state.failed_tile = points[1].tile and points[1].point or nil
            return
        end
        state.points, state.index, state.plan, state.method = points, 1, nil, method
        state.anchor, state.last_progress = position, now
        return points[1].point
    end
    if ok and blocked_edge then
        state.blocked[blocked_edge] = true
        state.retry_edge = true
        return
    end
    if not ok then print("[Yuna] Travel route planner failed: " .. tostring(points)) end
    return Wait(cat, travel, state, goal, now)
end

function Routes.Retry(travel, target)
    local state = travel.follow_route
    if not (state and state.wait_goal) then return false end
    local goal = target and (target.GetPosition and target:GetPosition() or target) or nil
    if GetTime() >= state.retry_at or (goal and not PassableLand(state.wait_goal) and PassableLand(goal)) then
        Routes.Cancel(travel)
        return true
    end
    return false
end

return Routes
