local L = require("yuna_strings").speech
local Bell = {}
local COST, CHANNEL, DURATION, EMERGENCY_SANITY = 50, 3, 300, 20
local MISSING, EMPTY, CHARGED = 0, 1, 2

local function IsYuna(inst)
    return inst ~= nil and inst.prefab == "yuna" and inst._yuna_bell_state ~= nil
end

local function Say(inst, text)
    if inst.components.talker ~= nil then
        inst.components.talker:Say(text)
    end
end

local function IsBell(item)
    return item ~= nil and item.prefab == "yuna_spirit_bell" and item:IsValid()
        and item.components.finiteuses ~= nil
end

local function FindEquippedBell(player)
    local inventory = player.components.inventory
    if inventory == nil then return nil end
    local equipped = inventory:GetEquippedItem(EQUIPSLOTS.YUNA_SPIRIT_BELL)
    return IsBell(equipped) and equipped or nil
end

local function FindAnyBell(player)
    local inventory = player.components.inventory
    if inventory == nil then return nil end
    local empty
    local equipped = inventory:GetEquippedItem(EQUIPSLOTS.YUNA_SPIRIT_BELL)
    if IsBell(equipped) then
        if equipped.components.finiteuses:GetUses() > 0 then return equipped end
        empty = equipped
    end
    local active = inventory:GetActiveItem()
    if IsBell(active) then
        if active.components.finiteuses:GetUses() > 0 then return active end
        empty = empty or active
    end
    for _, item in pairs(inventory.itemslots) do
        if IsBell(item) then
            if item.components.finiteuses:GetUses() > 0 then return item end
            empty = empty or item
        end
    end
    return empty
end

local function RefreshRecipe(inst)
    if inst == ThePlayer then
        inst:PushEvent("refreshcrafting")
    end
end

local function SyncInventory(inst)
    local equipped = FindEquippedBell(inst)
    local state = MISSING
    if equipped ~= nil then
        state = equipped.components.finiteuses:GetUses() > 0 and CHARGED or EMPTY
    elseif FindAnyBell(inst) ~= nil then
        -- Holding a bell only in pockets still blocks duplicate crafting,
        -- without activating bell revival until it is equipped in its slot.
        state = EMPTY
    end
    if inst._yuna_bell_state:value() ~= state then
        inst._yuna_bell_state:set(state)
        RefreshRecipe(inst)
    end
end

function Bell.Network(inst)
    inst._yuna_bell_state = net_tinybyte(inst.GUID, "yuna.bellstate", "yuna_belldirty")
    inst._yuna_exhaustion = net_ushortint(inst.GUID, "yuna.exhaustion", "yuna_exhaustiondirty")
    inst:ListenForEvent("yuna_belldirty", RefreshRecipe)
end

function Bell.CraftLimit(recipe, player)
    if not IsYuna(player) then return 0 end
    if TheWorld.ismastersim then
        return FindAnyBell(player) == nil and 1 or 0
    end
    return player._yuna_bell_state:value() == MISSING and 1 or 0
end

local function CanPrepare(player)
    return IsYuna(player) and TheWorld.ismastersim and not player:HasTag("playerghost")
        and player._projection == nil and player.components.health ~= nil
        and not player.components.health:IsDead() and player.components.inventory ~= nil
end

function Bell.CanCraft(recipe, player)
    return CanPrepare(player) and player._yuna_ritual == nil
        and Bell.CraftLimit(recipe, player) == 1
end

function Bell.Time(seconds)
    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

-- Ghost controls need to preview the available action while the inventory is hidden.
function Bell.Status(inst)
    if inst._yuna_bell_state:value() == CHARGED then return "charged" end
    return inst._yuna_exhaustion:value() > 0 and "blocked" or "emergency"
end

function Bell.CanCharge(inst, expected)
    if not CanPrepare(inst) or inst.GetYunaMana == nil then return nil end
    local bell = FindEquippedBell(inst)
    if bell == nil or (expected ~= nil and bell ~= expected) then
        Say(inst, L.need_bell)
    elseif bell.components.finiteuses:GetUses() > 0 then
        Say(inst, L.full_bell)
    elseif inst:GetYunaMana() < COST then
        Say(inst, L.need_mana)
    elseif not inst.components.inventory:Has("nightmarefuel", 1) then
        Say(inst, L.need_fuel)
    else
        return bell
    end
end

function Bell.Channel(inst, bell)
    if not inst._yuna_meditating or inst._yuna_ritual ~= nil then return end
    Say(inst, L.charging)
    inst._yuna_ritual = inst:DoTaskInTime(CHANNEL, function(player)
        player._yuna_ritual = nil
        if not player._yuna_meditating or player.sg.currentstate.name ~= "yuna_meditate" then return end
        if Bell.CanCharge(player, bell) ~= nil then
            player.components.inventory:ConsumeByName("nightmarefuel", 1)
            player:DoYunaManaDelta(-COST)
            bell.components.finiteuses:SetUses(1)
            SyncInventory(player)
            Say(player, L.charged)
        end
        player.sg:GoToState("idle")
    end)
end

function Bell.Cancel(inst)
    if inst._yuna_ritual ~= nil then
        inst._yuna_ritual:Cancel()
        inst._yuna_ritual = nil
    end
end

-- The component maxima are the base for percentages, starvation and insanity.
-- Only the available space changes. A stricter native penalty still takes priority.
function Bell.Ceiling(base, seconds, kind)
    if seconds <= 0 then return base end
    local reduction = (kind == true or kind == "hunger") and 70
        or (kind == "sanity" and 80)
        or 90
    local limit = math.floor(base * (100 * DURATION - reduction * seconds) / (100 * DURATION) + .5)
    return math.max(1, math.min(base - 1, limit))
end

function Bell.AttachLimits(inst)
    local health, hunger, sanity = inst.components.health, inst.components.hunger, inst.components.sanity
    local function limit(base, kind)
        return Bell.Ceiling(base, inst._yuna_exhaustion:value() or 0, kind)
    end

    -- Health:SetVal already uses GetMaxWithPenalty for healing and SetPercent.
    local health_max = health.GetMaxWithPenalty
    health.GetMaxWithPenalty = function(self)
        return math.min(health_max(self), limit(self.maxhealth))
    end
    local set_health = health.SetCurrentHealth
    health.SetCurrentHealth = function(self, value, ...)
        if inst._yuna_bell_end ~= nil then
            value = math.min(value, self:GetMaxWithPenalty())
        end
        return set_health(self, value, ...)
    end

    -- Eating and SetPercent both go through Hunger:SetCurrent.
    local set_food = hunger.SetCurrent
    hunger.SetCurrent = function(self, value, ...)
        if inst._yuna_bell_end ~= nil then
            value = math.min(value, limit(self.max, true))
        end
        return set_food(self, value, ...)
    end

    -- Sanity:DoDelta uses max directly. Limit gains before native threshold checks
    -- without adding a new effigy penalty (and a HUD pulse) every second.
    local sanity_max = sanity.GetMaxWithPenalty
    sanity.GetMaxWithPenalty = function(self)
        return math.min(sanity_max(self), limit(self.max, "sanity"))
    end
    local change_sanity = sanity.DoDelta
    sanity.DoDelta = function(self, delta, ...)
        if inst._yuna_bell_end ~= nil then
            delta = math.min(delta, self:GetMaxWithPenalty() - self.current)
        end
        return change_sanity(self, delta, ...)
    end
end

local function ClampCurrent(inst, seconds)
    local health, hunger, sanity = inst.components.health, inst.components.hunger, inst.components.sanity
    if not health:IsDead() and health.currenthealth > health:GetMaxWithPenalty() then
        health:SetCurrentHealth(health:GetMaxWithPenalty())
        health:ForceUpdateHUD(true)
    end
    local food = Bell.Ceiling(hunger.max, seconds, true)
    if hunger.current > food then hunger:SetCurrent(food, true) end
    if sanity.current > sanity:GetMaxWithPenalty() then
        sanity:SetCurrent(sanity:GetMaxWithPenalty())
    end
end

local function Remaining(inst)
    return inst._yuna_bell_end ~= nil and math.max(0, inst._yuna_bell_end - GetTime()) or 0
end
Bell.GetRemaining = Remaining

function Bell.Tick(inst)
    SyncInventory(inst)
    if inst._yuna_bell_end == nil then return end
    local seconds = math.ceil(Remaining(inst))
    if inst._yuna_exhaustion:value() ~= seconds then
        inst._yuna_exhaustion:set(seconds)
    end
    if seconds <= 0 then
        inst._yuna_bell_end = nil
    else
        ClampCurrent(inst, seconds)
    end
end

local function SetDuration(inst, duration)
    duration = math.clamp(duration, 0, DURATION)
    inst._yuna_bell_end = duration > 0 and GetTime() + duration or nil
    inst._yuna_exhaustion:set(math.ceil(duration))
    if duration > 0 then ClampCurrent(inst, math.ceil(duration)) end
end

function Bell.Save(inst, data)
    data.yuna_bell_item = true
    data.yuna_exhaustion = Remaining(inst)
    data.yuna_fixed_base = true
    data.yuna_death_id = inst._yuna_death_id
end

function Bell.RestoreSwapState(inst, duration, death_id)
    if not IsYuna(inst) then return end
    if type(duration) == "number" and duration > 0 then
        SetDuration(inst, duration)
    end
    if death_id ~= nil then
        inst._yuna_death_id = death_id
        if inst:HasTag("playerghost") then
            Bell.RefreshBones(inst)
        end
    end
    SyncInventory(inst)
end

function Bell.EquipFromInventory(inst)
    local inventory = inst ~= nil and inst.components.inventory or nil
    if inventory == nil or inventory:GetEquippedItem(EQUIPSLOTS.YUNA_SPIRIT_BELL) ~= nil then
        return false
    end
    local bell = FindAnyBell(inst)
    if bell ~= nil then
        inventory:Equip(bell, nil, true)
        SyncInventory(inst)
        return inventory:GetEquippedItem(EQUIPSLOTS.YUNA_SPIRIT_BELL) == bell
    end
    return false
end

function Bell.Load(inst, data)
    -- The game grants starting inventory before our new-spawn callback.
    -- Reuse its bell and retain the fallback for modes and saves without one.
    local bell = FindAnyBell(inst)
    if data == nil or (not data.yuna_bell_item and bell == nil) then
        local needs_item = bell == nil
        if needs_item then
            bell = SpawnPrefab("yuna_spirit_bell")
            if bell ~= nil then bell.Transform:SetPosition(inst.Transform:GetWorldPosition()) end
        end
        if bell ~= nil then
            bell.components.finiteuses:SetUses(data ~= nil and data.yuna_bell == false and 0 or 1)
            local inventory = inst.components.inventory
            if inventory:GetEquippedItem(EQUIPSLOTS.YUNA_SPIRIT_BELL) ~= bell then
                inventory:Equip(bell, nil, true)
                if needs_item and inventory:GetEquippedItem(EQUIPSLOTS.YUNA_SPIRIT_BELL) ~= bell then
                    inventory:GiveItem(bell, nil, inst:GetPosition())
                end
            end
        end
    end
    SyncInventory(inst)
    inst._yuna_death_id = data ~= nil and data.yuna_death_id or nil
    inst._yuna_legacy_bones = data ~= nil and data.is_ghost and data.yuna_bell == nil
    local duration = data ~= nil and tonumber(data.yuna_exhaustion) or 0
    -- DST omits a full hunger meter from saves. Older saves used the smaller
    -- temporary maximum, so restore that value before unlocking the extra space.
    if duration > 0 and data.hunger == nil and data.yuna_fixed_base == nil then
        local hunger = inst.components.hunger
        hunger:SetCurrent(math.min(hunger.current, Bell.Ceiling(hunger.max, math.ceil(duration))), true)
    end
    SetDuration(inst, duration)
end

-- A user can leave older bones behind after being saved by another player.
-- Persist the same death identifier on the player and the new bones.
function Bell.HookSkeleton(inst)
    if not TheWorld.ismastersim or inst.SetSkeletonDescription == nil then return end
    local describe, save, load = inst.SetSkeletonDescription, inst.OnSave, inst.OnLoad
    inst.SetSkeletonDescription = function(skel, char, name, cause, pk, userid, ...)
        local ret = describe(skel, char, name, cause, pk, userid, ...)
        if char == "yuna" and userid ~= nil and userid ~= "" then
            skel._yuna_death_id = tostring(skel.GUID) .. "-" .. tostring(GetTime())
            for _, p in ipairs(AllPlayers) do
                if IsYuna(p) and p.userid == userid then
                    p._yuna_death_id = skel._yuna_death_id
                    p._yuna_legacy_bones = nil
                    p._yuna_skeleton:set(skel)
                    break
                end
            end
        end
        return ret
    end
    inst.OnSave = function(skel, data, ...)
        data.yuna_death_id = skel._yuna_death_id
        if save ~= nil then return save(skel, data, ...) end
    end
    inst.OnLoad = function(skel, data, ...)
        skel._yuna_death_id = data ~= nil and data.yuna_death_id or nil
        if load ~= nil then return load(skel, data, ...) end
    end
end

local function OwnBones(player, skel)
    return IsYuna(player) and skel ~= nil and skel:IsValid()
        and (skel.prefab == "skeleton_player" or skel.prefab == "shallow_grave_player")
        and skel.char == "yuna" and player.userid ~= nil and player.userid ~= ""
        and skel.userid == player.userid
end

function Bell.Matches(player, skel)
    return OwnBones(player, skel) and player._yuna_death_id ~= nil
        and player._yuna_death_id == skel._yuna_death_id
end

function Bell.RefreshBones(player)
    if not player:HasTag("playerghost") then return end
    if Bell.Matches(player, player._yuna_skeleton:value()) then return end
    local nearest, distance
    for _, skel in pairs(Ents) do
        if Bell.Matches(player, skel) then
            player._yuna_skeleton:set(skel)
            return
        elseif player._yuna_legacy_bones and OwnBones(player, skel) and skel._yuna_death_id == nil then
            local d = player:GetDistanceSqToInst(skel)
            if distance == nil or d < distance then nearest, distance = skel, d end
        end
    end
    if nearest ~= nil then
        nearest._yuna_death_id = tostring(nearest.GUID) .. "-" .. tostring(GetTime())
        player._yuna_death_id = nearest._yuna_death_id
        player._yuna_legacy_bones = nil
        player._yuna_skeleton:set(nearest)
    end
end

function Bell.TryReturn(player, skel)
    if not TheWorld.ismastersim or not Bell.Matches(player, skel)
        or not player:HasTag("playerghost") or player:HasTag("reviving")
        or player._projection ~= nil or player._yuna_return ~= nil
        or player.sg == nil or player.sg:HasStateTag("busy")
        or player:GetDistanceSqToInst(skel) > 25 then
        return false
    end
    local bell = FindEquippedBell(player)
    local emergency = bell == nil or bell.components.finiteuses:GetUses() <= 0
    local remaining = Remaining(player)
    if emergency and remaining > 0 then
        Say(player, L.emergency_in .. Bell.Time(math.ceil(remaining)))
        return false
    end
    local pending = { bones = skel, emergency = emergency, bell = bell }
    player._yuna_return = pending
    player:DoTaskInTime(4, function(inst)
        if inst._yuna_return == pending then inst._yuna_return = nil end
    end)
    local x, _, z = skel.Transform:GetWorldPosition()
    player.Physics:Teleport(x, 0, z)
    player:PushEvent("respawnfromghost", { source = skel })
    return true
end

-- A competing heart, portal or amulet can complete before the pending request.
function Bell.CheckSource(inst, data)
    local request = inst._yuna_return
    if request ~= nil and (data == nil or data.source ~= request.bones) then
        inst._yuna_return = nil
    end
end

-- Only a confirmed revival spends a charge or starts the emergency clock.
function Bell.OnHuman(inst)
    local pending = inst._yuna_return
    inst._yuna_return = nil
    inst._yuna_death_id = nil
    inst._yuna_legacy_bones = nil
    inst._yuna_skeleton:set(nil)
    local hp = inst.components.health
    if inst:HasTag("playerghost") or hp:IsDead() then return end
    if pending == nil then
        -- Native resurrection sets a fixed HP value, even on a lowered maximum.
        if inst._yuna_bell_end ~= nil and hp.currenthealth > hp:GetMaxWithPenalty() then
            hp:SetCurrentHealth(hp:GetMaxWithPenalty())
            hp:ForceUpdateHUD(true)
        end
        return
    end
    local function ApplyEmergencySanity(ent)
        local sanity = ent.components.sanity
        if sanity ~= nil then
            sanity:SetCurrent(math.min(EMERGENCY_SANITY, sanity:GetMaxWithPenalty()))
        end
    end
    inst.components.health:SetCurrentHealth(1)
    if pending.emergency then
        SetDuration(inst, DURATION)
        ApplyEmergencySanity(inst)
        Say(inst, L.exhausted)
    else
        if IsBell(pending.bell) then
            pending.bell.components.finiteuses:SetUses(0)
        end
        SyncInventory(inst)
        Say(inst, L.revived)
    end
    inst.components.health:ForceUpdateHUD(true)
    inst:DoTaskInTime(0, function(ent)
        if ent:IsValid() and not ent:HasTag("playerghost") and not ent.components.health:IsDead() then
            ent.components.health:SetCurrentHealth(1)
            if pending.emergency then ApplyEmergencySanity(ent) end
            ent.components.health:ForceUpdateHUD(true)
        end
    end)
    local fx = SpawnPrefab("lavaarena_player_revive_from_corpse_fx")
    if fx ~= nil then fx.Transform:SetPosition(inst.Transform:GetWorldPosition()) end
    if pending.bones:IsValid() then pending.bones:Remove() end
end

return Bell
