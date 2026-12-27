local Progress = {}

local BASE_HEALTH = 200
local MAX_LEVEL = 20
local EARLY_LEVEL_CAP = 10
local EARLY_HEALTH_PER_LEVEL = 5
local FIRST_LATE_HEALTH_GAIN = 12
local DAMAGE_PER_LEVEL = 1
local MAX_KILL_XP = 800
local XP_EXCLUDE_TAGS = {
    "player", "playerghost", "wall", "structure", "companion",
    "nolife", "abigail", "shadowminion", "balloon", "FX", "DECOR",
}

function Progress.SavePlayerXP(player, data)
    if player._yuna_has_catcoon then data.yuna_has_catcoon = true end
    if (player._yuna_pending_catcoon_xp or 0) > 0 then
        data.yuna_catcoon_xp = player._yuna_pending_catcoon_xp
    end
end

function Progress.LoadPlayerXP(player, data)
    player._yuna_has_catcoon = data.yuna_has_catcoon == true
    local pending = data.yuna_catcoon_xp
    player._yuna_pending_catcoon_xp = type(pending) == "number" and pending > 0 and pending or nil
end

function Progress.AttachPlayerSwap(player)
    local swapper = player.components.seamlessplayerswapper
    if not swapper then return end
    local swap = swapper.OnSeamlessCharacterSwap
    swapper.OnSeamlessCharacterSwap = function(self, old_player, ...)
        if (player.prefab == "wonkey" and old_player.prefab == "yuna")
            or (player.prefab == "yuna" and old_player.prefab == "wonkey") then
            player._yuna_has_catcoon = old_player._yuna_has_catcoon
            player._yuna_pending_catcoon_xp = old_player._yuna_pending_catcoon_xp
        end
        return swap(self, old_player, ...)
    end
end

function Progress.KillXP(victim)
    if not victim or not victim:IsValid() or victim.isplayer or victim:HasAnyTag(XP_EXCLUDE_TAGS) then
        return 0
    end
    local health = victim.components and victim.components.health
    local max_hp = health and health.maxhealth or 0
    if max_hp <= 0 then return 0 end
    local xp = math.floor(1.6 * math.sqrt(max_hp) + 0.5)
    if victim:HasTag("epic") then
        xp = math.floor(xp * 2.2 + 0.5)
    end
    return math.clamp(xp, 2, MAX_KILL_XP)
end

function Progress.OwnerKillXP(victim)
    local full = Progress.KillXP(victim)
    return full > 0 and math.max(1, math.floor(full * 0.5)) or 0
end

local function Required(level)
    if level >= MAX_LEVEL then return 0 end
    if level < EARLY_LEVEL_CAP then return 32 + (level - 1) * 12 end
    return 160 + (level - EARLY_LEVEL_CAP) * 24
end

local function HealthBonus(level)
    local early = math.min(level, EARLY_LEVEL_CAP) - 1
    local late = math.max(0, level - EARLY_LEVEL_CAP)
    -- Late levels grant 12, 14, 16, and so on. Sum the gains up to this level.
    return early * EARLY_HEALTH_PER_LEVEL + late * (FIRST_LATE_HEALTH_GAIN + late - 1)
end

function Progress.Status(bond)
    local level = bond.level or 1
    return level, bond.xp or 0, Required(level)
end

function Progress.MaxHealth(bond)
    local level = bond and bond.level or 1
    return math.max(BASE_HEALTH, TUNING.CATCOON_LIFE or BASE_HEALTH) + HealthBonus(level)
end

function Progress.Damage(bond)
    local level = math.clamp(bond and bond.level or 1, 1, MAX_LEVEL)
    return (TUNING.CATCOON_DAMAGE or 25) + (level - 1) * DAMAGE_PER_LEVEL
end

function Progress.AttackPeriod(bond)
    local level = math.clamp(bond and bond.level or 1, 1, MAX_LEVEL)
    local base = TUNING.CATCOON_ATTACK_PERIOD or 2
    return base - (level - 1) * (0.4 / (MAX_LEVEL - 1))
end

function Progress.Apply(cat)
    local bond = cat._yuna_bond
    if not bond or not bond.owner then return end
    local level = bond.level or 1
    local health = cat.components.health
    -- SetMaxHealth heals to full. Keep current HP when changing the ceiling,
    -- including when a living Catcoon is reconstructed from a stump.
    local max = Progress.MaxHealth(bond)
    local current = bond.stored_hp or health.currenthealth
    bond.stored_hp = nil
    health.maxhealth = max
    health.save_maxhealth = true
    if current ~= nil then health:SetCurrentHealth(math.min(current, max)) end
    if health.ForceUpdateHUD then health:ForceUpdateHUD(true) end
    local combat = cat.components.combat
    if combat and combat.SetDefaultDamage then
        cat._yuna_base_damage = cat._yuna_base_damage or combat.defaultdamage or TUNING.CATCOON_DAMAGE or 25
        combat:SetDefaultDamage(cat._yuna_base_damage + (level - 1) * DAMAGE_PER_LEVEL)
    end
    if combat and combat.SetAttackPeriod then
        combat:SetAttackPeriod(Progress.AttackPeriod(bond))
    end
end

function Progress.Award(target, amount)
    if not target or not target:IsValid() or (amount or 0) <= 0 then return false end
    local bond = target._yuna_bond
    if not bond or not bond.owner then return false end
    if target.prefab == "catcoon" then
        if target._yuna_pilot or target._yuna_companion_death
            or not target.components.health or target.components.health:IsDead() then
            return false
        end
    elseif target.prefab == "catcoonden" then
        if target._yuna_house and target._yuna_house.spirit then
            return false
        end
    else
        return false
    end
    local level, xp, required = Progress.Status(bond)
    local before = level
    xp = xp + amount
    while level < MAX_LEVEL and xp >= required do
        xp = xp - required
        level = level + 1
        required = Required(level)
    end
    bond.level = level
    bond.xp = xp
    if level ~= before and target.prefab == "catcoon" then Progress.Apply(target) end
    return true
end

function Progress.OnDeath(bond)
    bond.stored_hp = nil
    bond.stored_at = nil
    bond.heal_to_full = nil
    local level, xp, required = Progress.Status(bond)
    if level == EARLY_LEVEL_CAP then
        -- Checkpoint at level 10: never drop below 10, but lose partial XP in level 10.
        bond.xp = 0
    elseif level > 1 then
        bond.level = level - 1
        -- Keep the same fraction of progress in the lower level.
        bond.xp = required > 0 and math.floor(xp / required * Required(bond.level)) or 0
    end
end

return Progress
