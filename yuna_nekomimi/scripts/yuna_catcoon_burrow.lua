local CatcoonBurrow = {}

local function HasResident(exit)
    local child = exit.resident
    return child and child:IsValid() and not child.components.health:IsDead()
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

    exit.catcoon_go_home = spawner.GoHome
    exit.catcoon_on_occupied = spawner.onoccupied
    exit.catcoon_go_home_hook = function(self, child)
        if not exit.closing and not exit.dug and child:IsValid() and child.prefab == "catcoon"
            and self.childrenoutside[child] and not child.components.health:IsDead() then
            if exit.resident == child then return true end
            if not HasResident(exit) then
                if self.gohomevalidatefn and not self.gohomevalidatefn(self.inst) then return false end
                self.inst:CacheItemsAtHome(child)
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
