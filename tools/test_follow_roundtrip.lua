-- Isolated surface test for the released Follow and Retreat handlers.
local Fixture = {}
local Bond = require("yuna_catcoon_bond")
local Companion = require("yuna_catcoon_companion")
local CAPS = { ignorewalls = true, ignorecreep = true }
local trace_mode
local TWO_BAYS = {
    { name = "bay1", from = Vector3(-358, 0, -281), to = Vector3(-313, 0, -323), hops = 18 },
    { name = "bay2", from = Vector3(-302, 0, -239), to = Vector3(-291, 0, -328), hops = 18 },
}

local function Clear(a, b)
    return TheWorld.Pathfinder:IsClear(a.x, 0, a.z, b.x, 0, b.z, CAPS)
end

local function Dry(point)
    return TheWorld.Map:IsPassableAtPoint(point.x, 0, point.z, false, true)
end

local function Distance(a, b)
    return math.sqrt(a:DistSq(b))
end

local function LongBay()
    local nodes = TheWorld.topology.nodes
    local best, best_score
    for i, node in ipairs(nodes) do
        if node.x and node.y and node.neighbours[1] then
            local from = Vector3(node.x, 0, node.y)
            if Dry(from) and from:DistSq(TWO_BAYS[1].from) > 80^2 and from:DistSq(TWO_BAYS[2].to) > 80^2 then
                local hops, queue = { [i] = 0 }, { i }
                local head = 1
                while queue[head] do
                    local n = queue[head]
                    head = head + 1
                    if hops[n] < 15 then
                        for _, j in ipairs(nodes[n].neighbours) do
                            if not hops[j] then
                                hops[j] = hops[n] + 1
                                queue[#queue + 1] = j
                            end
                        end
                    end
                end
                for _, j in ipairs(queue) do
                    if hops[j] >= 7 then
                        local to = Vector3(nodes[j].x, 0, nodes[j].y)
                        local dsq = from:DistSq(to)
                        if dsq >= 150^2 and dsq <= 195^2
                            and to:DistSq(TWO_BAYS[1].to) > 60^2 and to:DistSq(TWO_BAYS[2].to) > 60^2 then
                            local mid = (from + to) * .5
                            local score = hops[j] / math.sqrt(dsq)
                            if (not best_score or score > best_score) and Dry(to) and not Dry(mid) and not Clear(from, to) then
                                best, best_score = { name = "long", from = from, to = to, hops = hops[j] }, score
                            end
                        end
                    end
                end
            end
        end
    end
    return assert(best, "fixture requires a connected longer bay")
end

local function OpenGround()
    local from = TWO_BAYS[1].from
    for n = 0, 7 do
        local angle = n * PI / 4
        local to = from + Vector3(19 * math.cos(angle), 0, 19 * math.sin(angle))
        if Dry(to) and Clear(from, to) then
            return { name = "short", from = from, to = to, hops = 0 }
        end
    end
    error("fixture requires nearby open ground")
end

local function IsEnemy(inst)
    if not (inst:IsValid() and inst.components.combat and inst.components.health)
        or inst._yuna_route_fixture or inst:HasAnyTag("player", "structure", "wall", "INLIMBO") then
        return false
    end
    return (inst.components.combat.defaultdamage or 0) > 0
end

local function Sweep()
    local pending = {}
    for _, inst in pairs(Ents) do
        if IsEnemy(inst) then pending[#pending + 1] = inst end
    end
    for _, inst in ipairs(pending) do if inst:IsValid() then inst:Remove() end end
    return #pending
end

local function StaticCount()
    local count = 0
    for _, inst in pairs(Ents) do if IsEnemy(inst) then count = count + 1 end end
    return count
end

local function Watch(record, entity, kind)
    for _, event in ipairs({ "attacked", "onattackother", "newcombattarget", "death" }) do
        entity:ListenForEvent(event, function(_, data)
            local detail = data and (data.attacker or data.target)
            record.events = record.events + 1
            if event == "attacked" then record.hits = record.hits + 1 end
            if record.events <= 24 then
                print("FOLLOWTEST_EVENT", record.phase, record.name, kind, event, detail and detail.prefab or "-",
                    record.started and GetTime() - record.started or -1)
            end
        end)
    end
end

local function MakePair(phase, route, index, with_home)
    local owner, pet = SpawnPrefab("yuna"), SpawnPrefab("catcoon")
    owner.userid = "KU_BayTrip_" .. phase .. "_" .. tostring(index)
    for _, inst in ipairs({owner, pet}) do
        inst._yuna_route_fixture = true
        inst.entity:SetCanSleep(false)
        inst.persists = false
    end
    if owner.components.grue then owner.components.grue:AddImmunity("roundtrip_fixture") end
    owner.Physics:Teleport(route.to:Get())
    pet.Physics:Teleport(route.from:Get())
    pet.sg:GoToState("idle")
    Bond.Restore(pet, {
        schema = 2, owner = owner.userid, level = 8, xp = 17,
        players = { [owner.userid] = { trust = 94 } },
        collar = { order = "stay", name = "Kitty " .. route.name, mode = "support", x = route.from.x, z = route.from.z },
    })
    local home
    if with_home then
        home = SpawnPrefab("catcoonden")
        home.Transform:SetPosition(route.from:Get())
        local spawner = home.components.childspawner
        spawner.childreninside = 0
        spawner:StopRegen()
        spawner:StopSpawning()
        spawner:TakeOwnership(pet)
        assert(pet.components.homeseeker.home == home and spawner.childrenoutside[pet], "stump was not claimed")
        -- Spawn slightly off the stump's collider. After setup, only the AI moves the pet.
        local offset
        for n = 0, 7 do
            local angle = n * PI / 4
            local p = route.from + Vector3(2.5 * math.cos(angle), 0, 2.5 * math.sin(angle))
            if Dry(p) and Clear(route.from, p) then offset = p break end
        end
        pet.Physics:Teleport(assert(offset, "no dry point outside the stump"):Get())
    end
    local record = { phase = phase, name = route.name, from = route.from, to = route.to, owner = owner, pet = pet,
        home = home, hits = 0, events = 0, aggro = 0, danger = 0, plans = 0, retreat_plans = 0 }
    Watch(record, pet, "kitty")
    Watch(record, owner, "yuna")
    if phase == "experiment" then
        local drownable = pet.components.drownable
        local wash = drownable.WashAshore
        drownable.WashAshore = function(self, ...)
            record.washed = true
            return wash(self, ...)
        end
    end
    print("FOLLOWTEST_ROUTE", phase, route.name, route.from.x, route.from.z, route.to.x, route.to.z,
        string.format("%.2f", Distance(route.from, route.to)), route.hops)
    return record
end

local function NewLeg(record, name, now)
    local point = record.pet:GetPosition()
    record.leg = { name = name, started = now, last_motion = now, next_status = now + 10, point = point,
        anchor = point, traveled = 0, maxstep = 0, water = 0, next_point = now }
end

local function Landed(record)
    local pet, home = record.pet, record.home
    local spawner = home and home:IsValid() and home.components.childspawner
    -- A genuine surface GOHOME is recorded by the native childspawner.
    return spawner and spawner.childreninside > 0 and not spawner.childrenoutside[pet]
end

local function Finish(record, now, reason)
    local leg = record.leg
    record[leg.name .. "_result"] = reason
    local point = leg.point
    local goal = leg.name == "retreat" and record.from or record.to
    local travel = record.pet:IsValid() and record.pet._yuna_travel
    print("FOLLOWTEST_LEG", record.phase, record.name, leg.name, reason, string.format("%.2f", now - leg.started),
        string.format("%.2f", leg.traveled), string.format("%.2f", Distance(point, goal)),
        string.format("%.3f", leg.maxstep), string.format("%.2f", now - leg.last_motion), leg.water,
        record.hits, record.events, record.aggro, record.danger, record.plans, record.retreat_plans,
        travel and travel.kind or "-", point.x, point.z)
end

local function Sample(record, now, inspect_enemies)
    local pet, owner, leg = record.pet, record.owner, record.leg
    if not pet:IsValid() or pet:IsInLimbo() then return end
    local point = pet:GetPosition()
    local step = Distance(point, leg.point)
    leg.traveled, leg.maxstep, leg.point = leg.traveled + step, math.max(leg.maxstep, step), point
    if step > .05 and not Dry(point) then leg.water = leg.water + 1 end
    if point:DistSq(leg.anchor) >= 1.5^2 then
        leg.anchor, leg.last_motion = point, now
    end
    local travel = pet._yuna_travel
    if trace_mode and now >= leg.next_point then
        leg.next_point = now + .45
        print("FOLLOWTEST_POINT", record.phase, record.name, leg.name, string.format("%.2f", now - leg.started),
            string.format("%.2f", point.x), string.format("%.2f", point.z))
    end
    local plan = travel and travel.follow_route
    if plan then
        if plan.method and plan.points and leg.points ~= plan.points then
            leg.points = plan.points
            print("FOLLOWTEST_PLAN", record.name, leg.name, plan.method, #plan.points)
        end
        if not leg.waited and plan.wait_goal then
            leg.waited = true
            print("FOLLOWTEST_WAIT", record.name, leg.name, plan.attempts, point.x, point.z)
        end
        if leg.name == "follow" then record.plans = math.max(record.plans, plan.attempts)
        else record.retreat_plans = math.max(record.retreat_plans, plan.attempts) end
    end
    if pet._yuna_evade_target or pet._yuna_duel_target or
        leg.name == "follow" and pet._yuna_bond and pet._yuna_bond.retreating then
        record.danger = record.danger + 1
    end
    if inspect_enemies then
        for _, inst in ipairs(TheSim:FindEntities(point.x, 0, point.z, 28, { "_combat" }, { "INLIMBO", "FX" })) do
            if IsEnemy(inst) then
                local target = inst.components.combat.target
                if target == pet or target == owner then
                    record.aggro = record.aggro + 1
                    if record.aggro == 1 then
                        print("FOLLOWTEST_AGGRO", record.phase, record.name, inst.prefab, now - leg.started)
                    end
                end
            end
        end
    end
    if now >= leg.next_status then
        leg.next_status = now + 20
        print("FOLLOWTEST_PROGRESS", record.phase, record.name, leg.name, math.floor(now - leg.started),
            math.floor(leg.traveled), math.floor(Distance(point, leg.name == "retreat" and record.from or record.to)),
            math.floor(now - leg.last_motion), travel and travel.kind or "-", record.hits, record.events, record.aggro)
    end
end

local function RemovePair(record)
    if record.pet:IsValid() then record.pet:Remove() end
    if record.owner:IsValid() then record.owner:Remove() end
    if record.home and record.home:IsValid() then record.home:Remove() end
end

local function RunPhase(phase, routes, follow_limit, retreat_limit, calm, with_home, done, retreat_starts)
    TUNING.YUNA_CATCOON_LONG_FOLLOW = phase == "experiment"
    local removed = calm and Sweep() or 0
    local records = {}
    for i, route in ipairs(routes) do records[i] = MakePair(phase, route, i, with_home) end
    local started = GetTime()
    print("FOLLOWTEST_PHASE", phase, tostring(TUNING.YUNA_CATCOON_LONG_FOLLOW), tostring(TheWorld.state.phase),
        StaticCount(), removed)
    for index, record in ipairs(records) do
        record.started = started
        if retreat_starts then
            record.pet.Physics:Teleport(retreat_starts[index]:Get())
            assert(Companion.SurfaceOrder(record.owner, "retreat"), "Retreat handler refused fixture")
            NewLeg(record, "retreat", started)
        else
            assert(Companion.SurfaceOrder(record.owner, "follow"), "Follow handler refused fixture")
            NewLeg(record, "follow", started)
        end
    end
    local task
    task = TheWorld:DoPeriodicTask(.10, function()
        local now = GetTime()
        if calm then removed = removed + Sweep() end
        local remaining = 0
        for _, record in ipairs(records) do
            if not record.done then
                local pet, owner = record.pet, record.owner
                local leg = record.leg
                local is_retreat = leg.name == "retreat"
                Sample(record, now, not calm)
                if is_retreat and Landed(record) then
                    local dry = leg.water == 0 and leg.maxstep < 2 and not record.washed
                    Finish(record, now, dry and "entered_stump" or "unsafe_stump_arrival")
                    record.done = true
                elseif not pet:IsValid() or pet.components.health:IsDead() or owner.components.health:IsDead() then
                    Finish(record, now, "entity_lost")
                    record.done = true
                elseif not is_retreat and pet:IsNear(owner, 4.5) and not pet._yuna_travel then
                    Finish(record, now, "arrived")
                    if with_home then
                        print("FOLLOWTEST_ORDER", phase, record.name, "Retreat")
                        assert(Companion.SurfaceOrder(owner, "retreat"), "Retreat handler refused fixture")
                        NewLeg(record, "retreat", now)
                    else
                        record.done = true
                    end
                elseif now - leg.started >= (is_retreat and retreat_limit or follow_limit) then
                    Finish(record, now, "timeout")
                    record.done = true
                end
                if not record.done then remaining = remaining + 1 end
            end
        end
        if remaining == 0 then
            task:Cancel()
            print("FOLLOWTEST_ENDPHASE", phase, removed, StaticCount())
            for _, record in ipairs(records) do RemovePair(record) end
            TheWorld:DoTaskInTime(1, function() done(records) end)
        end
    end)
end

local function PrintTerrain()
    local xmin, zmin, dx, nx, nz = -710, -510, 4, 159, 133
    print("FOLLOWTEST_GRID", xmin, zmin, dx, nx, nz)
    for row = 0, nz - 1 do
        local z, column = zmin + row * dx, {}
        for i = 0, nx - 1 do
            local x = xmin + i * dx
            local map = TheWorld.Map
            local ground = map:IsLandTileAtPoint(x, 0, z)
            local ocean = TileGroupManager:IsOceanTile(map:GetTileAtPoint(x, 0, z))
            column[#column + 1] = ground and "L" or ocean and "W" or "X"
        end
        print("FOLLOWTEST_TILE", row, table.concat(column))
    end
end

local function RetreatProbe()
    local route = TWO_BAYS[2]
    local removed = Sweep()
    local record = MakePair("retreat_probe", route, 1, true)
    local pet = record.pet
    pet.Physics:Teleport(-294.11038, 0, -330.07501)
    local drownable = pet.components.drownable
    assert(drownable and drownable.WashAshore)
    local wash = drownable.WashAshore
    drownable.WashAshore = function(self, ...)
        local before = pet:GetPosition()
        local result = wash(self, ...)
        local after = pet:GetPosition()
        print("FOLLOWTEST_WASH", before.x, before.z, after.x, after.z, Distance(before, after))
        return result
    end
    local last_state
    pet:ListenForEvent("newstate", function()
        local state = pet.sg.currentstate.name
        if state ~= last_state then
            if pet.sg:HasStateTag("drowning") or state:find("sink") or state:find("wash") then
                print("FOLLOWTEST_STATE", state, pet:GetPosition())
            end
            last_state = state
        end
    end)
    TUNING.YUNA_CATCOON_LONG_FOLLOW = true
    record.started = GetTime()
    print("FOLLOWTEST_BEGIN", "retreat-probe", removed)
    assert(Companion.SurfaceOrder(record.owner, "retreat"))
    NewLeg(record, "retreat", record.started)
    local task
    task = TheWorld:DoPeriodicTask(.10, function()
        local now = GetTime()
        Sweep()
        Sample(record, now, false)
        local landed = Landed(record)
        if landed or now - record.started >= 43 then
            task:Cancel()
            Finish(record, now, landed and "entered_stump" or "timeout")
            print("FOLLOWTEST_DONE", "retreat-probe")
        end
    end)
end

function Fixture.Run(_, duration, scenario)
    if scenario == "retreat-fixed" or scenario == "seed-bay" or scenario == "retreat-only" then
        trace_mode = true
        local routes = scenario ~= "seed-bay" and { TWO_BAYS[1], TWO_BAYS[2] } or {
            { name = "seedbay", from = Vector3(350, 0, -216), to = Vector3(258, 0, -231), hops = 13 },
        }
        local seed = TheWorld.meta and TheWorld.meta.seed
        if scenario == "seed-bay" then assert(tonumber(seed) == 70430979, "different world seed") end
        for _, route in ipairs(routes) do
            assert(Dry(route.from) and Dry(route.to) and not Clear(route.from, route.to), "wrong bay geometry")
        end
        print("FOLLOWTEST_BEGIN", scenario, #TheWorld.topology.nodes, seed or "-")
        local retreat_starts = scenario == "retreat-only" and {
            Vector3(-315.70648, 0, -323.88605), Vector3(-294.34729, 0, -328.67474),
        } or nil
        return RunPhase("experiment", routes, 165, 165, true, true, function(records)
            for _, record in ipairs(records) do
                assert(record.retreat_result == "entered_stump", record.name .. ": retreat did not reach the stump on land")
            end
            print("FOLLOWTEST_DONE", scenario)
        end, retreat_starts)
    end
    if scenario == "retreat-probe" then return RetreatProbe() end
    assert(scenario == "roundtrip" or scenario == "trace")
    trace_mode = scenario == "trace"
    local long = LongBay()
    local short = OpenGround()
    -- Avoid spawning the short-route control on top of the first test stump.
    short.from, short.to = short.to, short.from
    print("FOLLOWTEST_BEGIN", "roundtrip", #TheWorld.topology.nodes, duration)
    local targets = { TWO_BAYS[1], TWO_BAYS[2], long }
    if trace_mode then
        PrintTerrain()
        RunPhase("native_clean", targets, 33, 0, true, false, function()
            RunPhase("experiment", targets, 165, 42, true, true, function()
                print("FOLLOWTEST_DONE", "trace")
            end)
        end)
        return
    end
    RunPhase("native_natural", targets, 55, 0, false, false, function()
        RunPhase("native_clean", targets, 55, 0, true, false, function()
            RunPhase("experiment", { targets[1], targets[2], long, short }, 165, 165, true, true, function()
                print("FOLLOWTEST_DONE", "roundtrip")
            end)
        end)
    end)
end

return Fixture
