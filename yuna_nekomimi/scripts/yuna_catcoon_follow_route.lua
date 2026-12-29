-- Server-side recovery for explicit Follow and Retreat orders.
local Routes = {}
local SAMPLE_PERIOD, STALL_TIME, LEG_STALL_TIME = .5, 2.5, 4.5
local MAX_LEG, ARRIVAL_RADIUS = 24, 2
local SHORTCUT_RANGE, SHORTCUT_LOOKAHEAD = 56, 8
local MAX_NODES, MAX_WAYPOINTS, MAX_WORK = 512, 256, 4096
local SLICE, MAX_REPLANS, RETRY_DELAY = 20, 3, 15
local REGION_CAPS = { ignorewalls = true, ignorecreep = true }
local DRY_CAPS = { allowocean = false, allowplatformhopping = false, ignorecreep = true }
local GRID_MARGIN, GRID_LIMIT, GRID_SLICE, GRID_SLICE_STRICT = 49, 7200, 64, 20
local CARDINAL = { {1, 0}, {-1, 0}, {0, 1}, {0, -1} }
local DIAGONAL = { {1, 1}, {1, -1}, {-1, 1}, {-1, -1} }

local active_job, last_slice

local function Land(point)
    local map = TheWorld.Map
    return map:IsLandTileAtPoint(point.x, 0, point.z)
        and map:IsPassableAtPoint(point.x, 0, point.z, false, true)
end

local function Clear(a, b, caps)
    return TheWorld.Pathfinder:IsClear(a.x, 0, a.z, b.x, 0, b.z, caps)
end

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
    for i = 1, count do
        local t = i / count
        local x, z = from.x + dx * t, from.z + dz * t
        if not map:IsLandTileAtPoint(x, 0, z) then return false end
        -- Leave space for the moving body and for a turn at the next point.
        if pad > 0 and i * length / count >= 1.25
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
local function TilePlan(start, goal, strict, failed_tile)
    local map = TheWorld.Map
    if not map.GetTileCoordsAtPoint or not map.GetTileCenterPoint then return end
    local x0, z0 = map:GetTileCoordsAtPoint(start.x, 0, start.z)
    local x1, z1 = map:GetTileCoordsAtPoint(goal.x, 0, goal.z)
    if not x0 or not x1 or not z0 or not z1 or math.abs(x0 - x1) + math.abs(z0 - z1) > 150 then return end
    local xmin, zmin = math.max(0, math.min(x0, x1) - GRID_MARGIN), math.max(0, math.min(z0, z1) - GRID_MARGIN)
    local xmax, zmax = math.max(x0, x1) + GRID_MARGIN, math.max(z0, z1) + GRID_MARGIN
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
    local slice = strict and GRID_SLICE_STRICT or GRID_SLICE
    while #heap > 0 and visited < GRID_LIMIT do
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
    local function Spend()
        if work >= MAX_WORK then return false end
        work = work + 1
        if work % SLICE == 0 then coroutine.yield() end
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
    local points, from = {}, start
    local function Append(to, edge, straight)
        local distance = Length(from, to)
        if distance < .25 then return true end
        if not Land(to) or (strict and not Routes.DrySegment(from, to)) then return false end
        local count = straight and math.ceil(distance / MAX_LEG) or 1
        if #points + count > MAX_WAYPOINTS then return false end
        for i = 1, count do
            if not Spend() then return false end
            local ratio = i / count
            local point = Vector3(from.x + (to.x - from.x) * ratio, 0, from.z + (to.z - from.z) * ratio)
            if not Land(point) then return false end
            points[#points + 1] = { point = point, edge = edge }
        end
        from = to
        return true
    end

    local function Portal(a, b, center, next_center)
        if not Spend() then return end
        if Clear(center, next_center, REGION_CAPS) then return next_center end
        local edges, vertices, owners = topology.flattenedEdges, topology.flattenedPoints, topology.edgeToNodes
        if not edges or not vertices or not owners then return end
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
                    if Land(gate) and Clear(center, gate, REGION_CAPS) and Clear(gate, next_center, REGION_CAPS) then
                        return gate
                    end
                end
            end
        end
    end

    local center = Center(nodes[first])
    if not Append(center, nil, Clear(start, center, REGION_CAPS)) then return end
    for i = #reverse, 2, -1 do
        local a, b = reverse[i], reverse[i - 1]
        local edge = EdgeKey(a, b)
        local next_center = Center(nodes[b])
        local gate = Portal(a, b, center, next_center)
        if not gate or not Append(gate, edge, true) or not Append(next_center, edge, true) then
            return nil, edge
        end
        center = next_center
    end
    if not Append(goal, nil, Clear(from, goal, REGION_CAPS)) then return end
    return points
end

local function Plan(start, goal, state, strict)
    local points = TilePlan(start, goal, strict, state.failed_tile)
    if points then return points, nil, "tiles" end
    local region_points, blocked_edge = PlanRegions(start, goal, state.blocked, strict)
    return region_points, blocked_edge, "regions"
end

local function Release(travel)
    if active_job and active_job.travel == travel then active_job = nil end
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
    if not Land(goal) then return false end
    -- Keep the usual arrival radius around buildings. Check the land between
    -- the two entities so opposite banks do not count as an arrival.
    for i = 1, 3 do
        local t = i / 4
        if not Land(Vector3(from.x + (goal.x - from.x) * t, 0, from.z + (goal.z - from.z) * t)) then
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

    local position = cat:GetPosition()
    local leg = state.points and state.points[state.index]
    local radius = strict and .8 or ARRIVAL_RADIUS
    local function ClearLeg(point)
        return strict and Routes.DrySegment(position, point)
            or not strict and Clear(position, point, cat.components.locomotor.pathcaps)
    end
    if leg and position:DistSq(leg.point) <= radius * radius then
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
        if not Land(goal) then
            return Wait(cat, travel, state, goal, now)
        end
        if leg then
            if position:DistSq(goal) <= SHORTCUT_RANGE^2 and ClearLeg(goal) then
                state.points, state.plan_goal, state.anchor, state.last_progress = nil, nil, nil, now
                return goal
            end
            -- Look ahead only while progressing. A clear ray can bypass
            -- redundant region centers without asking C++ to search a long leg.
            if not state.anchor or state.anchor:DistSq(position) >= 1.5^2 then
                local farthest = math.min(#state.points, state.index + SHORTCUT_LOOKAHEAD)
                for i = farthest, state.index + 1, -1 do
                    local candidate = state.points[i]
                    if position:DistSq(candidate.point) <= SHORTCUT_RANGE^2 and ClearLeg(candidate.point) then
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
        local retarget = state.plan_goal and state.plan_goal:DistSq(goal) >= 16 * 16
            and Region(state.plan_goal) ~= Region(goal)
        if leg and (retarget or now - state.last_progress >= LEG_STALL_TIME) then
            if not retarget then
                if leg.edge then state.blocked[leg.edge] = true end
                if leg.tile then state.failed_tile = leg.point end
            end
            state.points, state.index, state.plan, state.shortcut_from = nil, nil, true, nil
            Stop(cat, travel)
            leg = nil
        elseif not leg and not state.plan and
            ((strict and not ClearLeg(goal)) or now - state.last_progress >= STALL_TIME) then
            state.plan = true
            Stop(cat, travel)
        end
    end

    if leg and strict and not ClearLeg(leg.point) then
        -- A move can advance the cursor between progress samples. Validate
        -- each new segment and fall back to an earlier point of the shortcut.
        if state.shortcut_from then
            for i = state.index - 1, state.shortcut_from, -1 do
                local candidate = state.points[i]
                if ClearLeg(candidate.point) then
                    state.index, state.shortcut_from = i, nil
                    return candidate.point
                end
            end
        end
        if leg.edge then state.blocked[leg.edge] = true end
        if leg.tile then state.failed_tile = leg.point end
        state.points, state.index, state.plan, state.shortcut_from = nil, nil, true, nil
        Stop(cat, travel)
        leg = nil
    end
    if leg then return leg.point end
    if not state.plan then
        if not strict or ClearLeg(goal) then return goal end
        Stop(cat, travel)
        state.plan = true
    end
    if active_job and active_job.travel ~= travel and now - active_job.last_run < 2 then return end
    if last_slice == now then return end
    if not active_job or active_job.travel ~= travel then
        if state.attempts >= MAX_REPLANS then return Wait(cat, travel, state, goal, now) end
        state.attempts = state.attempts + 1
        state.plan_goal = goal
        state.blocked = state.blocked or {}
        active_job = { travel = travel, worker = coroutine.create(Plan), goal = goal }
    end
    last_slice, active_job.last_run = now, now
    local worker = active_job.worker
    local ok, points, blocked_edge, method = coroutine.resume(worker, position, active_job.goal, state, strict)
    if ok and coroutine.status(worker) ~= "dead" then return end
    Release(travel)
    if ok and points and #points > 0 then
        if strict and not ClearLeg(points[1].point) then
            state.failed_tile = points[1].tile and points[1].point or nil
            return
        end
        state.points, state.index, state.plan, state.method = points, 1, nil, method
        state.anchor, state.last_progress = position, now
        return points[1].point
    end
    if ok and blocked_edge then
        state.blocked[blocked_edge] = true
        return
    end
    if not ok then print("[Yuna] Travel route planner failed: " .. tostring(points)) end
    return Wait(cat, travel, state, goal, now)
end

function Routes.Retry(travel, target)
    local state = travel.follow_route
    if not (state and state.wait_goal) then return false end
    local goal = target and (target.GetPosition and target:GetPosition() or target) or nil
    if GetTime() >= state.retry_at or (goal and not Land(state.wait_goal) and Land(goal)) then
        Routes.Cancel(travel)
        return true
    end
    return false
end

return Routes
