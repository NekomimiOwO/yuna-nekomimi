local Protection = {}
local player_effect = false
local PLAYER_WEAPONS = {
    trap_teeth = true,
    bramblefx_trap = true,
    winona_catapult = true,
    winona_catapult_projectile = true,
}

local function IsPlayerSource(source, seen)
    if type(source) ~= "table" or source.components == nil then return false end
    if source.isplayer or source:HasTag("player") or source._yuna_pilot ~= nil
        or (source._yuna_bond and source._yuna_bond.owner)
        or PLAYER_WEAPONS[source.prefab] or source._yuna_beemine_bee then
        return true
    end
    seen = seen or {}
    if seen[source] then return false end
    seen[source] = true
    local components = source.components
    local follower, inventoryitem, rideable = components.follower, components.inventoryitem, components.rideable
    local projectile, thrown, explosive = components.projectile, components.complexprojectile, components.explosive
    return (follower and IsPlayerSource(follower:GetLeader(), seen))
        or (inventoryitem and IsPlayerSource(inventoryitem:GetGrandOwner(), seen))
        or (rideable and IsPlayerSource(rideable:GetRider(), seen))
        or IsPlayerSource(source.owner, seen) or IsPlayerSource(source.caster, seen)
        or (projectile and IsPlayerSource(projectile.owner, seen))
        or (thrown and IsPlayerSource(thrown.attacker, seen))
        or (explosive and (IsPlayerSource(explosive.attacker, seen) or IsPlayerSource(explosive.pvpattacker, seen)))
end

local function IsProtected(inst)
    local bond = inst._yuna_bond
    return inst.prefab == "catcoon" and bond and bond.owner and not TheNet:GetPVPEnabled()
end

-- The propagator's DoFireDamage and some explosion callbacks omit their source.
local function FinishPlayerEffect(ok, ...)
    player_effect = false
    if not ok then error((...), 0) end
    return ...
end

local function WithPlayerEffect(fn, ...)
    if player_effect then return fn(...) end
    player_effect = true
    return FinishPlayerEffect(pcall(fn, ...))
end

function Protection.Attach(cat)
    local combat, health = cat.components.combat, cat.components.health
    local attacked = combat.GetAttacked_Internal
    combat.GetAttacked_Internal = function(self, attacker, damage, weapon, ...)
        if IsProtected(cat) and (player_effect or IsPlayerSource(attacker) or IsPlayerSource(weapon)) then
            return false
        end
        return attacked(self, attacker, damage, weapon, ...)
    end

    local delta, set_value, fire = health.DoDelta, health.SetVal, health.DoFireDamage
    health.DoDelta = function(self, amount, overtime, cause, ignore_invincible, afflicter, ...)
        if amount < 0 and IsProtected(cat)
            and (player_effect or cause == "yuna_bleed" or IsPlayerSource(afflicter)) then
            return 0
        end
        return delta(self, amount, overtime, cause, ignore_invincible, afflicter, ...)
    end
    health.SetVal = function(self, value, cause, afflicter, ...)
        if value < self.currenthealth and IsProtected(cat) and IsPlayerSource(afflicter) then return end
        return set_value(self, value, cause, afflicter, ...)
    end
    health.DoFireDamage = function(self, amount, doer, ...)
        if IsProtected(cat) and (player_effect or IsPlayerSource(doer)) then return end
        return fire(self, amount, doer, ...)
    end
end

function Protection.ConfigureBurnable(burnable)
    local ignite, smolder, stop = burnable.Ignite, burnable.StartWildfire, burnable.StopSmoldering
    burnable.Ignite = function(self, immediate, source, doer, ...)
        if not self.burning and not self.inst:HasTag("fireimmune") then
            local components = self.inst.components
            local carried = components.inventoryitem and components.inventoryitem:GetGrandOwner()
            local thrown = components.complexprojectile and components.complexprojectile.attacker
            local by_player = player_effect or IsPlayerSource(doer) or IsPlayerSource(source)
                or (source and source.components and source.components.burnable
                    and source.components.burnable._yuna_player_fire)
                or ((source == nil and doer == nil) and self._yuna_player_smolder)
                or IsPlayerSource(carried) or IsPlayerSource(thrown)
            if by_player and IsProtected(self.inst) then return end
            self._yuna_player_fire = by_player or nil
            self._yuna_player_smolder = nil
        end
        return ignite(self, immediate, source, doer, ...)
    end
    burnable.StartWildfire = function(self, ...)
        if not self.burning and not self.smoldering then
            if player_effect and IsProtected(self.inst) then return end
            self._yuna_player_smolder = player_effect or nil
        end
        return smolder(self, ...)
    end
    burnable.StopSmoldering = function(self, ...)
        if self._yuna_player_smolder then
            -- The native smolder timer calls StopSmoldering immediately before Ignite.
            self.inst:DoTaskInTime(0, function()
                if not self.smoldering then self._yuna_player_smolder = nil end
            end)
        end
        return stop(self, ...)
    end
end

function Protection.ConfigurePropagator(propagator)
    local update = propagator.OnUpdate
    propagator.OnUpdate = function(self, ...)
        local burnable = self.inst.components.burnable
        if self.spreading and ((burnable and burnable._yuna_player_fire) or IsPlayerSource(self.source)) then
            return WithPlayerEffect(update, self, ...)
        end
        return update(self, ...)
    end
end

function Protection.ConfigureExplosive(explosive)
    local explode = explosive.OnBurnt
    explosive.OnBurnt = function(self, ...)
        local burnable = self.inst.components.burnable
        if (burnable and burnable.burning and burnable._yuna_player_fire) or IsPlayerSource(self.inst) then
            return WithPlayerEffect(explode, self, ...)
        end
        return explode(self, ...)
    end
end

function Protection.ConfigureBeeMine(inst)
    if not TheWorld.ismastersim then return end
    local mine = inst.components.mine
    local explode = mine.onexplode
    mine:SetOnExplodeFn(function(item, ...)
        local previous = item.spawntask
        explode(item, ...)
        local task = item.spawntask
        if task and task ~= previous and task.fn then
            -- SpawnBees runs on a timer, after the mine's combat event has ended.
            local spawn = task.fn
            task.fn = function(...) return WithPlayerEffect(spawn, ...) end
        end
    end)
end

function Protection.ConfigureBee(inst)
    if not TheWorld.ismastersim then return end
    inst._yuna_beemine_bee = player_effect or nil
    local save, load = inst.OnSave, inst.OnLoad
    inst.OnSave = function(self, data, ...)
        data.yuna_beemine_bee = self._yuna_beemine_bee
        if save then return save(self, data, ...) end
    end
    inst.OnLoad = function(self, data, ...)
        if data and data.yuna_beemine_bee then self._yuna_beemine_bee = true end
        if load then return load(self, data, ...) end
    end
end

return Protection
