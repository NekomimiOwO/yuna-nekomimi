local Progress = {}

local MAX_LEVEL = 20
local EARLY_LEVEL_CAP = 10
local EARLY_HEALTH_PER_LEVEL = 5
local FIRST_LATE_HEALTH_GAIN = 17
local DAMAGE_PER_LEVEL = 1

local function Required(level)
    if level >= MAX_LEVEL then return 0 end
    if level < EARLY_LEVEL_CAP then return 32 + (level - 1) * 12 end
    return 160 + (level - EARLY_LEVEL_CAP) * 24
end

local function HealthBonus(level)
    local early = math.min(level, EARLY_LEVEL_CAP) - 1
    local late = math.max(0, level - EARLY_LEVEL_CAP)
    -- Late levels grant 17, 19, 21, and so on. Sum the gains up to this level.
    return early * EARLY_HEALTH_PER_LEVEL + late * (FIRST_LATE_HEALTH_GAIN + late - 1)
end

function Progress.Status(bond)
    local level = bond.level or 1
    return level, bond.xp or 0, Required(level)
end

function Progress.MaxHealth(bond)
    local level = bond and bond.level or 1
    return (TUNING.CATCOON_LIFE or 150) + HealthBonus(level)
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
end

function Progress.Award(cat, amount)
    local bond = cat._yuna_bond
    if not bond or not bond.owner or cat._yuna_pilot or cat.components.health:IsDead() then return end
    local level, xp, required = Progress.Status(bond)
    if level >= MAX_LEVEL then return end
    local before = level
    xp = xp + amount
    while level < MAX_LEVEL and xp >= required do
        xp = xp - required
        level = level + 1
        required = Required(level)
    end
    bond.level = level
    bond.xp = level == MAX_LEVEL and 0 or xp
    if level ~= before then Progress.Apply(cat) end
end

function Progress.OnDeath(bond)
    bond.stored_hp = nil
    bond.stored_at = nil
    bond.heal_to_full = nil
    local level, xp, required = Progress.Status(bond)
    if level > 1 then
        bond.level = level - 1
        -- Keep the same fraction of progress in the lower level.
        bond.xp = required > 0 and math.floor(xp / required * Required(bond.level)) or 0
    end
end

return Progress
