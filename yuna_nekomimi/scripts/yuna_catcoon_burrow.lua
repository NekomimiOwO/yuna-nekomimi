local Bond = require("yuna_catcoon_bond")
local CatcoonBurrow = {}

function CatcoonBurrow.RestPoint(exit)
    return Vector3(exit.cx + exit.plan.nx * .65, 0, exit.cz + exit.plan.nz * .65)
end

local function RemoveSpirit(exit)
    local spirit = exit.catcoon_spirit
    exit.catcoon_spirit = nil
    if spirit and spirit:IsValid() then spirit:Remove() end
end

local function SyncSpirit(exit)
    if exit.catcoon_spirit_task then
        exit.catcoon_spirit_task:Cancel()
        exit.catcoon_spirit_task = nil
    end

    local hole = exit.hole
    local state = hole:IsValid() and hole._yuna_house or nil
    if exit.closing or not state or not state.spirit or state.rehouse_at or state.spirit_released then
        RemoveSpirit(exit)
        return
    end
    if exit.catcoon_spirit and exit.catcoon_spirit:IsValid() then return end

    local wait = (hole._yuna_spirit_arrives_at or 0) - GetTime()
    if wait > 0 then
        exit.catcoon_spirit_task = exit:DoTaskInTime(wait, function()
            exit.catcoon_spirit_task = nil
            SyncSpirit(exit)
        end)
        return
    end

    local spirit = SpawnPrefab("yuna_catcoon_spirit_rest")
    if spirit then
        local bed = CatcoonBurrow.RestPoint(exit)
        spirit.Transform:SetPosition(bed.x, .35, bed.z)
        exit.catcoon_spirit = spirit
    end
end

local function HasResident(exit)
    local child = exit.resident
    return child and child:IsValid() and not child.components.health:IsDead()
end

-- Use the saved stay coordinates so closing a room after a reload also
-- clears indoor orders without losing a stay point set on the surface.
function CatcoonBurrow.IndoorStay(exit, child)
    local collar = child._yuna_bond and child._yuna_bond.collar
    if collar and collar.order == "stay" and collar.x and collar.z
        and math.abs(collar.x - exit.cx) < 14 and math.abs(collar.z - exit.cz) < 14 then
        return collar
    end
end

function CatcoonBurrow.CanLeave(exit, child)
    local hole = exit.hole
    local spawner = hole.components.childspawner
    if child._yuna_travel and child._yuna_travel.kind == "follow" then
        return spawner ~= nil and spawner.childrenoutside[child] ~= nil and hole.lives_left > 0
            and not hole:HasAnyTag("burnt", "fire")
    end
    local escort = child._yuna_den_follow
    if escort ~= nil and exit.visitors ~= nil and exit.visitors[escort] then
        return false
    end
    local bond = child._yuna_bond
    if bond and bond.heal_to_full and child.components.health and child.components.health:IsHurt() then
        return false
    end
    return not CatcoonBurrow.IndoorStay(exit, child) and spawner ~= nil and spawner.childrenoutside[child] ~= nil
        and spawner.spawning and hole.lives_left > 0
        and (spawner.canspawnfn == nil or spawner.canspawnfn(hole))
end

local function Populate(exit)
    exit.catcoon_task = nil
    local hole = exit.hole
    if exit.closing or not hole:IsValid() or HasResident(exit) then return end
    local spawner = hole.components.childspawner
    if spawner.childreninside <= 0 or hole.lives_left <= 0 then return end

    -- Vanilla stores the resident inside a catcoon den as a count. Let its
    -- own spawner consume that slot and count the visible animal as outside.
    -- Limit offscreen spawning and the custom landing to this single call.
    local can_spawn, offscreen, location = spawner.canspawnfn, spawner.spawnoffscreen, spawner.overridespawnlocation
    spawner.canspawnfn = nil
    spawner.spawnoffscreen = true
    spawner.overridespawnlocation = function()
        return Vector3(exit.cx + exit.plan.nx - exit.sx, 0, exit.cz + exit.plan.nz - exit.sz)
    end
    local ok, child = pcall(spawner.SpawnChild, spawner, nil, "catcoon")
    spawner.canspawnfn, spawner.spawnoffscreen, spawner.overridespawnlocation = can_spawn, offscreen, location
    if not ok then error(child, 0) end
    if child then exit.place_resident(exit, child) end
end

function CatcoonBurrow.Open(exit, place_resident)
    local spawner = exit.hole.components.childspawner
    exit.place_resident = place_resident
    exit:ListenForEvent("yuna_catcoon_spirit_changed", function() SyncSpirit(exit) end, exit.hole)
    exit:ListenForEvent("onremove", RemoveSpirit)
    SyncSpirit(exit)

    exit.catcoon_go_home = spawner.GoHome
    exit.catcoon_on_occupied = spawner.onoccupied
    exit.catcoon_go_home_hook = function(self, child)
        if not exit.closing and not exit.dug and child:IsValid() and child.prefab == "catcoon"
            and self.childrenoutside[child] and not child.components.health:IsDead() then
            if exit.resident == child then return true end
            if not HasResident(exit) then
                if self.gohomevalidatefn and not self.gohomevalidatefn(self.inst) then return false end
                self.inst:CacheItemsAtHome(child)
                -- This path keeps the live resident, bypassing childgoinghome
                -- and Bond.Move. Complete the same one-shot order here.
                if child._yuna_bond and Bond.OnGoingHome then
                    Bond.OnGoingHome(child, child._yuna_bond)
                end
                place_resident(exit, child)
                return true
            end
        end
        return exit.catcoon_go_home(self, child)
    end
    exit.catcoon_on_occupied_hook = function(hole)
        if exit.catcoon_on_occupied then exit.catcoon_on_occupied(hole) end
        if not exit.closing and not exit.catcoon_task then
            exit.catcoon_task = exit:DoTaskInTime(0, Populate)
        end
    end
    spawner.GoHome = exit.catcoon_go_home_hook
    spawner:SetOccupiedFn(exit.catcoon_on_occupied_hook)
    Populate(exit)
end

function CatcoonBurrow.Close(exit, spawner)
    if spawner.GoHome == exit.catcoon_go_home_hook then
        spawner.GoHome = exit.catcoon_go_home
    end
    if spawner.onoccupied == exit.catcoon_on_occupied_hook then
        spawner:SetOccupiedFn(exit.catcoon_on_occupied)
    end
end

return CatcoonBurrow
