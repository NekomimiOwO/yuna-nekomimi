local Layout = require("yuna_burrow_layout")
local L = require("yuna_strings").speech
local Environment = require("yuna_burrow_environment")
local BurrowStock = require("yuna_mole_burrow")
local CatRoutine = require("yuna_catcoon_routine")
local CatcoonBurrow = require("yuna_catcoon_burrow")
local Bond = require("yuna_catcoon_bond")
local Burrow = {}
local RESIDENT_PREFABS = { rabbithole = "rabbit", molehill = "mole", catcoonden = "catcoon" }
local GUEST_OPEN = "yuna_den_guest_open"
local GUEST_WINDOW = 10

local BOX = { minx = -3, miny = -3, maxx = 3, maxy = 3 }
-- Five full impassable tiles beyond even the longest gallery.
local BORDER = 7
local function IsVoid(id) return id == WORLD_TILES.IMPASSABLE end
-- At a cliff, IsPassableAtPoint can accept a point whose tile is IMPASSABLE.
-- Use the whole registered room, including its unpainted rim. Never reject
-- void tiles in general: other virtual rooms and the surface are unrelated.
local den_names = {}
local function InDen(x, z)
    local map = TheWorld.Map
    return map:GetTileAtPoint(x, 0, z) == WORLD_TILES.YUNA_BURROW
        or den_names[map:GetVirtualRoomSetNameAtPoint(x, 0, z)] == true
end

local function DenPlacement(point, player)
    local room = player ~= nil and player._yuna_den_exit or nil
    return (room ~= nil and room:value() ~= nil)
        or (point ~= nil and InDen(point.x, point.z))
end

function Burrow.BlockRecipePlacement(map)
    if map == nil or map.CanDeployRecipeAtPoint == nil or map._yuna_den_deploy_fn == map.CanDeployRecipeAtPoint then
        return
    end
    local can_place = map.CanDeployRecipeAtPoint
    local function wrapped(self, point, recipe, rotation, builder, ...)
        if DenPlacement(point, builder) then return false end
        return can_place(self, point, recipe, rotation, builder, ...)
    end
    map.CanDeployRecipeAtPoint = wrapped
    map._yuna_den_deploy_fn = wrapped
end

function Burrow.BlockBuilding(builder)
    local do_build = builder.DoBuild
    function builder:DoBuild(name, point, ...)
        local recipe = GetValidRecipe(name)
        if recipe ~= nil and recipe.placer ~= nil
            and DenPlacement(point or self.inst:GetPosition(), self.inst) then
            return false
        end
        return do_build(self, name, point, ...)
    end
end

function Burrow.BlockDeploying(component)
    local can_deploy = component.CanDeploy
    function component:CanDeploy(point, mouseover, deployer, ...)
        if DenPlacement(point, deployer) then return false end
        return can_deploy(self, point, mouseover, deployer, ...)
    end
end

-- Filter only weather-spawned frogs in the act of falling into a den.
-- The native scheduler continues normally for everyone on the surface.
function Burrow.FilterFrogRain(rain)
    local track = rain.StartTracking
    function rain:StartTracking(frog, ...)
        local x, y, z = frog.Transform:GetWorldPosition()
        local state = frog.sg and frog.sg.currentstate
        if y > 0 and state and state.name == "fall" and InDen(x, z) then
            frog:Remove()
            return
        end
        return track(self, frog, ...)
    end
end

local function DenPoint(pt)
    return pt ~= nil and InDen(pt.x, pt.z)
end

function Burrow.FilterBirdSpawns(spawner)
    local find = spawner.GetSpawnPoint
    spawner.GetSpawnPoint = function(self, pt, ...)
        if DenPoint(pt) then return end
        local result = find(self, pt, ...)
        if not DenPoint(result) then return result end
    end
    local function Guard(fn)
        return function(self, pt, ...)
            if not DenPoint(pt) then return fn(self, pt, ...) end
        end
    end
    spawner.SpawnBird = Guard(spawner.SpawnBird)
    spawner.SpawnBirdCorpse = Guard(spawner.SpawnBirdCorpse)
end

-- DST marks free ambient birds nonpersistent while birdspawner tracks them.
-- Entering inventory or dying ends tracking. Also protect traps and pilots.
local function AmbientBird(ent)
    if ent.persists ~= false or not ent:HasTag("bird") or ent._yuna_pilot
        or ent._yuna_airborne or ent:IsInLimbo() or ent.entity:GetParent()
        or not ent.sg or not ent.sg.sg or ent.sg.sg.name ~= "bird"
        or ent.sg:HasStateTag("trapped") or (ent.sg.currentstate and ent.sg.currentstate.name == "trapped") then
        return false
    end
    local c = ent.components
    return c.inventoryitem and not c.inventoryitem:IsHeld()
        and c.health and not c.health:IsDead()
        and not (c.follower and (c.follower.leader or c.follower.cached_player_leader_userid))
end

function Burrow.ConfigureBird(sg)
    local glide = sg.states.glide
    local retry = glide and glide.ontimeout
    if not retry then return end
    -- Enough time for bait to redirect the flight or for another source
    -- to spawn a bird directly. Only intercept a retry in a Yuna room.
    glide.ontimeout = function(inst, ...)
        local x, _, z = inst.Transform:GetWorldPosition()
        if InDen(x, z) and AmbientBird(inst) then
            inst:Remove()
            return
        end
        return retry(inst, ...)
    end
end

local function RoomName(i) return "YUNA_RABBIT_DEN_"..i end

-- Reserve names on both peers. The actual rooms only exist during visits.
function Burrow.Register()
    for i = 1, MAX_VIRTUALROOMSETS - 1 do
        local name = RoomName(i)
        den_names[name] = true
        VIRTUALROOM_BOUNDINGBOXES[name] = BOX
        VIRTUALROOMSETHASHTONAME[hash(name)] = name
        VIRTUALROOMSETNAMETOHASH[name] = hash(name)
    end
end

-- The rim is scanned lazily once per world, not once per entrance or tick.
-- Scores are only hints. Every reservation rechecks ground and other VRSs.
local function VoidBox(map, w, h, x, z, margin, test)
    local lx, lz = math.max(0, x - margin), math.max(0, z - margin)
    local hx, hz = math.min(w - 1, x + margin), math.min(h - 1, z + margin)
    return map:IsAreaTilesFiltered(lx, lz, hx - lx + 1, hz - lz + 1, test)
end

local function IndexRim(map, w, h)
    local slots = {}
    if w < 2 * BORDER + 1 or h < 2 * BORDER + 1 then return slots end
    local function add(x, z)
        if not VoidBox(map, w, h, x, z, BORDER, IsVoid) then return end
        local clearance = BORDER
        while clearance < 13 and VoidBox(map, w, h, x, z, clearance + 1, IsVoid) do
            clearance = clearance + 1
        end
        slots[#slots + 1] = { x = x, z = z, clearance = clearance,
            corner = math.min(x, w - 1 - x) + math.min(z, h - 1 - z) }
    end
    for x = 3, w - 4 do
        add(x, 3)
        add(x, h - 4)
    end
    for z = 4, h - 5 do
        add(3, z)
        add(w - 4, z)
    end
    table.sort(slots, function(a, b)
        if a.clearance ~= b.clearance then return a.clearance > b.clearance end
        return a.corner < b.corner
    end)
    return slots
end

local function IsIsolated(id)
    -- Neighbouring burrows can share a buffer, never a floor or a bounding box.
    return IsVoid(id) or id == WORLD_TILES.YUNA_BURROW
end

local function FreeSlot(manager)
    if manager == nil or manager.numbervirtualroomsets + 1 >= MAX_VIRTUALROOMSETS then return end
    local name
    for i = 1, MAX_VIRTUALROOMSETS - 1 do
        name = RoomName(i)
        if not manager:GetVirtualRoomSet(name) then break end
    end
    local map = TheWorld.Map
    local w, h = map:GetSize()
    local slots = TheWorld._yuna_den_slots
    if not slots then
        slots = IndexRim(map, w, h)
        TheWorld._yuna_den_slots = slots
    end
    for _, slot in ipairs(slots) do
        local x, z = slot.x, slot.z
        if not manager:WillBoundingBoxCollideAt(BOX, x, z)
            and VoidBox(map, w, h, x, z, 3, IsVoid)
            and VoidBox(map, w, h, x, z, BORDER, IsIsolated) then
            local cx, _, cz = map:GetTileCenterPoint(x, z)
            local objects = TheSim:FindEntities(cx, 0, cz, 17, nil, {"INLIMBO", "FX", "CLASSIFIED"})
            if #objects == 0 then return name, x, z end
        end
    end
end

local function Paint(exit, name, plan)
    local vrs = exit:AddComponent("virtualroomset")
    vrs:DeclareVirtualRoomSetName(name)
    vrs:SetDoNotRotateRooms(true)
    vrs:SetTeleportingOutProhibited(true)
    vrs:SetTeleportingIntoLobbyProhibited(true)
    vrs:SetRoomDefinitions({
        DeleteLayout = function() end,
        InitializeLayout = function(set)
            set:DeclareVirtualRoom("nest")
            set:MakeRoomGrueImmuneArea("nest")
        end,
        layouts = { nest = {} },
    })
    vrs:SetFindSafePlayerPointFrom(function() return exit.sx, 0, exit.sz end)
    vrs:DoInit()
    -- Use the native tile batch and room flags, without UnloadRoom which
    -- serializes and removes creatures (the resident must keep its GUID).
    vrs:ScanOriginalFloorTiles()
    vrs:SetCurrentRoomIndex(1)
    vrs:NewFloorTileBatch()
    for _, cell in ipairs(plan.cells) do
        vrs:SetFloorTileInBatch(cell.x, cell.z, WORLD_TILES.YUNA_BURROW)
    end
    vrs:ApplyFloorTileBatch()
    return vrs
end

local function Move(ent, x, z)
    if ent.Physics then
        ent.Physics:Stop()
        ent.Physics:Teleport(x, 0, z)
    else
        ent.Transform:SetPosition(x, 0, z)
    end
end

local function Inside(exit, ent)
    local x, _, z = ent.Transform:GetWorldPosition()
    return math.abs(x - exit.cx) < 14 and math.abs(z - exit.cz) < 14
end

local function Dust(target)
    local dust = SpawnPrefab("dirt_puff")
    if dust then dust.Transform:SetPosition(target.Transform:GetWorldPosition()) end
end

local function ClearResident(exit)
    local child = exit.resident
    if child then
        -- A stay point in a temporary room is not a surface destination.
        local profile = child.prefab == "catcoon" and CatcoonBurrow.IndoorStay(exit, child)
        if profile then
            profile.order, profile.x, profile.z = "follow", nil, nil
        end
        child._yuna_den_home = nil
        child._yuna_den_follow = nil
        child._yuna_den_running = nil
    end
    exit.resident = nil
    exit.resident_fleeing = nil
    exit.resident_exit_at = nil
end

local function IsResidentActiveTime(exit)
    if exit.hole.prefab == "molehill" then
        return TheWorld.state.iscaveday == false
    end
    return TheWorld.state.isday and not TheWorld.state.isspring
end

local function ScheduleResidentExit(exit)
    -- Reuse the same delay as each surface entrance.
    if exit.hole.prefab == "catcoonden" then
        local wait = CatRoutine.Wait(exit.resident._yuna_bond)
        exit.resident_exit_at = GetTime() + (wait or exit.hole.components.childspawner:GetTimeToNextSpawn())
        return
    end
    local mole = exit.hole.prefab == "molehill"
    exit.resident_exit_at = GetTime() + (mole and math.random(5, 20) or math.random(60, 180))
end

local function PlaceResident(exit, child)
    child:ClearBufferedAction()
    local x, z = exit.cx + exit.plan.nx, exit.cz + exit.plan.nz
    Move(child, x, z)
    if child.components.knownlocations then
        child.components.knownlocations:RememberLocation("home", Vector3(x, 0, z))
    end
    if child.prefab == "mole" then child:SetAbovePhysics() end
    child.sg:GoToState("idle")
    ClearResident(exit)
    exit.resident = child
    child._yuna_den_home = exit
    if child.prefab == "catcoon" or IsResidentActiveTime(exit) then ScheduleResidentExit(exit) end
end

local function PresentResident(exit)
    local hole = exit.hole
    if exit.closing or not hole:IsValid() then return end
    local spawner = hole.components.spawner
    if spawner == nil or not spawner:IsOccupied() then return end
    local child = spawner.child
    if child.prefab ~= RESIDENT_PREFABS[hole.prefab] or not child:IsValid() or child.components.health:IsDead() then return end

    -- Only take the existing, hidden child out of limbo. ReleaseChild can
    -- spawn a fresh rabbit or roll the Lucky Rabbit King's surface event.
    hole:RemoveChild(child)
    child:ReturnToScene()
    PlaceResident(exit, child)
end

local function CanResidentLeave(exit, child)
    if exit.closing or not exit.hole:IsValid()
        or (exit.hole.iscollapsed and exit.hole.iscollapsed:value())
        or exit.resident ~= child or not Inside(exit, child) or child:IsInLimbo()
        or child.components.health:IsDead() or (child.components.inventoryitem and child.components.inventoryitem:IsHeld())
        or child:HasTag("yuna_possessed")
        or child.sg:HasAnyStateTag("busy", "trapped", "frozen", "sleeping", "knockback", "electrocute") then
        return false
    end
    local spawner = exit.hole.components.spawner
    if child.prefab == "catcoon" then
        return CatcoonBurrow.CanLeave(exit, child)
    end
    return IsResidentActiveTime(exit) and spawner and spawner.child == child and not spawner:IsOccupied()
end

local function FindDenThreat(exit, child, radius)
    local threat
    local closest = radius * radius
    for player in pairs(exit.visitors) do
        if player:IsValid() and player:HasTag("scarytoprey")
            and not player:HasAnyTag("INLIMBO", "NOCLICK", "rabbitdisguise") then
            local distance = child:GetDistanceSqToInst(player)
            if distance <= closest then
                closest, threat = distance, player
            end
        end
    end
    return threat
end

local function FindCloseDenThreat(child)
    local exit = child._yuna_den_home
    if not exit or not exit:IsValid() or not CanResidentLeave(exit, child) then return end

    -- The stock close-range RunAway uses three units to notice a hunter.
    -- Remember the scare, so the rabbit retries once there is room to pass.
    local threat = FindDenThreat(exit, child, 3)
    if threat then exit.resident_fleeing = true end
    return threat
end

local function WantsToLeaveDen(child)
    local exit = child._yuna_den_home
    if not exit or not exit:IsValid() or not CanResidentLeave(exit, child) then return false end

    if child.prefab == "rabbit" and not exit.resident_fleeing and FindDenThreat(exit, child, 5) then
        exit.resident_fleeing = true
    end
    return exit.resident_fleeing or (exit.resident_exit_at and GetTime() >= exit.resident_exit_at)
end

local function LeaveDen(child)
    local exit = child._yuna_den_home
    local locomotor = child.components.locomotor
    local called = child.prefab == "catcoon" and child._yuna_travel and child._yuna_travel.kind == "follow"
    local radius = called and 1.6 or 1
    if called then
        -- A visitor beside the opening can block the approach in the narrow
        -- tunnel. Accept the entrance action just before that occupied space.
        for visitor in pairs(exit.visitors) do
            if visitor:IsValid() and visitor:IsNear(exit, 3.2) then radius = 3.2; break end
        end
    end
    if child:GetDistanceSqToInst(exit) > radius^2 then
        local run = called or exit.resident_fleeing == true
        if not locomotor.dest or child._yuna_den_running ~= run then
            child._yuna_den_running = run
            locomotor:GoToPoint(exit:GetPosition(), nil, run)
        end
        return
    end

    -- Find a passable landing next to the surface opening. Transfer the
    -- existing animal directly. ReleaseChild may create or replace one.
    local hole = exit.hole
    local spawner = hole.components.spawner
    local origin = hole:GetPosition()
    local radius = .5 + hole:GetPhysicsRadius(0) + child:GetPhysicsRadius(0)
    local offset = FindWalkableOffset(origin, math.random() * TWOPI, radius, 8, false, true,
        function(pt) return not TheWorld.Map:IsPointNearHole(pt) end)
    local landing = offset and origin + offset or origin
    if not TheWorld.Map:IsPassableAtPoint(landing:Get()) then return end

    locomotor:Stop()
    child:ClearBufferedAction()
    if child.prefab == "catcoon" then CatRoutine.Depart(child._yuna_bond) end
    ClearResident(exit)
    Move(child, landing.x, landing.z)
    if spawner ~= nil then
        spawner:CancelSpawning()
        spawner:TakeOwnership(child)
    elseif child.components.knownlocations ~= nil then
        -- A Catcoon stays in the existing childspawner's outside list
        -- during its visit to the room. Only its remembered position changes.
        child.components.knownlocations:RememberLocation("home", origin)
    end
    if child.prefab == "mole" then child:SetAbovePhysics() end
    child.sg:GoToState("idle")
    Dust(exit)
    Dust(hole)
end

function Burrow.StepCalledResident(child)
    local exit = child._yuna_den_home
    if exit and exit:IsValid() and CanResidentLeave(exit, child) then LeaveDen(child) end
end

function Burrow.ConfigureRabbitBrain(brain)
    local child = brain.inst
    local root = brain.bt.root
    local leave = WhileNode(function() return WantsToLeaveDen(child) end, "Leave burrow",
        ActionNode(function() LeaveDen(child) end, "Cross burrow opening"))
    -- Use the rabbit's normal close-range dodge before trying the opening.
    -- Its terrain-aware sidestep also clears the locomotor's old destination.
    local dodge = RunAway(child, { getfn = FindCloseDenThreat }, 3, 6)
    dodge.parent = root
    leave.parent = root
    local index = math.min(3, #root.children + 1)
    table.insert(root.children, index, dodge)
    table.insert(root.children, index + 1, leave)
end

function Burrow.ConfigureMoleBrain(brain)
    local child = brain.inst
    local root = brain.bt.root
    -- Keep the native panic nodes. While visiting the nest, there is no
    -- surface home to walk to and no reason to dig a new one underground.
    local stay = WhileNode(function()
        local exit = child._yuna_den_home
        return exit ~= nil and exit:IsValid() and exit.resident == child
    end, "In mole burrow", PriorityNode({
        WhileNode(function() return child.flee == true end, "Flee",
            RunAway(child, "scarytoprey", 3, 6)),
        WhileNode(function() return WantsToLeaveDen(child) end, "Leave burrow",
            ActionNode(function() LeaveDen(child) end, "Cross burrow opening")),
        WhileNode(function()
            return not child.sg:HasStateTag("busy")
                and GetTime() > child.last_above_time + child.peek_interval
        end, "Peek", DoAction(child, function()
            return BufferedAction(child, nil, ACTIONS.MOLEPEEK)
        end, "Peek", false)),
        Wander(child, function()
            local exit = child._yuna_den_home
            if exit and exit:IsValid() then
                return Vector3(exit.cx + exit.plan.nx * .76, 0, exit.cz + exit.plan.nz * .76)
            end
        end, 2),
    }, .25))
    stay.parent = root
    table.insert(root.children, math.min(3, #root.children + 1), stay)
end

function Burrow.ConfigureCatcoonBrain(brain)
    local child = brain.inst
    local root = brain.bt.root
    local function GetDen(child)
        local exit = child._yuna_den_home
        return exit and exit:IsValid() and exit.resident == child and exit or nil
    end
    local stay = WhileNode(function() return GetDen(child) ~= nil end, "In hollow stump", PriorityNode({
        WhileNode(function() return WantsToLeaveDen(child) end, "Leave visited hollow stump",
            ActionNode(function() LeaveDen(child) end, "Cross hollow stump opening")),
        Wander(child, function()
            local exit = GetDen(child)
            return exit and CatcoonBurrow.RestPoint(exit)
        end, 2.2),
    }, .25))
    stay.parent = root
    -- Keep panic, hairballs and combat above wandering in the trunk.
    table.insert(root.children, math.min(6, #root.children + 1), stay)
end

-- Approximate the walk home for a sleeping resident outside a visited
-- burrow. An awake resident always runs its own AI.
local RESIDENT_RETURN_RANGE = 24
local RESIDENT_TRAP_TAGS = { "trap" }
local RESIDENT_TRAP_EXCLUDE = { "INLIMBO", "trapsprung" }

local function IsResidentPathClear(child, hole)
    local x, y, z = child.Transform:GetWorldPosition()
    local hx, hy, hz = hole.Transform:GetWorldPosition()
    if hole.prefab == "catcoonden" then
        -- The stump itself blocks walking. Check the approach up to its edge.
        local distance = math.sqrt((hx - x)^2 + (hz - z)^2)
        local reach = hole:GetPhysicsRadius(0) + child:GetPhysicsRadius(0) + .25
        if distance <= reach then return true end
        hx = hx + (x - hx) * reach / distance
        hz = hz + (z - hz) * reach / distance
    end
    if not TheWorld.Pathfinder:IsClear(x, y, z, hx, hy, hz, child.components.locomotor.pathcaps) then
        return false
    end
    local dx, dz = hx - x, hz - z
    local length_sq = dx * dx + dz * dz
    local radius = math.sqrt(length_sq) * .5 + 2
    for _, inst in ipairs(TheSim:FindEntities((x + hx) * .5, 0, (z + hz) * .5, radius,
        RESIDENT_TRAP_TAGS, RESIDENT_TRAP_EXCLUDE)) do
        local trap = inst.components.trap
        if trap and child:HasTag(trap.targettag) then
            local tx, _, tz = inst.Transform:GetWorldPosition()
            local t = length_sq > 0 and math.clamp(((tx - x) * dx + (tz - z) * dz) / length_sq, 0, 1) or 0
            if inst:GetDistanceSqToPoint(x + t * dx, 0, z + t * dz) <= trap.range * trap.range then
                return false
            end
        end
    end
    return true
end

local function CheckResidentReturn(exit)
    local hole = exit.hole
    local spawner = hole:IsValid() and hole.components.spawner
    local child = spawner and spawner.child
    if hole:IsValid() and hole.prefab == "catcoonden" then
        local childspawner = hole.components.childspawner
        child = childspawner and next(childspawner.childrenoutside)
        -- The owner may enter before the surface AI finishes its trip.
        if child and child:IsValid() and child:IsAsleep() then CatRoutine.Outside(child) end
        local order = child and child._yuna_bond and child._yuna_bond.collar and child._yuna_bond.collar.order
        local free_return = order == nil or order == "free"
        if child and not (child._yuna_homebound or (free_return and (child.raining or child.components.inventory:IsFull()))) then
            child = nil
        end
    end
    local home = child and child.components.homeseeker
    if not home or home:GetHome() ~= hole or child.prefab ~= RESIDENT_PREFABS[hole.prefab] or not child:IsValid()
        or (spawner and spawner:IsOccupied()) or child == exit.resident or child:IsInLimbo() or not child:IsAsleep()
        or child.components.health:IsDead() or (child.components.inventoryitem and child.components.inventoryitem:IsHeld())
        or child:HasTag("yuna_possessed") or child.sg:HasAnyStateTag("trapped", "frozen")
        or child:GetDistanceSqToInst(hole) > RESIDENT_RETURN_RANGE * RESIDENT_RETURN_RANGE then
        exit.returning_resident = nil
        return
    end
    local now = GetTime()
    if exit.returning_resident ~= child then
        exit.returning_resident = child
        exit.resident_return_at = now + math.max(1, home:GetHomeDirectTravelTime())
    elseif now >= exit.resident_return_at then
        exit.returning_resident = nil
        if IsResidentPathClear(child, hole) then
            -- Use the stock action so moles deposit what they are carrying
            -- before onoccupied brings the same animal inside.
            ACTIONS.GOHOME.fn(BufferedAction(child, hole, ACTIONS.GOHOME))
        end
    end
end

local function OnCatcoonRainChanged(exit, raining)
    local child = exit.resident
    if raining and child and child:IsValid() and child._yuna_den_running ~= nil
        and not child:HasTag("yuna_possessed") and not CatcoonBurrow.CanLeave(exit, child) then
        child._yuna_den_running = nil
        child.components.locomotor:Stop()
    end
end

local function OnResidentDayChanged(exit)
    if IsResidentActiveTime(exit) then
        if exit.resident_return_task then
            exit.resident_return_task:Cancel()
            exit.resident_return_task = nil
        end
        exit.returning_resident = nil
        if exit.resident and not exit.resident_exit_at then ScheduleResidentExit(exit) end
    else
        exit.resident_exit_at = nil
        exit.resident_fleeing = nil
        local child = exit.resident
        if child and child:IsValid() and child._yuna_den_running ~= nil and not child:HasTag("yuna_possessed") then
            child._yuna_den_running = nil
            child.components.locomotor:Stop()
        end
        if not exit.resident_return_task then
            exit.resident_return_task = exit:DoPeriodicTask(1, CheckResidentReturn, 0)
        end
    end
end

local function ReturnResident(exit)
    local hole, child = exit.hole, exit.resident
    ClearResident(exit)
    if not child or not child:IsValid() or child:IsInLimbo() or child.components.health:IsDead()
        or (child.components.inventoryitem and child.components.inventoryitem:IsHeld())
        or not Inside(exit, child) then return end
    if child.prefab == "catcoon" then
        local spawner = not exit.dug and hole and hole:IsValid() and hole.components.childspawner
        if spawner and spawner.childrenoutside[child] then
            ACTIONS.GOHOME.fn(BufferedAction(child, hole, ACTIONS.GOHOME))
        elseif child.components.knownlocations then
            child.components.knownlocations:ForgetLocation("home")
        end
        return
    end

    local spawner = hole and hole:IsValid() and hole.components.spawner
    if exit.dug or not spawner then
        if child.components.knownlocations then child.components.knownlocations:ForgetLocation("home") end
        if child.prefab == "mole" then
            child.needs_home_time = GetTime()
            child:PushEvent("molehill_dug_up")
        end
    elseif spawner.child == child and not child.sg:HasStateTag("trapped") then
        child:ClearBufferedAction()
        if child.components.knownlocations then
            child.components.knownlocations:RememberLocation("home", hole:GetPosition())
        end
        if child.prefab == "mole" then child.components.inventory:TransferInventory(hole) end
        spawner:GoHome(child)
    end
end

local function ClearFloor(exit)
    ReturnResident(exit)
    BurrowStock.RestoreStock(exit, Inside)
    -- Nothing persistent, including dropped loot, may be stranded in the void.
    local found = TheSim:FindEntities(exit.cx, 0, exit.cz, 20, nil,
            {"INLIMBO", "CLASSIFIED", "FX"})
    for i = 1, table.maxn(found) do
        local ent = found[i]
        if ent ~= nil and ent ~= exit and ent:IsValid() and not ent.entity:GetParent() and Inside(exit, ent) then
            -- Last visitor can leave before the first glide timeout.
            if AmbientBird(ent) then
                ent:Remove()
            else
                Move(ent, exit.sx, exit.sz)
                if ent.SnapCamera then ent:SnapCamera() end
            end
        end
    end
    local vrs = exit.components.virtualroomset
    if vrs then
        for player in pairs(vrs.players) do
            if player:IsValid() then vrs:OnPlayerLeft(player) end
        end
        vrs:SetCurrentRoomIndex(0)
        vrs:NewFloorTileBatch()
        vrs:ApplyFloorTileBatch()
    else
        -- The world's tiles outlive a server restart. Only undo the cells
        -- painted on verified impassable ground in that particular snapshot.
        local map = TheWorld.Map
        local tx, ty = map:GetTileCoordsAtPoint(exit.cx, 0, exit.cz)
        for _, cell in ipairs(exit.plan.cells) do
            map:SetTile(tx + cell.x, ty + cell.z, WORLD_TILES.IMPASSABLE)
        end
    end
end

local function Close(exit)
    if exit.closing then return end
    exit.closing = true
    if exit.resident_return_task then exit.resident_return_task:Cancel() end
    if exit.resident_day_state then
        exit:StopWatchingWorldState(exit.resident_day_state, OnResidentDayChanged)
    end
    if exit.hole and exit.hole.prefab == "catcoonden" then
        exit:StopWatchingWorldState("israining", OnCatcoonRainChanged)
    end
    local hole = exit.hole
    if hole and hole:IsValid() and hole._yuna_exit == exit then
        hole._yuna_exit = nil
        local spawner = hole.components.spawner
        if spawner and spawner.onoccupied == exit.occupied then
            spawner:SetOnOccupiedFn(exit.oldoccupied)
        elseif hole.prefab == "catcoonden" and hole.components.childspawner then
            CatcoonBurrow.Close(exit, hole.components.childspawner)
        end
    end
    exit.components.raindome:Disable()
    ClearFloor(exit)
    -- DST shifts the manager's array on deletion without reindexing the
    -- remaining sets. Keep simultaneous visits safe in either closing order.
    local manager = TheWorld.components.virtualroommanager
    exit:Remove()
    if manager ~= nil then
        for i = 1, manager.numbervirtualroomsets do
            manager.virtualroomsets[i].roomsetindex = i
        end
    end
end

-- FocalPoint resets the camera to defaults when a projection ends. Hold the
-- visitor's framing across those resets without changing global camera limits.
local function CloseView(player)
    local view = player._yuna_den_view
    if not view then return end
    player._yuna_den_view = nil
    Environment.Stop(player, view)
    local cam = view.camera
    cam:RemoveListener(view)
    cam:SetDistance(view.distance)
    local pan, heading = cam:GetGains()
    cam:SetGains(pan, heading, view.gain)
    if TheWorld ~= nil then TheWorld:PushEvent("yuna_den_view_changed") end
end

local function RefreshView(player)
    if player ~= ThePlayer then return end
    local exit = player._yuna_den_exit:value()
    local view = player._yuna_den_view
    if not exit or not exit:IsValid() then
        CloseView(player)
        return
    end
    if not view then
        local cam = TheCamera
        local pan, heading, gain = cam:GetGains()
        view = { camera = cam, distance = cam:GetDistance(), gain = gain }
        player._yuna_den_view = view
        local distance = math.min(18, view.distance)
        function view.HoldZoom()
            if player ~= ThePlayer or not view.exit:IsValid() then
                CloseView(player)
                return
            end
            Environment.Update(player, view)
            if cam:GetDistance() ~= distance then cam:SetDistance(distance) end
        end
        cam:SetGains(pan, heading, 3)
        cam:AddListener(view, view.HoldZoom)
    end
    view.exit = exit
    Environment.Start(player, view)
    view.HoldZoom()
    if TheWorld ~= nil then TheWorld:PushEvent("yuna_den_view_changed") end
end

function Burrow.AttachView(player)
    player:ListenForEvent("yunadenviewdirty", RefreshView)
    player:ListenForEvent("playeractivated", RefreshView)
    player:ListenForEvent("playerdeactivated", CloseView)
    player:ListenForEvent("onremove", CloseView)
end

-- An observer can receive Yuna before the remote room entity. Replicate
-- icon visibility separately so it never depends on resolving the exit.
local function UpdateMapIcon(player)
    player.MiniMapEntity:SetEnabled(not player._yuna_den_map_hidden:value())
end

function Burrow.AttachMapIcon(player)
    player._yuna_den_map_hidden = net_bool(player.GUID, "yuna.den_map_hidden", "yunadenmapdirty")
    player:ListenForEvent("yunadenmapdirty", UpdateMapIcon)
    player:DoTaskInTime(0, UpdateMapIcon)
end

local function SetMapHidden(player, hidden)
    player._yuna_den_map_hidden:set(hidden)
    UpdateMapIcon(player)

    local revealable = player.components.maprevealable
    if revealable then
        if not hidden then
            -- Recheck nearby revealers after returning to the surface.
            revealable:Refresh()
        end
        revealable:RefreshRevealSources()
    end
end

-- The burrow should not explore or reveal the room's backing tiles on the
-- surface map. Death already suspends exploration until the native revival.
local function SetUnderground(player, inside)
    SetMapHidden(player, inside)
    local classified = player.player_classified
    if classified and classified.MapExplorer and (inside or not player.components.health:IsDead()) then
        classified.MapExplorer:EnableUpdate(not inside)
    end
    local controller = player.components.playercontroller
    if controller and controller.classified ~= nil then
        if inside and controller.can_use_map then
            player._yuna_restore_map = true
            controller:SetCanUseMap(false)
        elseif not inside and player._yuna_restore_map then
            player._yuna_restore_map = nil
            controller:SetCanUseMap(true)
        end
    end
    -- Identity, not the layout seed, determines which room belongs to this client.
    player._yuna_den_exit:set(inside and player._yuna_burrow or nil)
    -- On the host the net value changes immediately. Notify the local listeners
    -- here as well as relying on the replicated dirty event on remote clients.
    player:PushEvent("yunadenviewdirty")
end

local function PauseFollowerLeashing(player)
    local leader = player.components.leader
    if leader == nil then return end
    for follower in pairs(leader.followers) do
        if follower:IsValid() and follower.components.follower ~= nil then
            follower.components.follower:StopLeashing()
        end
    end
end

local function ResumeFollowerLeashing(player)
    local leader = player.components.leader
    if leader == nil then return end
    for follower in pairs(leader.followers) do
        if follower:IsValid() and follower.components.follower ~= nil then
            follower.components.follower:StartLeashing()
            if follower:IsAsleep() and not follower.components.follower.noleashing then
                follower:PushEvent("entitysleep")
            end
        end
    end
end

function Burrow.BlockFollowerPorting(follower)
    local start = follower.StartLeashing
    if start == nil then return end
    follower.StartLeashing = function(self, ...)
        if self.leader ~= nil and self.leader._yuna_burrow ~= nil then
            self:StopLeashing()
            return
        end
        return start(self, ...)
    end
end

local function BringFollowingCatcoon(exit, player)
    local hole = exit.hole
    if exit.closing or exit.resident ~= nil or not hole or not hole:IsValid()
        or hole.prefab ~= "catcoonden" then return end
    local spawner = hole.components.childspawner
    local leader = player.components.leader
    if spawner == nil or leader == nil then return end
    for cat in pairs(leader.followers) do
        if cat:IsValid() and cat.prefab == "catcoon" and spawner.childrenoutside[cat]
            and not cat:IsInLimbo() and not cat._yuna_pilot and not cat._yuna_move
            and not cat._yuna_den_home and not cat._yuna_homebound
            and cat.components.health and not cat.components.health:IsDead()
            and cat:GetDistanceSqToInst(hole) <= RESIDENT_RETURN_RANGE * RESIDENT_RETURN_RANGE then
            local bond = cat._yuna_bond
            local profile = bond and bond.collar
            if not (bond and bond.retreating)
                and (not profile or profile.order == "follow") then
                if hole.CacheItemsAtHome then hole:CacheItemsAtHome(cat) end
                PlaceResident(exit, cat)
                cat._yuna_den_follow = player
                return
            end
        end
    end
end

local function ReleaseFollowingCatcoon(exit, player)
    local child = exit and exit.resident
    if not child or not child:IsValid() or child.prefab ~= "catcoon"
        or child:IsInLimbo() or child._yuna_pilot or child._yuna_homebound
        or not child.components.health or child.components.health:IsDead()
        or not Inside(exit, child) then return end
    local bond = child._yuna_bond
    local profile = bond and bond.collar
    if (bond and bond.retreating) or (profile and profile.order ~= "follow") then
        child._yuna_den_follow = nil
        return
    end
    if child._yuna_den_follow ~= player
        and not (bond ~= nil and bond.owner == player.userid
            and profile ~= nil and profile.order == "follow") then
        return
    end
    local hole = exit.hole
    local origin = hole and hole:IsValid() and hole:GetPosition() or Vector3(exit.sx, 0, exit.sz)
    local radius = hole and hole:IsValid() and (.5 + hole:GetPhysicsRadius(0) + child:GetPhysicsRadius(0)) or 1
    local offset = FindWalkableOffset(origin, math.random() * TWOPI, radius, 8, false, true,
        function(pt) return not TheWorld.Map:IsPointNearHole(pt) end)
    local landing = offset and origin + offset or origin
    if child.components.locomotor then child.components.locomotor:Stop() end
    child:ClearBufferedAction()
    ClearResident(exit)
    Move(child, landing.x, landing.z)
    if child.components.knownlocations then
        child.components.knownlocations:RememberLocation("home", origin)
    end
    child.sg:GoToState("idle")
    if hole and hole:IsValid() then Dust(hole) end
    if player:IsValid() and not player:HasTag("playerghost") then
        Bond.MaintainLoyalty(child, player)
    end
end

local function Leave(player, removing)
    local exit = player._yuna_burrow
    if exit == nil then return end
    Environment.Shelter(player, exit, false)
    player._yuna_burrow = nil
    exit.visitors[player] = nil
    if exit:IsValid() and exit.components.virtualroomset ~= nil then
        exit.components.virtualroomset:OnPlayerLeft(player)
    end
    if not removing then
        if player.prefab == "yuna" and player._projection then require("yuna_projection").Return(player) end
        if Inside(exit, player) then
            Move(player, exit.sx, exit.sz)
            player:SnapCamera()
        end
        SetUnderground(player, false)
        ReleaseFollowingCatcoon(exit, player)
        ResumeFollowerLeashing(player)
    end
    if not next(exit.visitors) then Close(exit) end
end

local function Open(hole)
    if hole._yuna_exit and hole._yuna_exit:IsValid() then return hole._yuna_exit end
    local name, tx, ty = FreeSlot(TheWorld.components.virtualroommanager)
    if not name then return end
    local exit = SpawnPrefab("yuna_burrow_exit")
    if not exit then return end
    local sx, _, sz = hole.Transform:GetWorldPosition()
    local seed = hole._yuna_house and hole._yuna_house.seed or Layout.Seed(sx, sz)
    local cx, _, cz = TheWorld.Map:GetTileCenterPoint(tx, ty)
    exit.Transform:SetPosition(cx, 0, cz)
    exit.cx, exit.cz, exit.sx, exit.sz = cx, cz, sx, sz
    local is_catcoonden = hole.prefab == "catcoonden"
    local is_molehill = hole.prefab == "molehill"
    exit.hole, exit.visitors, exit.plan = hole, {}, Layout.Make(seed, is_catcoonden)
    exit._catcoonden:set(is_catcoonden)
    exit._molehill:set(is_molehill)
    exit._layoutseed:set(seed)
    local vrs = Paint(exit, name, exit.plan)
    Environment.Open(exit)
    hole._yuna_exit = exit
    if is_catcoonden then
        CatcoonBurrow.Open(exit, PlaceResident)
        exit:WatchWorldState("israining", OnCatcoonRainChanged)
        exit.resident_return_task = exit:DoPeriodicTask(1, CheckResidentReturn, 0)
    else
        -- A resident can also run home while somebody is waiting below.
        local spawner = hole.components.spawner
        exit.oldoccupied = spawner.onoccupied
        exit.occupied = function(inst, child)
            if exit.oldoccupied then exit.oldoccupied(inst, child) end
            exit:DoTaskInTime(0, PresentResident)
        end
        spawner:SetOnOccupiedFn(exit.occupied)
        PresentResident(exit)
        exit.resident_day_state = is_molehill and "iscaveday" or "isday"
        exit:WatchWorldState(exit.resident_day_state, OnResidentDayChanged)
        OnResidentDayChanged(exit)
    end
    if is_molehill or is_catcoonden then BurrowStock.Open(exit) end
    exit:ListenForEvent("onremove", function()
        exit.dug = true
        for player in pairs(exit.visitors) do Leave(player) end
        Close(exit)
    end, hole)
    -- Native VRS rules deny ordinary teleports. Also catch walk-ins by
    -- flyers, ghosts or mods that bypass those rules, outside the update loop.
    vrs:SetOnPlayerAdded(function(_, _, player)
        if not exit.visitors[player] then
            exit:DoTaskInTime(0, function()
                if player:IsValid() and not exit.visitors[player] and Inside(exit, player) then
                    local home = player._yuna_burrow
                    Move(player, home and home.cx or exit.sx, home and home.cz or exit.sz)
                    player:SnapCamera()
                end
            end)
        end
    end)
    -- A nonstandard teleport or another mod can move a visitor out.
    vrs:SetOnPlayerRemoved(function(_, _, player)
        if exit.visitors[player] then
            exit:DoTaskInTime(0, function()
                if exit.visitors[player] and not Inside(exit, player) then Leave(player) end
            end)
        end
    end)
    return exit
end

function Burrow.SaveExit(exit, data)
    -- The visit is temporary. Persist only enough to undo the terrain and
    -- return the actual resident / loot when the world is loaded again.
    data.virtualroomset = nil
    data.sx, data.sz, data.seed = exit.sx, exit.sz, exit._layoutseed:value()
    data.catcoonden = exit._catcoonden:value() or nil
    if exit.hole and exit.hole:IsValid() then
        data.hole = exit.hole.GUID
        local refs = { data.hole }
        if exit.resident and exit.resident:IsValid() and not exit.resident:IsInLimbo() then
            data.resident = exit.resident.GUID
            table.insert(refs, data.resident)
        end
        BurrowStock.SaveStock(exit, data, refs, Inside)
        return refs
    end
end

function Burrow.LoadExit(exit, ents, data)
    if not data or not data.seed or not data.sx or not data.sz then
        exit:DoTaskInTime(0, exit.Remove)
        return
    end
    local cx, _, cz = exit.Transform:GetWorldPosition()
    exit.cx, exit.cz, exit.sx, exit.sz = cx, cz, data.sx, data.sz
    exit.plan = Layout.Make(data.seed, data.catcoonden)
    exit.hole = ents[data.hole] and ents[data.hole].entity
    exit.resident = ents[data.resident] and ents[data.resident].entity
    BurrowStock.LoadStock(exit, ents, data.mole_stock)
    -- Wait for the spawner's own LoadPostPass to re-establish ownership.
    exit:DoTaskInTime(0, Close)
end

function Burrow.AttachPlayer(inst)
    local revealable = inst.components.maprevealable
    if revealable then
        -- The compass and other revealers use separate tracking entities.
        -- Remove existing proxies before the move and defer new ones
        -- underground. Keep the sources so their normal rules resume on exit.
        local refresh = revealable.RefreshRevealSources
        function revealable:RefreshRevealSources()
            if inst._yuna_den_map_hidden:value() then
                self:StopRevealing()
                self:StopPrivateRevealing()
            else
                return refresh(self)
            end
        end
    end

    -- User sessions are saved separately from the world, including on logout.
    -- A closed room slot can immediately be reused by a different rabbit hole.
    local getrecord = inst.GetSaveRecord
    inst.GetSaveRecord = function(player, ...)
        local record, refs = getrecord(player, ...)
        local exit = player._yuna_burrow
        if exit and Inside(exit, player) then
            record.x, record.y, record.z = exit.sx, nil, exit.sz
        end
        return record, refs
    end
    inst:ListenForEvent("death", function(player) Leave(player) end)
    inst:ListenForEvent("onremove", function(player) Leave(player, true) end)
end

function Burrow.AttachGuest(inst)
    if inst._yuna_den_exit then return end
    inst._yuna_den_exit = net_entity(inst.GUID, "yuna.den_exit", "yunadenviewdirty")
    Burrow.AttachMapIcon(inst)
    if not TheNet:IsDedicated() then Burrow.AttachView(inst) end
    if TheWorld.ismastersim then Burrow.AttachPlayer(inst) end
end

local function IsEntrance(target)
    return target ~= nil and target:IsValid() and RESIDENT_PREFABS[target.prefab] ~= nil
        and not target:HasTag("burnt") and not target:HasTag("fire")
        and not (target.iscollapsed and target.iscollapsed:value())
end

local function Available(player, target, already_admitted)
    if player.prefab ~= "yuna" and (not player:HasTag("player") or not player._yuna_den_exit) then return false end
    if player:HasAnyTag("playerghost", "riding", "heavy") or not target or not target:IsValid() then return false end
    local current = player._yuna_den_exit and player._yuna_den_exit:value()
    if target.prefab == "yuna_burrow_exit" then return current == target end
    return current == nil and IsEntrance(target)
        and (player.prefab == "yuna" or already_admitted or target:HasTag(GUEST_OPEN))
end

function Burrow.Collect(target, player, actions, right)
    if right and Available(player, target) then
        if target.prefab == "catcoonden" then
            table.insert(actions, ACTIONS.YUNA_ENTER_STUMP)
        else
            table.insert(actions, RESIDENT_PREFABS[target.prefab] ~= nil and ACTIONS.YUNA_ENTER_DEN or ACTIONS.YUNA_EXIT_DEN)
        end
    end
end

local function Allowed(player, target, already_admitted)
    if not Available(player, target, already_admitted) or (player.prefab == "yuna" and player._projection)
        or player.components.health:IsDead()
        or player.components.rider:IsRiding() or player.components.inventory:IsHeavyLifting()
        or player:GetDistanceSqToInst(target) > 3 * 3 then return false end
    if RESIDENT_PREFABS[target.prefab] ~= nil then
        local burnable = target.components.burnable
        return player._yuna_burrow == nil
            and (target.components.spawner ~= nil or target.components.childspawner ~= nil)
            and (not burnable or not burnable:IsBurning())
    end
    return player._yuna_burrow == target
end

function Burrow.AttachGuestPicker(picker, player)
    if player.prefab ~= "yuna" then return end
    local get_right = picker.GetRightClickActions
    function picker:GetRightClickActions(position, target, ...)
        local controller = player.components.playercontroller
        -- The client selects the action with Shift. The native click RPC
        -- sends that action code, so the server can select and revalidate it
        -- without relying on the host's keyboard or a rebound modifier.
        local open_requested = (TheWorld.ismastersim and CLIENT_REQUESTED_ACTION == ACTIONS.YUNA_OPEN_DEN)
            or (player == ThePlayer and not TheNet:IsDedicated() and TheInput:IsKeyDown(KEY_SHIFT))
        if open_requested and not self.disable_right_click and not player.checkingmapactions and IsEntrance(target)
            and Available(player, target) and controller and not controller:IsAOETargeting()
            and not player.replica.inventory:GetActiveItem() then
            local actions = self:SortActionList({ ACTIONS.YUNA_OPEN_DEN }, target)
            if #actions > 0 then return actions end
        end
        return get_right(self, position, target, ...)
    end
end

local function CloseGuestWindow(target)
    target._yuna_guest_window = nil
    target:RemoveTag(GUEST_OPEN)
end

function Burrow.OpenForGuests(act)
    local player, target = act.doer, act.target
    if player.prefab ~= "yuna" or not IsEntrance(target) or not Allowed(player, target) then return false end
    if target._yuna_guest_window then target._yuna_guest_window:Cancel() end
    target:AddTag(GUEST_OPEN)
    target._yuna_guest_window = target:DoTaskInTime(GUEST_WINDOW, CloseGuestWindow)
    Dust(target)
    return true
end

function Burrow.Start(act)
    local player, target = act.doer, act.target
    if player.sg.currentstate.name ~= "jumpin_pre" or not Allowed(player, target) then
        player.sg:GoToState("idle")
        return false
    end
    player.sg:GoToState("yuna_burrow_dive", target)
    return true
end

local function Arrive(player)
    local target = player.sg.statemem.target
    -- Start already admitted the jumper on the server. Expiration during
    -- the animation cannot leave that player outside or trap them below.
    if Allowed(player, target, true) then
        if RESIDENT_PREFABS[target.prefab] ~= nil then
            local exit = Open(target)
            if exit then
                exit.visitors[player] = true
                player._yuna_burrow = exit
                PauseFollowerLeashing(player)
                BringFollowingCatcoon(exit, player)
                Environment.Shelter(player, exit, true)
                SetUnderground(player, true)
                exit.components.virtualroomset:TeleportEntities({player}, exit.cx, 0, exit.cz, 0)
                player:ForceFacePoint(exit.cx + exit.plan.nx, 0, exit.cz + exit.plan.nz)
                Dust(exit)
            else
                player.components.talker:Say(L.den_blocked)
            end
        else
            local hole = target.hole
            Leave(player)
            if hole and hole:IsValid() then Dust(hole) end
        end
    end
    player.sg:GoToState("jumpout")
end

-- jumpin_pre is a predicted stock state on both peers. Aim the leap at the
-- actual opening, kick up earth and fade only during the underground crossing.
Burrow.state = State{
    name = "yuna_burrow_dive",
    tags = { "doing", "busy", "nopredict", "nomorph", "jumping" },
    onenter = function(player, target)
        player.components.locomotor:Stop()
        player.sg.statemem.target = target
        player:ForceFacePoint(target.Transform:GetWorldPosition())
        player.AnimState:PlayAnimation("jump")
        player.Physics:SetMotorVel(math.sqrt(player:GetDistanceSqToInst(target)) / (14 * FRAMES), 0, 0)
        player.sg:SetTimeout(22 * FRAMES)
    end,
    timeline = {
        TimeEvent(12 * FRAMES, function(player)
            local target = player.sg.statemem.target
            if target:IsValid() then Dust(target) end
            player.SoundEmitter:PlaySound("dontstarve/movement/bodyfall_dirt")
        end),
        TimeEvent(14 * FRAMES, function(player)
            player.Physics:Stop()
            player.sg.statemem.fading = true
            player:ScreenFade(false, .2)
        end),
    },
    ontimeout = Arrive,
    onexit = function(player)
        player.Physics:Stop()
        if player.sg.statemem.fading then player:ScreenFade(true, .3) end
    end,
}

return Burrow
