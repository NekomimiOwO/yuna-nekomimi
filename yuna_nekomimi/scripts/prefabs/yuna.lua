local L = require("yuna_strings").speech
local MakePlayerCharacter = require "prefabs/player_common"
local Spirit = require "yuna_projection"
local SpiritControls = require "yuna_spirit_controls"
local Skills = require "yuna_skills"
local Bell = require "yuna_bell"
local Blink = require("yuna_blink")
local Progress = require("yuna_catcoon_progress")
local easing = require("easing")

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
    "yuna_spirit_bell",
}

local start_inv = {}
for k, v in pairs(TUNING.GAMEMODE_STARTING_ITEMS) do
    start_inv[string.lower(k)] = v.YUNA
end
local prefabs = FlattenTree(start_inv, true)
prefabs[#prefabs + 1] = "wolfgang_mighty_fx"
prefabs[#prefabs + 1] = "yuna_spirit"
prefabs[#prefabs + 1] = "yuna_possession_marker"
prefabs[#prefabs + 1] = "yuna_meditate_fx"
prefabs[#prefabs + 1] = "yuna_blink_ready_fx"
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
TUNING.YUNA_FERAL_DAMAGE_MULT = TUNING.YUNA_FERAL_DAMAGE_MULT or 1.25
TUNING.YUNA_MONSTER_MEAT_SANITY_MULT = TUNING.YUNA_MONSTER_MEAT_SANITY_MULT or 0.5
TUNING.YUNA_MEDITATE_MANA_RATE = TUNING.YUNA_MEDITATE_MANA_RATE or 1.5
TUNING.YUNA_MEDITATE_STAMINA_RATE = TUNING.YUNA_MEDITATE_STAMINA_RATE or 4.0
local MIN_FERAL_STAMINA = 15
local FERAL_DAMAGE_TAKEN_MULT = 1.15
local FERAL_CLAW_RANGE = 3
local FISH_SANITY_BONUS = 3
local MELEE_MISS_CHANCE = .15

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
            and inst._yuna_den_exit:value() == nil
            and not inst:HasTag("playerghost")
            and not vision:HasGhostVision()
        if inst._yuna_night_vision:value() ~= enable then
            inst._yuna_night_vision:set(enable)
        end
    end

    local enable = inst._yuna_night_vision:value() == true
        and inst._yuna_den_exit:value() == nil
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
        inst.AnimState:OverrideSymbol("yuna_feral_torso", "yuna", "yuna_hood_feral_torso")
        inst.AnimState:OverrideSymbol("headbase", "yuna", "yuna_hood_headbase")
        inst.AnimState:OverrideSymbol("hair", "yuna", "yuna_hood_hair")
        inst.AnimState:OverrideSymbol("hairpigtails", "yuna", "yuna_hood_pigtails")
        if inst.components.moisture ~= nil then
            inst.components.moisture.waterproofnessmodifiers:SetModifier(inst, 0.70, "yuna_hood")
        end
    else
        inst.AnimState:ClearOverrideSymbol("yuna_feral_torso")
        inst.AnimState:ClearOverrideSymbol("headbase")
        inst.AnimState:ClearOverrideSymbol("hair")
        inst.AnimState:ClearOverrideSymbol("hairpigtails")
        if inst.components.moisture ~= nil then
            inst.components.moisture.waterproofnessmodifiers:RemoveModifier(inst, "yuna_hood")
        end
    end

    local skinner = inst.components.skinner
    local costume = skinner ~= nil and CLOTHING[skinner:GetClothing().body] ~= nil
    if not has_body and not costume then
        if hood_visible then
            inst.AnimState:OverrideSymbol("torso", "yuna", "yuna_hood_torso")
        else
            inst.AnimState:ClearOverrideSymbol("torso")
        end
    end
end

-- Update claw damage, reach, attack speed and combat vulnerability.
local function UpdateYunaCombat(inst)
    if inst.components.combat == nil then
        return
    end
    local weapon = inst.components.inventory ~= nil and inst.components.inventory:GetEquippedItem(EQUIPSLOTS.HANDS) or nil
    local is_quad = inst:HasTag("yuna_quadruped")

    local combat = inst.components.combat
    combat:SetRange(is_quad and weapon == nil and FERAL_CLAW_RANGE or TUNING.DEFAULT_ATTACK_RANGE)
    if is_quad then
        combat.externaldamagemultipliers:SetModifier(inst, TUNING.YUNA_FERAL_DAMAGE_MULT, "yuna_quad_dmg")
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

-- The client keeps its previous animation while the server suspends prediction.
-- Never use that stale frame to re-enter idle from a newstate event.
local function CanCrouch(inst)
    if inst:HasTag("playerghost") then
        return false
    end
    if not TheWorld.ismastersim then
        return inst.AnimState:IsCurrentAnimation("idle_loop")
    end
    local sg = inst.sg
    return sg.statemem.ignoresandstorm == false and not sg.statemem.sandstorm
        and not sg:HasStateTag("teetering")
end

local function SyncFeralPose(inst, data)
    local sg = inst.sg
    if sg == nil or sg.stopped or sg.currentstate == nil then
        return
    end
    local state = sg.currentstate.name
    if data ~= nil and data.statename ~= state then
        return
    end
    if not TheWorld.ismastersim and inst:HasAnyTag("pausepredict", "nopredict") then
        return
    end

    local anim = inst.AnimState
    if not inst._yuna_quad:value() then
        if state == "yuna_feral_run" then
            sg:GoToState("run")
        elseif data == nil and TheWorld.ismastersim and (state == "idle" or state == "run_stop")
            and (anim:IsCurrentAnimation("yuna_feral_idle") or anim:IsCurrentAnimation("yuna_feral_land")) then
            -- Only a direct, unanimated stance change needs a fresh server idle.
            sg:GoToState("idle")
        end
        return
    end

    if (state == "run_start" or state == "run") and sg.statemem.normal then
        sg:GoToState("yuna_feral_run")
    elseif state == "run_stop" and anim:IsCurrentAnimation("run_pst") then
        anim:PlayAnimation("yuna_feral_land")
    elseif state == "idle" and CanCrouch(inst) then
        -- Keep movement events and skip the standing funnyidle.
        if TheWorld.ismastersim then
            sg:SetTimeout(nil)
        end
        anim:PlayAnimation("yuna_feral_idle", true)
    end
end

local function OnStanceChanged(inst)
    SyncFeralPose(inst)
    UpdateYunaNightVision(inst)
end

-- Reuse the stamina movement check and a single hunger modifier. Running
-- replaces the stationary cost instead of multiplying it a second time.
local function UpdateFeralHunger(inst)
    local moving = inst.sg ~= nil and (inst.sg:HasStateTag("moving")
        or (inst.sg.currentstate ~= nil and inst.sg.currentstate.name == "yuna_feral_run"))
    local rate = moving and 2 or TUNING.YUNA_QUAD_HUNGER_MULT
    if inst._yuna_feral_hunger ~= rate then
        inst.components.hunger.burnratemodifiers:SetModifier(inst, rate, "yuna_quad_hunger")
        inst._yuna_feral_hunger = rate
    end
    return moving
end

local function SetYunaQuadruped(inst, enable, animate, from_load)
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
        local stamina = inst._yuna_stamina_val or 0
        if (from_load and stamina <= 0) or (not from_load and stamina < MIN_FERAL_STAMINA) then
            if not from_load and inst.components.talker ~= nil then
                inst.components.talker:Say(L.need_stamina)
            end
            return
        end
        inst:AddTag("yuna_quadruped")
        inst.components.locomotor:SetExternalSpeedMultiplier(inst, "yuna_quad_speed", TUNING.YUNA_QUAD_SPEED_MULT)
        UpdateFeralHunger(inst)
    else
        inst:RemoveTag("yuna_quadruped")
        inst.components.locomotor:RemoveExternalSpeedMultiplier(inst, "yuna_quad_speed")
        inst.components.hunger.burnratemodifiers:RemoveModifier(inst, "yuna_quad_hunger")
        inst._yuna_feral_hunger = nil
        ApplyHoodVisuals(inst)
    end
    inst._yuna_claw_combo = 0
    inst._yuna_quad_up = enable
    inst._yuna_quad:set(enable)
    UpdateYunaCombat(inst)
    -- Entry follows the current idle or run immediately, without stopping input.
    if not enable and animate and inst.sg ~= nil
        and not inst.sg:HasStateTag("busy") and not inst.sg:HasStateTag("attack") then
        inst.sg:GoToState("yuna_feral_rise")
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
        local bond = animal._yuna_bond
        local record = bond and bond.owner and bond.owner == inst.userid and bond.players and bond.players[bond.owner]
        if record and record.trust == 100 then
            rate = rate * .75
        end
    elseif inst:HasTag("playerghost") then
        rate, code = 3, 5
    elseif inst._yuna_meditating then
        rate, code = TUNING.YUNA_MEDITATE_MANA_RATE or 1.5, 5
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
        local moving = UpdateFeralHunger(inst)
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
        if inst._yuna_meditating and inst._yuna_meditate_healing then
            return
        end
        if (inst._yuna_stamina_val or 0) < max_stamina then
            if inst._yuna_meditating then
                inst:DoYunaStaminaDelta((TUNING.YUNA_MEDITATE_STAMINA_RATE or 4.0) * 0.2)
                if inst._yuna_stamina_rate ~= nil then
                    inst._yuna_stamina_rate:set(1)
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
    if not TheWorld:HasTag("cave") then
        local pet = inst.userid and TheWorld._yuna_companions and TheWorld._yuna_companions[inst.userid]
        local alive_pet = pet ~= nil and pet:IsValid() and pet._yuna_bond ~= nil and pet._yuna_bond.owner == inst.userid
            and ((pet.prefab == "catcoon" and not pet._yuna_companion_death and pet.components.health ~= nil and not pet.components.health:IsDead())
                or (pet.prefab == "catcoonden" and not (pet._yuna_house and pet._yuna_house.spirit)))
        inst._yuna_has_catcoon = alive_pet and true or false
    end
    Progress.SavePlayerXP(inst, data)
    local hairball_remaining = (inst._yuna_hairball_ready_at or 0) - GetTime()
    if hairball_remaining > 0 then
        data.yuna_hairball_remaining = hairball_remaining
    end
end

local STARTING_RECIPES = { "fishingrod", "oceanfishingrod" }

local function GrantStartingRecipes(inst)
    local builder = inst.components.builder
    if builder == nil or builder.AddRecipe == nil then return end
    for _, recname in ipairs(STARTING_RECIPES) do
        if builder.KnowsRecipe == nil or not builder:KnowsRecipe(recname, true) then
            builder:AddRecipe(recname)
        end
    end
end

local function OnLoad(inst, data)
    Bell.Load(inst, data)
    GrantStartingRecipes(inst)

    if data ~= nil then
        if type(data.yuna_hairball_remaining) == "number" and data.yuna_hairball_remaining > 0 then
            inst._yuna_hairball_ready_at = GetTime() + data.yuna_hairball_remaining
        end
        if data.yuna_hood_up ~= nil then
            SetYunaHood(inst, data.yuna_hood_up, true)
        end
        if data.yuna_stamina ~= nil and type(data.yuna_stamina) == "number" then
            inst:SetYunaStamina(data.yuna_stamina)
        end
        if data.yuna_quad_up ~= nil then
            SetYunaQuadruped(inst, data.yuna_quad_up, false, true)
        end
        if data.yuna_mana ~= nil and type(data.yuna_mana) == "number" then
            inst:SetYunaMana(data.yuna_mana)
        end
        Progress.LoadPlayerXP(inst, data)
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
    inst:AddTag(FOODTYPE.MEAT .. "_eater")
    inst:AddTag("YUNA_HONEY_eater")

    local base_force_attack = inst.TargetForceAttackOnly
    inst.TargetForceAttackOnly = function(self, target)
        if target ~= nil and target:HasTag("catcoon") and target:HasTag("yuna_catcoon_bonding") then
            return true
        end
        return base_force_attack ~= nil and base_force_attack(self, target) or false
    end

    inst.MiniMapEntity:SetIcon("yuna.tex")

    inst._yuna_quad = net_bool(inst.GUID, "yuna._yuna_quad", "yuna_quaddirty")
    Blink.AttachFacing(inst)
    inst._yuna_night_vision = net_bool(inst.GUID, "yuna.night_vision", "yuna_nightvisiondirty")
    inst._yuna_hood = net_bool(inst.GUID, "yuna._yuna_hood", "yuna_hooddirty")

    inst._yuna_den_exit = net_entity(inst.GUID, "yuna.den_exit", "yunadenviewdirty")
    inst._yuna_vessel = net_entity(inst.GUID, "yuna.vessel", "yuna_vesseldirty")
    inst._yuna_special_icon = net_string(inst.GUID, "yuna.special_icon")
    inst._yuna_attack_time = net_byte(inst.GUID, "yuna.attack_time")
    inst._yuna_special_time = net_ushortint(inst.GUID, "yuna.special_time")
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
    inst._yuna_catcoon_hp = net_ushortint(inst.GUID, "yuna.catcoon_hp", "yuna_catcoon_hpdirty")
    inst._yuna_catcoon_maxhp = net_ushortint(inst.GUID, "yuna.catcoon_maxhp", "yuna_catcoon_hpdirty")
    SpiritControls.Attach(inst)
    local burrow = require("yuna_burrow")
    burrow.AttachMapIcon(inst)
    if not TheNet:IsDedicated() then burrow.AttachView(inst) end

    inst:ListenForEvent("newstate", SyncFeralPose)
    inst:ListenForEvent("yuna_nightvisiondirty", UpdateYunaNightVision)
    inst:ListenForEvent("yunadenviewdirty", UpdateYunaNightVision)
    inst:ListenForEvent("yuna_quaddirty", OnStanceChanged)
    inst:ListenForEvent("playeractivated", UpdateYunaNightVision)
    inst:ListenForEvent("ghostvision", UpdateYunaNightVision)
    if TheWorld.ismastersim then
        inst:WatchWorldState(TheWorld:HasTag("cave") and "cavephase" or "phase", UpdateYunaNightVision)
        inst:WatchWorldState("moonphase", UpdateYunaNightVision)
    end
end

-- Server-only initialization
local function IsMeleeWeapon(weapon)
    if weapon == nil then return true end
    local components = weapon.components
    return components.weapon ~= nil and not components.weapon:CanRangedAttack()
        and components.projectile == nil
        and (components.complexprojectile == nil or components.complexprojectile.ismeleeweapon)
end

local function AttachMeleeAccuracy(inst)
    local combat = inst.components.combat
    local doattack = combat.DoAttack
    combat.DoAttack = function(self, target, weapon, projectile, stimuli, damage_mult, range, attack_pos)
        local victim = target or self.target
        if victim ~= nil and victim.components.combat ~= nil and projectile == nil
            and inst._projection == nil and not inst:HasTag("playerghost") then
            local equipped = weapon or self:GetWeapon()
            if IsMeleeWeapon(equipped) and math.random() < MELEE_MISS_CHANCE then
                -- Use the same temporary reach and origin as the native hit check.
                local old_range, old_pos = self.temprange, self.temppos
                self.temprange, self.temppos = range or old_range, attack_pos or old_pos
                local would_hit = self:CanHitTarget(victim, equipped)
                self.temprange, self.temppos = old_range, old_pos
                if would_hit then
                    inst:PushEvent("onmissother", { target = victim, weapon = equipped })
                    self:ClearAttackTemps()
                    if inst.components.talker ~= nil then
                        inst.components.talker:Say(L.melee_miss)
                    end
                    return
                end
            end
        end
        return doattack(self, target, weapon, projectile, stimuli, damage_mult, range, attack_pos)
    end
end

local function GetExtraWetnessSanityDrain(inst)
    local moisture = inst.components.moisture
    if moisture == nil or inst.components.sanity.no_moisture_penalty then return 0 end
    local wetness = moisture:GetMoisture()
    if wetness < TUNING.MOISTURE_WET_THRESHOLD then return 0 end
    -- Add half of DST's body wetness penalty without multiplying wet gear.
    return 0.5 * easing.inSine(wetness, 0, TUNING.MOISTURE_SANITY_PENALTY_MAX, moisture:GetMaxMoisture())
end

local function UpdateDuskSanity(inst, phase)
    inst.components.sanity:SetLightDrainImmune(phase == "dusk", "yuna_dusk")
end

local master_postinit = function(inst)
    inst._yuna_is_fish = IsFishFood
    -- Before the first skin update only the default hoodie should be visible.
    inst.AnimState:Hide("yuna_feral_shirt")
    inst.starting_inventory = start_inv[TheNet:GetServerGameMode()] or start_inv.default

    inst.soundsname = "willow"

    inst.components.health:SetMaxHealth(TUNING.YUNA_HEALTH or 150)
    inst.components.hunger:SetMax(TUNING.YUNA_HUNGER or 150)
    local sanity = inst.components.sanity
    sanity:SetMax(TUNING.YUNA_SANITY or 150)
    local previous_sanity_rate = sanity.custom_rate_fn
    sanity.custom_rate_fn = function(player, dt)
        local rate = previous_sanity_rate ~= nil and previous_sanity_rate(player, dt) or 0
        return rate + GetExtraWetnessSanityDrain(player)
    end
    local phase = TheWorld:HasTag("cave") and "cavephase" or "phase"
    inst:WatchWorldState(phase, UpdateDuskSanity)
    UpdateDuskSanity(inst, TheWorld.state[phase])
    Bell.AttachLimits(inst)

    inst.components.combat.damagemultiplier = 1.0
    AttachMeleeAccuracy(inst)
    inst.components.hunger.hungerrate = 1.0 * TUNING.WILSON_HUNGER_RATE

    if inst.components.eater ~= nil then
        inst.components.eater:SetDiet({ FOODTYPE.MEAT, "YUNA_HONEY" })

        local old_custom_stats = inst.components.eater.custom_stats_mod_fn
        inst.components.eater.custom_stats_mod_fn = function(inst_eater, health_delta, hunger_delta, sanity_delta, food, feeder)
            if old_custom_stats ~= nil then
                health_delta, hunger_delta, sanity_delta = old_custom_stats(inst_eater, health_delta, hunger_delta, sanity_delta, food, feeder)
            end
            local is_monster = food:HasTag("monstermeat")
            local monster_sanity_mult = TUNING.YUNA_MONSTER_MEAT_SANITY_MULT or 0.5
            if is_monster and health_delta < 0 then
                health_delta = 0
            end
            if food:HasTag("edible_" .. FOODTYPE.MEAT) then
                local fish = IsFishFood(food)
                if health_delta > 0 then
                    local fish_dish = fish and food:HasTag("preparedfood")
                    health_delta = health_delta * (fish_dish and 1.25 or 1.15)
                end
                if hunger_delta > 0 then
                    hunger_delta = hunger_delta * 1.15
                end
                if sanity_delta > 0 then
                    sanity_delta = sanity_delta * 1.15
                elseif is_monster and sanity_delta < 0 then
                    sanity_delta = sanity_delta * monster_sanity_mult
                elseif food:HasTag("rawmeat") then
                    sanity_delta = 0
                end
                if fish then
                    local base_sanity = is_monster and sanity_delta or math.max(0, sanity_delta)
                    sanity_delta = base_sanity + FISH_SANITY_BONUS
                end
            elseif is_monster and sanity_delta < 0 then
                sanity_delta = sanity_delta * monster_sanity_mult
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
    inst._yuna_capture_swap = function(player)
        local now = GetTime()
        local hairball = math.max(0, (player._yuna_hairball_ready_at or 0) - now)
        local inv = player.components.inventory
        return {
            exhaustion = Bell.GetRemaining(player),
            hairball = hairball,
            mana = player._yuna_mana_val,
            stamina = player._yuna_stamina_val,
            hood_up = player._yuna_hood_up or false,
            death_id = player._yuna_death_id,
            bell_equipped = inv ~= nil and inv:GetEquippedItem(EQUIPSLOTS.YUNA_SPIRIT_BELL) ~= nil,
            saved_at = now,
        }
    end
    inst._yuna_restore_swap = function(player, state)
        if type(state) ~= "table" then return end
        local now = GetTime()
        local elapsed = math.max(0, now - (tonumber(state.saved_at) or now))
        local rem_exh = math.max(0, (tonumber(state.exhaustion) or 0) - elapsed)
        local rem_hair = math.max(0, (tonumber(state.hairball) or 0) - elapsed)
        if rem_hair > 0 then
            player._yuna_hairball_ready_at = now + rem_hair
        end
        if state.hood_up ~= nil then
            SetYunaHood(player, state.hood_up == true, true)
        end
        if type(state.stamina) == "number" then
            player:SetYunaStamina(state.stamina)
        end
        if type(state.mana) == "number" then
            player:SetYunaMana(state.mana)
        end
        Bell.RestoreSwapState(player, rem_exh, state.death_id)
        if state.bell_equipped then
            Bell.EquipFromInventory(player)
        end
        Bell.Tick(player)
    end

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
    inst:ListenForEvent("respawnfromghost", Bell.CheckSource)
    inst:ListenForEvent("ms_respawnedfromghost", onbecamehuman)
    inst:ListenForEvent("ms_becameghost", onbecameghost)
    inst:ListenForEvent("ms_playerseamlessswaped", function(player)
        GrantStartingRecipes(player)
        if player:HasTag("playerghost") then
            onbecameghost(player)
        else
            onbecamehuman(player)
        end
    end)

    GrantStartingRecipes(inst)
    ApplyHoodVisuals(inst)
    UpdateYunaCombat(inst)
    UpdateYunaNightVision(inst)

    inst.OnSave = OnSave
    inst.OnLoad = OnLoad
    inst.OnNewSpawn = OnNewSpawn
    require("yuna_burrow").AttachPlayer(inst)
    inst.OnDespawn = function(player)
        Spirit.Return(player, false)
    end
end

return MakePlayerCharacter("yuna", prefabs, assets, common_postinit, master_postinit)
