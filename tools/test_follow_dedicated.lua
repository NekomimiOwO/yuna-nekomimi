local Fixture = {}

local function Center(node)
    return Vector3(node.x, 0, node.y)
end

local function Clear(a, b)
    return TheWorld.Pathfinder:IsClear(a.x, 0, a.z, b.x, 0, b.z, {ignorewalls = true, ignorecreep = true})
end

local function IsOpenOcean(point)
    local map = TheWorld.Map
    return map:IsOceanAtPoint(point.x, 0, point.z)
        and not map:IsPassableAtPoint(point.x, 0, point.z, false, true)
end

local function FindPairs()
    local nodes = TheWorld.topology.nodes
    local pairs_found = {}
    for i, node in ipairs(nodes) do
        if #node.neighbours > 0 then
            local distances, queue = { [i] = 0 }, { i }
            local next_index = 1
            while queue[next_index] do
                local k = queue[next_index]
                next_index = next_index + 1
                for _, n in ipairs(nodes[k].neighbours) do
                    if distances[n] == nil then
                        distances[n] = distances[k] + 1
                        queue[#queue + 1] = n
                    end
                end
            end
            local from = Center(node)
            for j = i + 1, #nodes do
                if distances[j] and distances[j] >= 5 then
                    local to = Center(nodes[j])
                    local distance = math.sqrt(from:DistSq(to))
                    if distance > 25 and distance < 100 and not Clear(from, to) then
                        local mid = (from + to) * .5
                        if IsOpenOcean(mid) then
                            pairs_found[#pairs_found + 1] = {i, j, distances[j], distance}
                        end
                    end
                end
            end
        end
    end
    table.sort(pairs_found, function(a, b) return a[3] / a[4] > b[3] / b[4] end)
    return pairs_found
end

local function Probe()
    print("FOLLOWTEST_CONFIG", #TheWorld.topology.nodes, tostring(TUNING.YUNA_CATCOON_LONG_FOLLOW))
    for i, pair in ipairs(FindPairs()) do
        if i > 14 then break end
        local from, to = Center(TheWorld.topology.nodes[pair[1]]), Center(TheWorld.topology.nodes[pair[2]])
        print("FOLLOWTEST_PAIR", i, unpack(pair))
        print("FOLLOWTEST_COORDS", from.x, from.z, to.x, to.z)
    end
    for _, coordinates in ipairs({{-302, -239}, {-300.206, -272.499}, {-291, -328}, {-339.505, -299.797}, {-313, -323}}) do
        local x, z = unpack(coordinates)
        local node, id = TheWorld.Map:FindNodeAtPoint(x, 0, z)
        local visual, visual_id = TheWorld.Map:FindVisualNodeAtPoint(x, 0, z)
        local point = Vector3(x, 0, z)
        print("FOLLOWTEST_REGION", x, z, tostring(id), tostring(visual_id), node and node.x or 0, node and node.y or 0,
            node and #node.neighbours or 0, node and tostring(Clear(point, Center(node))), visual and #visual.neighbours or 0)
    end
    print("FOLLOWTEST_DONE")
end

local Bond = require("yuna_catcoon_bond")
local Companion = require("yuna_catcoon_companion")

local function CreatePair(index, from, to)
    local owner, pet = SpawnPrefab("yuna"), SpawnPrefab("catcoon")
    owner.userid = "KU_FollowTest" .. tostring(index)
    for _, inst in ipairs({ owner, pet }) do
        inst.entity:SetCanSleep(false)
        inst.components.health:SetInvincible(true)
        inst:AddTag("notarget")
    end
    owner.Physics:Teleport(to:Get())
    pet.Physics:Teleport(from:Get())
    pet.sg:GoToState("idle")
    owner.persists = false
    Bond.Restore(pet, {
        schema = 2, owner = owner.userid, level = 8, xp = 17,
        players = { [owner.userid] = { trust = 94 } },
        collar = { order = "stay", name = "Benchmark " .. index, mode = "support", x = from.x, z = from.z },
    })
    local record = { owner = owner, pet = pet, start = from, goal = to, position = from, distance = 0, jump = 0 }
    return record
end

local function Travel(mode, duration, scenario)
    local nodes = TheWorld.topology.nodes
    local pairs_found = FindPairs()
    local count = scenario == "load" and 10 or 1
    local records, used_starts = {}, {}
    local candidate = scenario == "control" and 2 or 1
    for i = 1, count do
        while pairs_found[candidate] and used_starts[pairs_found[candidate][1]] do
            candidate = candidate + 1
        end
        local pair = assert(pairs_found[candidate], "no natural land detour in this save")
        used_starts[pair[1]] = true
        candidate = candidate + 1
        local from, to = Center(nodes[pair[1]]), Center(nodes[pair[2]])
        records[i] = CreatePair(i, from, to)
        print("FOLLOWTEST_START", i, unpack(pair))
    end
    local task, started, last_position_sample
    local ticks = 0
    local initial_heap = collectgarbage("count")
    TheWorld:DoTaskInTime(3, function()
        started, last_position_sample = GetTime(), GetTime()
        for _, record in ipairs(records) do assert(Companion.SurfaceOrder(record.owner, "follow")) end
        print("FOLLOWTEST_BEGIN", mode, scenario, collectgarbage("count"))
        task = TheWorld:DoPeriodicTask(FRAMES, function()
            local now = GetTime()
            ticks = ticks + 1
            if now - last_position_sample >= .09 then
                last_position_sample = now
                for _, record in ipairs(records) do
                    local pet = record.pet
                    local point = pet:GetPosition()
                    local moved = math.sqrt(point:DistSq(record.position))
                    if record.arrived == nil and moved > 0 then
                        local map = TheWorld.Map
                        assert(map:IsPassableAtPoint(point.x, 0, point.z, false, true), "Kitty left dry ground")
                    end
                    record.position = point
                    record.distance = record.distance + moved
                    record.jump = math.max(record.jump, moved)
                    local travel = pet._yuna_travel
                    local state = travel and travel.follow_route
                    if state then
                        record.attempts = math.max(record.attempts or 0, state.attempts)
                        record.legs = math.max(record.legs or 0, state.points and #state.points or 0)
                        record.waiting = record.waiting or state.wait_goal ~= nil
                    end
                    if point:DistSq(record.goal) <= 4^2 and not record.arrived and not travel then
                        record.arrived, record.arrive_distance = now - started, record.distance
                    end
                end
            end
            if now - started >= duration then
                task:Cancel()
                print("FOLLOWTEST_TICKS", ticks, now - started)
                print("FOLLOWTEST_HEAP", initial_heap, collectgarbage("count"))
                for index, record in ipairs(records) do
                    assert(record.jump < 2, "unexpected position jump")
                    local p = record.position
                    print("FOLLOWTEST_RESULT", index, record.arrived or -1, record.distance, record.jump,
                        record.attempts or 0, record.legs or 0, tostring(record.waiting), p.x, p.z,
                        record.pet.sg.currentstate.name, record.arrive_distance or 0)
                end
                print("FOLLOWTEST_DONE", mode, scenario)
            end
        end)
    end)
end

local function Functional()
    local nodes = TheWorld.topology.nodes
    local pair = assert(FindPairs()[2])
    local start, goal = Center(nodes[pair[1]]), Center(nodes[pair[2]])
    local ocean = (start + goal) * .5
    local function Land(point) return TheWorld.Map:IsLandTileAtPoint(point.x, 0, point.z) end
    assert(IsOpenOcean(ocean), "Follow water scenario requires open ocean")
    local nearby
    for degrees = 0, 315, 45 do
        local angle = degrees * DEGREES
        local option = start + Vector3(12 * math.cos(angle), 0, 12 * math.sin(angle))
        if Land(option) and Clear(start, option) then nearby = option break end
    end
    assert(nearby)
    local direct = CreatePair(11, start, nearby)
    local waiting = CreatePair(12, nearby, ocean)
    local started = GetTime()
    local travel
    local task
    task = TheWorld:DoPeriodicTask(.25, function()
        local elapsed = GetTime() - started
        if not travel then
            assert(Companion.SurfaceOrder(direct.owner, "follow"))
            assert(Companion.SurfaceOrder(waiting.owner, "follow"))
            travel = assert(waiting.pet._yuna_travel)
        elseif elapsed < 4 then
            assert(waiting.pet._yuna_travel == travel)
            assert(travel.follow_route.wait_goal and travel.follow_route.attempts == 0)
            assert(waiting.pet:GetDistanceSqToPoint(nearby) < 9)
        elseif elapsed < 5 and not travel.checked then
            travel.checked = true
            assert(not direct.pet._yuna_travel and direct.pet:IsNear(direct.owner, 4.5))
            assert(Companion.SurfaceOrder(waiting.owner, "follow"))
            assert(waiting.pet._yuna_travel == travel and travel.follow_route.wait_goal)
            print("FOLLOWTEST_FUNCTION", "direct_arrival_and_water_cooldown")
            direct.pet:Remove()
            direct.owner:Remove()
        elseif elapsed >= 5 and not travel.cancelled then
            assert(Companion.SurfaceOrder(waiting.owner, "free"))
            assert(not waiting.pet._yuna_travel and not travel.follow_route)
            travel.cancelled = true
            waiting.owner.Physics:Teleport(start:Get())
            waiting.owner.sg:GoToState("idle")
        elseif elapsed >= 6 and not travel.called_again then
            assert(Companion.SurfaceOrder(waiting.owner, "follow"))
            travel.called_again = true
        elseif elapsed >= 18 or (travel.called_again and not waiting.pet._yuna_travel
                and waiting.pet:IsNear(waiting.owner, 4.5)) then
            task:Cancel()
            local new_order = waiting.pet._yuna_travel
            print("FOLLOWTEST_RECALL", waiting.pet:GetDistanceSqToInst(waiting.owner), tostring(new_order),
                tostring(new_order and new_order.follow_route and new_order.follow_route.wait_goal), waiting.pet.sg.currentstate.name)
            assert(not new_order and waiting.pet:IsNear(waiting.owner, 4.5))
            print("FOLLOWTEST_FUNCTION", "cancel_cleanup_and_new_follow")
            print("FOLLOWTEST_DONE", "functional")
        end
    end)
end

local function Save()
    local nodes = TheWorld.topology.nodes
    local pair = assert(FindPairs()[2])
    local entry = CreatePair(13, Center(nodes[pair[1]]), Center(nodes[pair[2]]))
    entry.pet.components.health:SetPercent(.55)
    local function Report()
        local bond = entry.pet._yuna_bond
        print("FOLLOWTEST_SAVED", bond.level, bond.xp, bond.players[bond.owner].trust,
            entry.pet.components.health.currenthealth, tostring(bond.collar.called))
    end
    TheWorld:DoTaskInTime(2, function()
        assert(Companion.SurfaceOrder(entry.owner, "follow"))
        Report()
        c_save()
        TheWorld:DoTaskInTime(4, function() print("FOLLOWTEST_DONE", "save") end)
    end)
end

local function Reload()
    local pet = assert(TheWorld._yuna_companions and TheWorld._yuna_companions.KU_FollowTest13)
    local bond = pet._yuna_bond
    assert(bond.level == 8 and bond.xp == 17 and bond.players[bond.owner].trust == 94)
    assert(bond.collar.name == "Benchmark 13" and bond.collar.order == "follow" and bond.collar.called)
    assert(math.abs(pet.components.health:GetPercent() - .55) < .01)
    assert(pet._yuna_travel and pet._yuna_travel.kind == "follow")
    assert(pet._yuna_travel.follow_route == nil)
    print("FOLLOWTEST_RESTORED", bond.level, bond.xp, bond.players[bond.owner].trust,
        pet.components.health.currenthealth, tostring(bond.collar.called))
    print("FOLLOWTEST_DONE", "reload")
end

function Fixture.Run(mode, duration, scenario)
    print("FOLLOWTEST_CONFIG", #TheWorld.topology.nodes, tostring(TUNING.YUNA_CATCOON_LONG_FOLLOW))
    if scenario == "probe" then return Probe() end
    if scenario == "functional" then return Functional() end
    if scenario == "save" then return Save() end
    if scenario == "reload" then return Reload() end
    Travel(mode, duration, scenario)
end
return Fixture
