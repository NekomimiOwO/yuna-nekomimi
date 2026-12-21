local L = require("yuna_strings")
local MakePlayerCharacter = require "prefabs/player_common"
local Spirit = require "yuna_projection"
local SpiritControls = require "yuna_spirit_controls"
local Skills = require "yuna_skills"
local Bell = require "yuna_bell"

local assets = {
    Asset("SCRIPT", "scripts/prefabs/player_common.lua"),
    Asset("ANIM", "anim/yuna.zip"),
    Asset("ANIM", "anim/player_wolfgang.zip"),
    Asset("ANIM", "anim/ghost_yuna_build.zip"),
}

-- Default starting items
TUNING.GAMEMODE_STARTING_ITEMS.DEFAULT.YUNA = {
    "pondfish",
    "pondfish",
    "twigs",
    "flint",
}

local start_inv = {}
for k, v in pairs(TUNING.GAMEMODE_STARTING_ITEMS) do
    start_inv[string.lower(k)] = v.YUNA
end
local prefabs = FlattenTree(start_inv, true)
prefabs[#prefabs + 1] = "wolfgang_mighty_fx"
prefabs[#prefabs + 1] = "yuna_spirit"
prefabs[#prefabs + 1] = "yuna_possession_marker"
prefabs[#prefabs + 1] = "yuna_spirit_bell"
prefabs[#prefabs + 1] = "yuna_meditate_fx"
prefabs[#prefabs + 1] = "yuna_ambush_fx"
prefabs[#prefabs + 1] = "yuna_blink_fx"
prefabs[#prefabs + 1] = "lavaarena_player_revive_from_corpse_fx"
prefabs[#prefabs + 1] = "shadowstrike_slash_fx"
prefabs[#prefabs + 1] = "shadowstrike_slash2_fx"
prefabs[#prefabs + 1] = "minotaur_blood1"

-- Helper: Check if food is a fish or seafood dish
local FISH_PREFABS = {
    fish = true,
    fish_cooked = true,
    pondfish = true,
    eel = true,
    eel_cooked = true,
    fishmeat = true,
    fishmeat_cooked = true,
    fishmeat_small = true,
    fishmeat_small_cooked = true,
    barnacle = true,
    barnacle_cooked = true,
    fishsticks = true,
    fishtacos = true,
    californiaroll = true,
    seafoodgumbo = true,
    surfnturf = true,
    ceviche = true,
    wobster_sheller_land = true,
    wobster_dinner = true,
    barnaclesushi = true,
    barnaclinguine = true,
    barnaclepita = true,
    unagi = true,
    lobsterbisque = true,
    lobsterdinner = true,
    barnaclestuffedfishhead = true,
    frogfishbowl = true,
    freshfruitcrepes = false,
}

local function IsFishFood(item)
    if item == nil then
        return false
    end
    if item:HasTag("fish") or item:HasTag("fishmeat") or item:HasTag("seafood") then
        return true
    end
    local prefab = item.prefab or ""
    if FISH_PREFABS[prefab] then
        return true
    end
    if string.find(prefab, "fish") ~= nil or string.find(prefab, "oceanfish") ~= nil or string.find(prefab, "wobster") ~= nil then
        return true
    end
    return false
end

TUNING.YUNA_MAX_MANA = TUNING.YUNA_MAX_MANA or 100
TUNING.YUNA_MAX_STAMINA = TUNING.YUNA_MAX_STAMINA or 100
local MIN_FERAL_STAMINA = 15
local FERAL_DAMAGE_TAKEN_MULT = 1.15

local FELINE_VISION_SOURCE = "yuna_feline_vision"
local FELINE_VISION_AMBIENT = {
    default = { colour = Vector3(0.33, 0.38, 0.45) },
}

-- The server grants darkness protection and replicates its decision to the client.
local function UpdateYunaNightVision(inst)
    local vision = inst.components.playervision
    if vision == nil then return end

    if TheWorld.ismastersim then
        local world = TheWorld
        local in_caves = world:HasTag("cave")
        -- Cave ambient light is always dark. The cave clock still has day, dusk and night.
        local phase = in_caves and world.state.cavephase or world.state.phase
        local enable = TUNING.YUNA_NIGHT_VISION_MODE ~= "off"
            and phase == "night"
            and (in_caves or world.state.moonphase ~= "full")
            and inst._yuna_quad:value() == true
            and not inst:HasTag("playerghost")
            and not vision:HasGhostVision()
        if inst._yuna_night_vision:value() ~= enable then
            inst._yuna_night_vision:set(enable)
        end
    end

    local enable = inst._yuna_night_vision:value() == true
        and not inst:HasTag("playerghost") and not vision:HasGhostVision()
    if enable == inst._yuna_feline_vision then
        return
    end
    inst._yuna_feline_vision = enable
    if enable then
        vision:PushForcedNightVision(FELINE_VISION_SOURCE, 0, nil, nil, FELINE_VISION_AMBIENT, true)
    else
        vision:PopForcedNightVision(FELINE_VISION_SOURCE)
    end
end

-- Apply hood visual symbol overrides on the server
local function ApplyHoodVisuals(inst)
    if inst.AnimState == nil then
        return
    end
    local has_hat = inst.components.inventory ~= nil and inst.components.inventory:GetEquippedItem(EQUIPSLOTS.HEAD) ~= nil
    local has_body = inst.components.inventory ~= nil and inst.components.inventory:GetEquippedItem(EQUIPSLOTS.BODY) ~= nil
    local hood_visible = inst._yuna_hood_up and not has_hat
    if hood_visible then
        inst.AnimState:OverrideSymbol("headbase", "yuna", "yuna_hood_headbase")
        inst.AnimState:OverrideSymbol("hair", "yuna", "yuna_hood_hair")
        inst.AnimState:OverrideSymbol("hairpigtails", "yuna", "yuna_hood_pigtails")
        if inst.components.moisture ~= nil then
            inst.components.moisture.waterproofnessmodifiers:SetModifier(inst, 0.70, "yuna_hood")
        end
    else
        inst.AnimState:ClearOverrideSymbol("headbase")
        inst.AnimState:ClearOverrideSymbol("hair")
        inst.AnimState:ClearOverrideSymbol("hairpigtails")
        if inst.components.moisture ~= nil then
            inst.components.moisture.waterproofnessmodifiers:RemoveModifier(inst, "yuna_hood")
        end
    end

    if not has_body then
        if hood_visible then
            inst.AnimState:OverrideSymbol("torso", "yuna", "yuna_hood_torso")
        else
            inst.AnimState:ClearOverrideSymbol("torso")
        end
    end
end

-- Update claw damage, attack speed and combat vulnerability.
local function UpdateYunaCombat(inst)
    if inst.components.combat == nil then
        return
    end
    local weapon = inst.components.inventory ~= nil and inst.components.inventory:GetEquippedItem(EQUIPSLOTS.HANDS) or nil
    local is_quad = inst:HasTag("yuna_quadruped")

    local combat = inst.components.combat
    if is_quad then
        combat.externaldamagemultipliers:SetModifier(inst, 1.5, "yuna_quad_dmg")
        combat.externaldamagetakenmultipliers:SetModifier(inst, FERAL_DAMAGE_TAKEN_MULT, "yuna_quad_vulnerability")
    else
        combat.externaldamagemultipliers:RemoveModifier(inst, "yuna_quad_dmg")
        combat.externaldamagetakenmultipliers:RemoveModifier(inst, "yuna_quad_vulnerability")
    end

    if weapon == nil then
        combat:SetDefaultDamage(TUNING.YUNA_CLAW_DAMAGE or 27.2)
        combat:SetAttackPeriod(is_quad and 0.28 or 0.35)
    else
        combat:SetDefaultDamage(TUNING.UNARMED_DAMAGE)
        combat:SetAttackPeriod(TUNING.WILSON_ATTACK_PERIOD)
    end
end

local function StowHandItem(inst)
    local inventory = inst.components.inventory
    local item = inventory:GetEquippedItem(EQUIPSLOTS.HANDS)
    if item == nil then
        return true
    end

    local stack = item.components.stackable
    local count = stack ~= nil and stack:StackSize() or 1
    if inventory:CanAcceptCount(item) < count then
        return false
    end
    if inventory:Unequip(EQUIPSLOTS.HANDS) ~= item then
        return false
    end

    -- Equipped stacks can count their own spare room. Recheck after unequip
    -- events and suppress the game's fallback to the cursor or ground.
    if inventory:CanAcceptCount(item) < count then
        inventory:Equip(item)
        return false
    end
    local ignorefull = inventory.ignorefull
    inventory.ignorefull = true
    local ok, stored = pcall(inventory.GiveItem, inventory, item)
    inventory.ignorefull = ignorefull
    if not ok or not stored then
        if item:IsValid() then
            inventory:Equip(item)
        end
        if not ok then
            error(stored)
        end
        return false
    end
    return true
end

-- State changes run on the server and on the local predicting client.
-- Only replace an ordinary ground run, after DST has checked the terrain,
-- equipment and special movement states.
local function SyncFeralRun(inst, data)
    local sg = inst.sg
    if sg == nil or sg.stopped or sg.currentstate == nil then
        return
    end
    local state = sg.currentstate.name
    if data ~= nil and data.statename ~= state then
        return
    end
    if inst._yuna_quad:value() then
        if (state == "run_start" or state == "run") and sg.statemem.normal then
            sg:GoToState("yuna_feral_run")
        end
    elseif state == "yuna_feral_run" then
        sg:GoToState("run")
    end
end

local function OnStanceChanged(inst)
    SyncFeralRun(inst)
    UpdateYunaNightVision(inst)
end

local function SetYunaQuadruped(inst, enable, animate)
    local inventory = inst.components.inventory
    local body = inventory:GetEquippedItem(EQUIPSLOTS.BODY)
    if inst:HasTag("playerghost") or inst.components.health:IsDead()
        or (inst.components.rider ~= nil and inst.components.rider:IsRiding())
        or (body ~= nil and body:HasTag("heavy")) then
        enable = false
    end
    if enable == inst._yuna_quad_up then
        return
    end

    if enable then
        if (inst._yuna_stamina_val or 0) < MIN_FERAL_STAMINA then
            if inst.components.talker ~= nil then
                inst.components.talker:Say(L.need_stamina)
            end
            return
        end
        if not StowHandItem(inst) then
            return
        end
        inst:AddTag("yuna_quadruped")
        inst.components.locomotor:SetExternalSpeedMultiplier(inst, "yuna_quad_speed", TUNING.YUNA_QUAD_SPEED_MULT)
        inst.components.hunger.burnratemodifiers:SetModifier(inst, TUNING.YUNA_QUAD_HUNGER_MULT, "yuna_quad_hunger")
    else
        inst:RemoveTag("yuna_quadruped")
        inst.components.locomotor:RemoveExternalSpeedMultiplier(inst, "yuna_quad_speed")
        inst.components.hunger.burnratemodifiers:RemoveModifier(inst, "yuna_quad_hunger")
        ApplyHoodVisuals(inst)
    end
    inst._yuna_claw_combo = 0
    inst._yuna_quad_up = enable
    inst._yuna_quad:set(enable)
    UpdateYunaCombat(inst)
    if animate and inst.sg ~= nil then
        inst.sg:GoToState(enable and "powerup" or "powerdown")
    end
    OnStanceChanged(inst)
end

-- Toggle or set Yuna's Cat-Ear Hoodie Hood
local function SetYunaHood(inst, hood_up, silent)
    inst._yuna_hood_up = hood_up and true or false
    if inst._yuna_hood ~= nil then
        inst._yuna_hood:set(inst._yuna_hood_up)
    end
    ApplyHoodVisuals(inst)

    if not silent and inst.components.talker ~= nil then
        if inst._yuna_hood_up then
            inst.components.talker:Say(L.hood_on)
        else
            inst.components.talker:Say(L.hood_off)
        end
    end
end

local function OnEquip(inst, data)
    if data ~= nil and data.eslot == EQUIPSLOTS.HANDS then
        if inst:HasTag("yuna_quadruped") then
            SetYunaQuadruped(inst, false)
        end
        UpdateYunaCombat(inst)
    elseif data ~= nil and data.eslot == EQUIPSLOTS.HEAD then
        if inst.sg ~= nil and inst.sg:HasStateTag("yuna_adjusting_hood") then
            inst.sg:GoToState("idle")
        end
        ApplyHoodVisuals(inst)
    elseif data ~= nil and data.eslot == EQUIPSLOTS.BODY then
        if data.item ~= nil and data.item:HasTag("heavy") and inst:HasTag("yuna_quadruped") then
            SetYunaQuadruped(inst, false)
        end
        ApplyHoodVisuals(inst)
    end
end

local function OnUnequip(inst, data)
    if data ~= nil and data.eslot == EQUIPSLOTS.HANDS then
        UpdateYunaCombat(inst)
    elseif data ~= nil and data.eslot == EQUIPSLOTS.HEAD then
        ApplyHoodVisuals(inst)
    elseif data ~= nil and data.eslot == EQUIPSLOTS.BODY then
        ApplyHoodVisuals(inst)
    end
end

local function EndFeralStance(inst)
    if inst:HasTag("yuna_quadruped") then
        SetYunaQuadruped(inst, false)
    end
end

local function onbecamehuman(inst)
    inst:AddTag("scarytoprey")
    inst:RemoveTag("notarget")
    Bell.OnHuman(inst)
    ApplyHoodVisuals(inst)
    UpdateYunaCombat(inst)
    UpdateYunaNightVision(inst)
end

local function onbecameghost(inst)
    SetYunaQuadruped(inst, false)
    inst:RemoveTag("scarytoprey")
    inst:AddTag("notarget")
    inst:DoTaskInTime(0.1, Bell.RefreshBones)
    UpdateYunaNightVision(inst)
end

local function GetYunaMana(inst)
    return inst._yuna_mana_val or 0
end

local function SetYunaMana(inst, val)
    local max_mana = TUNING.YUNA_MAX_MANA or 100
    val = math.clamp(val, 0, max_mana)
    inst._yuna_mana_val = val
    if inst._yuna_mana ~= nil then
        inst._yuna_mana:set(math.floor(val * 10 + 0.5))
    end
end

local function DoYunaManaDelta(inst, delta)
    SetYunaMana(inst, (inst._yuna_mana_val or 0) + delta)
end

local function UpdateYunaMana(inst)
    local animal = inst._projection ~= nil and inst._projection.animal or nil
    local rate, code = 0, 0
    if animal ~= nil then
        -- Only actual possession costs mana, even when piloting as a ghost.
        if animal:HasTag("yuna_can_attack") then
            rate, code = -3.5, 4
        else
            rate, code = -2, 3
        end
    elseif inst:HasTag("playerghost") then
        rate, code = 3, 5
    elseif inst._yuna_meditating then
        rate, code = 3.5, 5
    elseif inst._projection ~= nil or inst.sg == nil
        or (not inst.sg:HasStateTag("moving") and not inst.sg:HasStateTag("attack")) then
        rate, code = 1, 1
    end
    if rate > 0 and inst:GetYunaMana() >= TUNING.YUNA_MAX_MANA then
        rate, code = 0, 0
    end
    if rate ~= 0 then
        inst:DoYunaManaDelta(rate * 0.2)
    end
    if rate < 0 and inst:GetYunaMana() <= 0 then
        code = 0
        if inst.components.talker ~= nil then
            inst.components.talker:Say(L.out_mana)
        end
        Spirit.Return(inst, true)
    end
    inst._yuna_mana_rate:set(code)
end

local function GetYunaStamina(inst)
    return inst._yuna_stamina_val or 0
end

local function SetYunaStamina(inst, val)
    local max_stamina = TUNING.YUNA_MAX_STAMINA or 100
    val = math.clamp(val, 0, max_stamina)
    inst._yuna_stamina_val = val
    if inst._yuna_stamina ~= nil then
        inst._yuna_stamina:set(math.floor(val * 10 + 0.5))
    end
end

local function DoYunaStaminaDelta(inst, delta)
    SetYunaStamina(inst, (inst._yuna_stamina_val or 0) + delta)
end

local function UpdateYunaStamina(inst)
    local max_stamina = TUNING.YUNA_MAX_STAMINA or 100
    if inst:HasTag("playerghost") or (inst.components.health ~= nil and inst.components.health:IsDead()) then
        if inst._yuna_stamina_rate ~= nil then
            inst._yuna_stamina_rate:set(0)
        end
        return
    end

    if inst:HasTag("yuna_quadruped") then
        local moving = inst.sg ~= nil and (inst.sg:HasStateTag("moving")
            or (inst.sg.currentstate ~= nil and inst.sg.currentstate.name == "yuna_feral_run"))
        local attacking = inst.sg ~= nil and inst.sg:HasStateTag("attack")
        local drain = moving and 5.5 or attacking and 3.5 or 2.0
        inst:DoYunaStaminaDelta(-drain * 0.2)
        if inst._yuna_stamina_rate ~= nil then
            inst._yuna_stamina_rate:set(moving and 4 or attacking and 3 or 2)
        end

        if (inst._yuna_stamina_val or 0) <= 0 then
            if inst._yuna_stamina_rate ~= nil then
                inst._yuna_stamina_rate:set(0)
            end
            if inst.components.talker ~= nil then
                inst.components.talker:Say(L.out_stamina)
            end
            SetYunaQuadruped(inst, false, true)
        end
    else
        if (inst._yuna_stamina_val or 0) < max_stamina then
            if inst._yuna_meditating then
                inst:DoYunaStaminaDelta(10.0 * 0.2)
                if inst._yuna_stamina_rate ~= nil then
                    inst._yuna_stamina_rate:set(5)
                end
            elseif inst._projection ~= nil or inst.sg == nil
                or (not inst.sg:HasStateTag("moving") and not inst.sg:HasStateTag("attack")) then
                inst:DoYunaStaminaDelta(7.5 * 0.2)
                if inst._yuna_stamina_rate ~= nil then
                    inst._yuna_stamina_rate:set(5)
                end
            else
                inst:DoYunaStaminaDelta(4.5 * 0.2)
                if inst._yuna_stamina_rate ~= nil then
                    inst._yuna_stamina_rate:set(1)
                end
            end
        elseif inst._yuna_stamina_rate ~= nil then
            inst._yuna_stamina_rate:set(0)
        end
    end
end

local function UpdateYunaResources(inst)
    Bell.Tick(inst)
    UpdateYunaMana(inst)
    UpdateYunaStamina(inst)
end

local function OnSave(inst, data)
    Bell.Save(inst, data)
    data.yuna_hood_up = inst._yuna_hood_up or false
    data.yuna_quad_up = inst._yuna_quad_up or false
    data.yuna_mana = inst._yuna_mana_val
    data.yuna_stamina = inst._yuna_stamina_val
end

local function OnLoad(inst, data)
    Bell.Load(inst, data)
    inst:ListenForEvent("respawnfromghost", Bell.CheckSource)
    inst:ListenForEvent("ms_respawnedfromghost", onbecamehuman)
    inst:ListenForEvent("ms_becameghost", onbecameghost)

    if data ~= nil then
        if data.yuna_hood_up ~= nil then
            SetYunaHood(inst, data.yuna_hood_up, true)
        end
        if data.yuna_stamina ~= nil and type(data.yuna_stamina) == "number" then
            inst:SetYunaStamina(data.yuna_stamina)
        end
        if data.yuna_quad_up ~= nil then
            SetYunaQuadruped(inst, data.yuna_quad_up)
        end
        if data.yuna_mana ~= nil and type(data.yuna_mana) == "number" then
            inst:SetYunaMana(data.yuna_mana)
        end
    end

    if inst:HasTag("playerghost") then
        onbecameghost(inst)
    else
        onbecamehuman(inst)
    end
end

local function OnNewSpawn(inst)
    SetYunaHood(inst, TUNING.YUNA_DEFAULT_HOOD or false, true)
    SetYunaQuadruped(inst, false)
    OnLoad(inst, nil)
end

-- Client & Server initialization
local common_postinit = function(inst)
    inst:AddTag("yuna")
    inst:AddTag("nekomimi")

    inst.MiniMapEntity:SetIcon("yuna.tex")

    inst._yuna_quad = net_bool(inst.GUID, "yuna._yuna_quad", "yuna_quaddirty")
    inst._yuna_night_vision = net_bool(inst.GUID, "yuna.night_vision", "yuna_nightvisiondirty")
    inst._yuna_hood = net_bool(inst.GUID, "yuna._yuna_hood", "yuna_hooddirty")

    inst._yuna_den_exit = net_entity(inst.GUID, "yuna.den_exit", "yunadenviewdirty")
    inst._yuna_vessel = net_entity(inst.GUID, "yuna.vessel", "yuna_vesseldirty")
    inst._yuna_special_icon = net_string(inst.GUID, "yuna.special_icon")
    inst._yuna_attack_time = net_byte(inst.GUID, "yuna.attack_time")
    inst._yuna_special_time = net_byte(inst.GUID, "yuna.special_time")
    inst._yuna_blink_time = net_byte(inst.GUID, "yuna.blink_time")
    inst._yuna_spirit_target = net_entity(inst.GUID, "yuna.spirit_target")
    inst._yuna_vessel_seq = net_ushortint(inst.GUID, "yuna.vessel_seq", "yuna_vessel_seqdirty")
    inst._yuna_mana = net_ushortint(inst.GUID, "yuna.mana", "yuna_manadirty")
    inst._yuna_mana_rate = net_tinybyte(inst.GUID, "yuna.mana_rate")
    inst._yuna_stamina = net_ushortint(inst.GUID, "yuna.stamina", "yuna_staminadirty")
    inst._yuna_stamina_rate = net_tinybyte(inst.GUID, "yuna.stamina_rate")
    Bell.Network(inst)
    inst._yuna_skeleton = net_entity(inst.GUID, "yuna.skeleton", "yuna_skeletondirty")
    inst._yuna_animal_hp = net_ushortint(inst.GUID, "yuna.animal_hp", "yuna_animal_hpdirty")
    inst._yuna_animal_maxhp = net_ushortint(inst.GUID, "yuna.animal_maxhp", "yuna_animal_hpdirty")
    SpiritControls.Attach(inst)
    local burrow = require("yuna_burrow")
    burrow.AttachMapIcon(inst)
    if not TheNet:IsDedicated() then burrow.AttachView(inst) end

    inst:ListenForEvent("newstate", SyncFeralRun)
    inst:ListenForEvent("yuna_nightvisiondirty", UpdateYunaNightVision)
    inst:ListenForEvent("yuna_quaddirty", OnStanceChanged)
    inst:ListenForEvent("playeractivated", UpdateYunaNightVision)
    inst:ListenForEvent("ghostvision", UpdateYunaNightVision)
    if TheWorld.ismastersim then
        inst:WatchWorldState(TheWorld:HasTag("cave") and "cavephase" or "phase", UpdateYunaNightVision)
        inst:WatchWorldState("moonphase", UpdateYunaNightVision)
    end
end

-- Server-only initialization
local master_postinit = function(inst)
    inst.starting_inventory = start_inv[TheNet:GetServerGameMode()] or start_inv.default

    inst.soundsname = "willow"

    inst.components.health:SetMaxHealth(TUNING.YUNA_HEALTH or 150)
    inst.components.hunger:SetMax(TUNING.YUNA_HUNGER or 150)
    inst.components.sanity:SetMax(TUNING.YUNA_SANITY or 150)
    Bell.AttachLimits(inst)

    inst.components.combat.damagemultiplier = 1.0
    inst.components.hunger.hungerrate = 1.0 * TUNING.WILSON_HUNGER_RATE

    -- Only prepared fish dishes with positive healing get the bonus.
    if inst.components.eater ~= nil then
        local old_custom_stats = inst.components.eater.custom_stats_mod_fn
        inst.components.eater.custom_stats_mod_fn = function(inst_eater, health_delta, hunger_delta, sanity_delta, food, feeder)
            if old_custom_stats ~= nil then
                health_delta, hunger_delta, sanity_delta = old_custom_stats(inst_eater, health_delta, hunger_delta, sanity_delta, food, feeder)
            end
            if IsFishFood(food) and food:HasTag("preparedfood") and health_delta > 0 then
                health_delta = health_delta * 1.25
            end
            return health_delta, hunger_delta, sanity_delta
        end

        local old_oneat = inst.components.eater.oneatfn
        inst.components.eater:SetOnEatFn(function(inst_eater, food)
            if old_oneat ~= nil then
                old_oneat(inst_eater, food)
            end
            if IsFishFood(food) and inst_eater.components.talker ~= nil then
                inst_eater.components.talker:Say(L.ate_fish)
            end
        end)
    end

    inst.SetYunaQuadruped = SetYunaQuadruped
    inst.SetYunaHood = SetYunaHood
    inst.GetYunaMana = GetYunaMana
    inst.SetYunaMana = SetYunaMana
    inst.DoYunaManaDelta = DoYunaManaDelta
    inst.GetYunaStamina = GetYunaStamina
    inst.SetYunaStamina = SetYunaStamina
    inst.DoYunaStaminaDelta = DoYunaStaminaDelta
    inst.RefreshOwnSkeleton = Bell.RefreshBones

    inst._yuna_hood_up = TUNING.YUNA_DEFAULT_HOOD or false
    inst._yuna_quad_up = false
    inst._yuna_mana_val = TUNING.YUNA_MAX_MANA
    inst:SetYunaMana(TUNING.YUNA_MAX_MANA)
    inst._yuna_mana_rate:set(0)
    inst._yuna_stamina_val = TUNING.YUNA_MAX_STAMINA
    inst:SetYunaStamina(TUNING.YUNA_MAX_STAMINA)
    inst._yuna_stamina_rate:set(0)
    inst._yuna_mana_task = inst:DoPeriodicTask(0.2, UpdateYunaResources)

    Skills.AttachCombatPassives(inst)

    inst:ListenForEvent("equip", OnEquip)
    inst:ListenForEvent("unequip", OnUnequip)
    inst:ListenForEvent("mounted", EndFeralStance)
    inst:ListenForEvent("death", EndFeralStance)

    ApplyHoodVisuals(inst)
    UpdateYunaCombat(inst)
    UpdateYunaNightVision(inst)

    inst.OnSave = OnSave
    inst.OnLoad = OnLoad
    inst.OnNewSpawn = OnNewSpawn
    require("yuna_burrow").AttachPlayer(inst)
    inst.OnDespawn = Spirit.Return
end

return MakePlayerCharacter("yuna", prefabs, assets, common_postinit, master_postinit)
