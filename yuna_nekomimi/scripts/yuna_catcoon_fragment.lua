local Fragment = {}
Fragment.PREFAB = "yuna_catcoon_fragment"

local DROP_CHANCE = .20
local CONTRIBUTION_WINDOW = 20

local function IsYunaAttack(attacker)
    if not attacker or not attacker:IsValid() then return false end
    local pilot = attacker._yuna_pilot
    if pilot and pilot:IsValid() and pilot._projection and pilot._projection.animal == attacker then
        attacker = pilot
    end
    return attacker.prefab == "yuna" and attacker.userid ~= nil and attacker.userid ~= ""
end

function Fragment.Attach(cat)
    cat:ListenForEvent("attacked", function(inst, data)
        if data and (data.damageresolved or data.damage or 0) > 0 and IsYunaAttack(data.attacker) then
            inst._yuna_soul_hit_at = GetTime()
        end
    end)
end

-- The native spawner has already processed the death and spent the life.
function Fragment.AfterWildDeath(den, child, lives_before)
    if not child or child.prefab ~= "catcoon" or child._yuna_companion_death
        or child._yuna_fragment_checked or den._yuna_house or lives_before <= 0
        or den.lives_left ~= lives_before - 1 then return end
    local health = child.components.health
    if not health or not health:IsDead() then return end
    child._yuna_fragment_checked = true
    local recent = child._yuna_soul_hit_at and GetTime() - child._yuna_soul_hit_at <= CONTRIBUTION_WINDOW
    if (recent or IsYunaAttack(health.causeofdeath)) and math.random() < DROP_CHANCE then
        local item = SpawnPrefab(Fragment.PREFAB)
        if item then item.Transform:SetPosition(child.Transform:GetWorldPosition()) end
    end
end

return Fragment
