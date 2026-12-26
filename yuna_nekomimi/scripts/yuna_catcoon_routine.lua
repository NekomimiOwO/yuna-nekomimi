local Routine = {}
local DAY = TUNING.TOTAL_DAY_TIME
local MOODS = { "resentful", "wary", "comfortable", "attached", "loyal", "spiritual" }
local REST = { {150,240}, {90,150}, {60,90}, {30,60}, {15,30} }
local OUTSIDE = { 30, 150, 105, 120, 150, 180 }

local function Now()
    if TheWorld and TheWorld.ListenForEvent and not TheWorld._yuna_cycle_watch then
        TheWorld._yuna_cycle_watch = true
        TheWorld:ListenForEvent("ms_cyclecomplete", function(world, cycles)
            if type(cycles) == "number" then world._yuna_pending_cycle = cycles end
        end)
    end
    local cycles = TheWorld.state.cycles or 0
    local time = TheWorld.state.time or 0
    local pending = TheWorld and TheWorld._yuna_pending_cycle
    if pending ~= nil then
        if cycles >= pending then
            TheWorld._yuna_pending_cycle = nil
        elseif time < .5 then
            cycles = pending
        end
    end
    return (cycles + time) * DAY
end
Routine.Now = Now

local function Rank(trust)
    return math.clamp(math.floor((trust or 0) / 20) + 1, 1, #MOODS)
end

function Routine.Tier(trust)
    return MOODS[Rank(trust)]
end

-- Use the owner's active age for care, world time for the animal's itinerary.
function Routine.Care(record, age)
    if record.contentment == nil then
        -- Migrate the old three-day meter once, keeping the displayed level.
        record.contentment = math.max(0, 100 - math.max(0, age - record.fed) * 100 / (3 * DAY))
    end
    local elapsed = math.max(0, age - (record.care_age or age))
    record.care_age = age
    record.contentment = math.max(0, record.contentment - elapsed * 10 / DAY)
    return math.ceil(record.contentment - .000001)
end

function Routine.Add(record, amount)
    record.contentment = math.min(100, record.contentment + amount)
end

function Routine.RestSeconds(record)
    local range = REST[1 + math.min(4, math.floor((record.contentment or 100) / 20))]
    -- Low trust favours longer rests within the same satisfaction band.
    return math.floor(range[1] + (range[2] - range[1]) * (.5 * math.random() + .5 * (1 - record.trust / 100)))
end

function Routine.Arrive(bond)
    if not bond.rest_until then
        bond.rest_until = Now() + Routine.RestSeconds(bond.players[bond.owner])
    end
    bond.trip_at = nil
end

function Routine.Shelter(bond)
    bond.rest_until = math.max(bond.rest_until or 0, Now() + 30)
    bond.trip_at = nil
end

function Routine.Recover(bond, seconds)
    if not bond or (seconds or 0) <= 0 then return end
    bond.heal_to_full = true
    bond.rest_until = math.max(bond.rest_until or 0, Now() + seconds)
    bond.trip_at = nil
end

function Routine.Wait(bond)
    if bond and bond.rest_until then return math.max(0, bond.rest_until - Now()) end
end

function Routine.Depart(bond)
    if bond and bond.owner then
        bond.heal_to_full = nil
        bond.rest_until = nil
        bond.trip_at = bond.collar and bond.collar.order == "free"
            and Now() + OUTSIDE[Rank(bond.players[bond.owner].trust)] or nil
    end
end

function Routine.Outside(cat)
    local bond = cat._yuna_bond
    if not bond or not bond.owner or not bond.collar or bond.collar.order ~= "free"
        or cat._yuna_den_home or cat._yuna_pilot or cat._yuna_move or cat._yuna_fetch_ball
        or cat._yuna_homebound or cat.components.combat.target then return end
    local health = cat.components.health
    local low_hp = health ~= nil and (not health.IsDead or not health:IsDead())
        and (health.maxhealth or 0) > 0
        and (health.currenthealth or 0) <= health.maxhealth * .4
    if not bond.trip_at then Routine.Depart(bond) end
    local home = cat.components.homeseeker and cat.components.homeseeker.home
    if (low_hp or Now() >= bond.trip_at) and home and home:IsValid() and not home:HasAnyTag("fire", "burnt")
        and not (cat.sg and cat.sg.HasAnyStateTag and cat.sg:HasAnyStateTag("busy", "sleeping", "frozen", "panic", "trapped")) then
        cat._yuna_homebound = true
        if low_hp then bond.heal_to_full = true end
    end
end

-- Grant one physical toy per bond. Never fill an occupied slot, borrow the
-- player's ball or replace a toy taken from storage, even after a death.
function Routine.StoreToy(holder, bond)
    if bond.toy_given or not bond.owner or holder._yuna_companion_death then return end
    local home = holder.components.homeseeker and holder.components.homeseeker.home
    if home and home:IsValid() and home.prefab == "catcoonden" and not home:HasAnyTag("burnt", "fire")
        and home.components.inventory and not home.components.inventory:IsFull() then holder = home end
    local inv = holder.components.inventory
    if not inv or inv:IsFull() then return end
    local toy = SpawnPrefab("yuna_strawball")
    if not toy then return end
    inv:GiveItem(toy)
    if toy.components.inventoryitem.owner == holder then
        bond.toy_given = true
    else
        toy:Remove()
    end
end

-- Set the paused native timer before AddChildrenInside resumes it. A new
-- stump can have zero seconds remaining and release its child the same frame.
local function SetTimer(den, sp, bond)
    local wait = Routine.Wait(bond)
    if not wait then return end
    if sp.useexternaltimer then sp.spawntimerset(den, wait)
    else sp.timetonextspawn = wait end
end

function Routine.Stored(den, bond)
    if not bond.rest_until and bond.toy_given then return end
    local sp = den.components.childspawner
    if not sp then return end
    SetTimer(den, sp, bond)
    -- Reconcile after OnLoad, or after a move to a newly built stump.
    den:DoTaskInTime(0, function()
        if den._yuna_bond ~= bond or (den._yuna_house and den._yuna_house.spirit)
            or (sp.childreninside or 0) <= 0 then return end
        Routine.StoreToy(den, bond)
        SetTimer(den, sp, bond)
    end)
end

return Routine
