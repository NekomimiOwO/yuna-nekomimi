PrefabFiles = {
    "yuna",
    "yuna_none",
    "yuna_spirit",
    "yuna_meditate_fx",
    "yuna_blink_fx",
    "yuna_spirit_bell",
    "yuna_strawball",
    "yuna_catcoon_kit",
    "yuna_catcoon_collar",
    "yuna_catcoon_guide",
    "yuna_catcoon_soul",
    "yuna_burrow_exit",
}

Assets = {
    Asset("IMAGE", "images/yuna_bell_slot.tex"),
    Asset("ATLAS", "images/yuna_bell_slot.xml"),
    Asset("IMAGE", "images/yuna_actions.tex"),
    Asset("ATLAS", "images/yuna_actions.xml"),
    Asset("IMAGE", "images/yuna_stamina_icon.tex"),
    Asset("ATLAS", "images/yuna_stamina_icon.xml"),
    Asset("IMAGE", "images/saveslot_portraits/yuna.tex"),
    Asset("ATLAS", "images/saveslot_portraits/yuna.xml"),

    Asset("IMAGE", "images/selectscreen_portraits/yuna.tex"),
    Asset("ATLAS", "images/selectscreen_portraits/yuna.xml"),

    Asset("IMAGE", "images/selectscreen_portraits/yuna_silho.tex"),
    Asset("ATLAS", "images/selectscreen_portraits/yuna_silho.xml"),

    Asset("IMAGE", "bigportraits/yuna.tex"),
    Asset("ATLAS", "bigportraits/yuna.xml"),

    Asset("IMAGE", "bigportraits/yuna_none.tex"),
    Asset("ATLAS", "bigportraits/yuna_none.xml"),

    Asset("IMAGE", "images/map_icons/yuna.tex"),
    Asset("ATLAS", "images/map_icons/yuna.xml"),

    Asset("IMAGE", "images/avatars/avatar_yuna.tex"),
    Asset("ATLAS", "images/avatars/avatar_yuna.xml"),

    Asset("IMAGE", "images/avatars/avatar_ghost_yuna.tex"),
    Asset("ATLAS", "images/avatars/avatar_ghost_yuna.xml"),

    Asset("IMAGE", "images/avatars/self_inspect_yuna.tex"),
    Asset("ATLAS", "images/avatars/self_inspect_yuna.xml"),

    Asset("IMAGE", "images/names_yuna.tex"),
    Asset("ATLAS", "images/names_yuna.xml"),

    Asset("IMAGE", "images/names_gold_yuna.tex"),
    Asset("ATLAS", "images/names_gold_yuna.xml"),

    Asset("ANIM", "anim/yuna.zip"),
    Asset("ANIM", "anim/yuna_bird_flight.zip"),
    Asset("ANIM", "anim/ghost_yuna_build.zip"),
}

AddMinimapAtlas("images/map_icons/yuna.xml")

local require = GLOBAL.require
require("yuna_clothing")()

local STRINGS = GLOBAL.STRINGS
local TUNING = GLOBAL.TUNING
local BELL_SLOT = "yuna_spirit_bell"
GLOBAL.EQUIPSLOTS.YUNA_SPIRIT_BELL = BELL_SLOT

-- Keep the food's original classification for every other character.
GLOBAL.FOODTYPE.YUNA_HONEY = "YUNA_HONEY"
AddPrefabPostInitAny(function(inst)
    if inst:HasTag("honeyed") and inst.components.edible ~= nil then
        inst:AddTag("edible_YUNA_HONEY")
    end
end)

-- Load Mod Configuration into TUNING
TUNING.YUNA_HEALTH = GetModConfigData("YUNA_HEALTH") or 150
TUNING.YUNA_HUNGER = GetModConfigData("YUNA_HUNGER") or 150
TUNING.YUNA_SANITY = GetModConfigData("YUNA_SANITY") or 150
TUNING.YUNA_QUAD_SPEED_MULT = GetModConfigData("QUAD_SPEED_MULT") or 1.25
TUNING.YUNA_QUAD_HUNGER_MULT = GetModConfigData("QUAD_HUNGER_MULT") or 1.15
-- Old worlds may still have "always" saved. Enabled vision requires the feral stance at night.
TUNING.YUNA_NIGHT_VISION_MODE = GetModConfigData("NIGHT_VISION_MODE") == "off" and "off" or "quad"
TUNING.YUNA_CLAW_DAMAGE = GetModConfigData("CLAW_DAMAGE") or 27.2
TUNING.YUNA_DEFAULT_HOOD = GetModConfigData("DEFAULT_HOOD") or false
local long_follow_cfg = GetModConfigData("CATCOON_LONG_FOLLOW")
if long_follow_cfg == nil then long_follow_cfg = "medium" end
TUNING.YUNA_CATCOON_LONG_FOLLOW = long_follow_cfg ~= false and long_follow_cfg ~= "off"
TUNING.YUNA_CATCOON_ROUTE_SPEED = (long_follow_cfg == "light" or long_follow_cfg == "medium" or long_follow_cfg == "high")
    and long_follow_cfg or (TUNING.YUNA_CATCOON_LONG_FOLLOW and "medium" or "off")
TUNING.YUNA_BLINK_MANA_COST = 20
TUNING.YUNA_BLINK_COOLDOWN = 4.0
TUNING.YUNA_FERAL_DAMAGE_MULT = 1.25
TUNING.YUNA_BLEED_DPS = 4
TUNING.YUNA_BLEED_TICKS = 4
TUNING.YUNA_MONSTER_MEAT_SANITY_MULT = 0.5
TUNING.YUNA_MEDITATE_MANA_RATE = 1.5
TUNING.YUNA_MEDITATE_STAMINA_RATE = 4.0
TUNING.YUNA_MEDITATE_HEAL_RATE = 0.5
TUNING.YUNA_MEDITATE_HEAL_STAMINA_COST = 2.5
TUNING.YUNA_MEDITATE_HUNGER_COST = 0.1

local KEY_QUADRUPED_NAME = GetModConfigData("KEY_QUADRUPED") or "KEY_Z"
local hood_key = GetModConfigData("KEY_HOOD") or "KEY_H"
local KEY_HOOD_NAME = hood_key
if hood_key ~= "NONE" then
    for _, key in GLOBAL.ipairs({ hood_key, "KEY_H", "KEY_C", "KEY_V", "KEY_X", "KEY_Z", "KEY_B", "KEY_G", "KEY_J", "KEY_K", "KEY_R" }) do
        if key ~= KEY_QUADRUPED_NAME then
            KEY_HOOD_NAME = key
            break
        end
    end
end
TUNING.YUNA_QUADRUPED_KEY = KEY_QUADRUPED_NAME
TUNING.YUNA_HOOD_KEY = KEY_HOOD_NAME

local spirit_key = GetModConfigData("KEY_SPIRIT") or "KEY_X"
-- Resolve collisions with controls already configured in older worlds.
for _, key in GLOBAL.ipairs({ spirit_key, "KEY_X", "KEY_V", "KEY_B" }) do
    if key ~= KEY_QUADRUPED_NAME and key ~= KEY_HOOD_NAME then
        TUNING.YUNA_SPIRIT_KEY = key
        break
    end
end

local dodge_key = GetModConfigData("KEY_DODGE") or "MOUSEBUTTON_MIDDLE"
for _, key in GLOBAL.ipairs({ dodge_key, "MOUSEBUTTON_MIDDLE", "KEY_C", "KEY_V", "KEY_B", "KEY_G", "KEY_J", "KEY_K" }) do
    if key ~= KEY_QUADRUPED_NAME and key ~= KEY_HOOD_NAME and key ~= TUNING.YUNA_SPIRIT_KEY then
        TUNING.YUNA_DODGE_KEY = key
        break
    end
end

local meditate_key = GetModConfigData("KEY_MEDITATE") or "KEY_V"
for _, key in GLOBAL.ipairs({ meditate_key, "KEY_V", "KEY_B", "KEY_C", "KEY_G", "KEY_J", "KEY_K" }) do
    if key ~= KEY_QUADRUPED_NAME and key ~= KEY_HOOD_NAME and key ~= TUNING.YUNA_SPIRIT_KEY and key ~= TUNING.YUNA_DODGE_KEY then
        TUNING.YUNA_MEDITATE_KEY = key
        break
    end
end

-- Optional emergency key that resets every draggable Yuna HUD widget. A key that
-- another Yuna control already uses is ignored instead of stealing it.
local hud_reset_key = GetModConfigData("KEY_HUD_RESET")
if hud_reset_key == nil then hud_reset_key = "KEY_F7" end
if hud_reset_key == KEY_QUADRUPED_NAME or hud_reset_key == KEY_HOOD_NAME
    or hud_reset_key == TUNING.YUNA_SPIRIT_KEY or hud_reset_key == TUNING.YUNA_DODGE_KEY
    or hud_reset_key == TUNING.YUNA_MEDITATE_KEY then
    hud_reset_key = "NONE"
end
TUNING.YUNA_HUD_RESET_KEY = hud_reset_key

-- The host can choose a language for their own UI. Guests use their game locale.
local L = require("yuna_strings")
local dedicated = GLOBAL.TheNet:IsDedicated()
local server = dedicated or GLOBAL.TheNet:GetIsServer()
local local_host = not dedicated and (server or GLOBAL.TheNet:GetIsHosting())
local selected = (server or local_host) and GetModConfigData("YUNA_LANGUAGE") or nil
if local_host and not server and selected == nil then
    -- Fallback if temp_config_options is unavailable in a local environment.
    selected = GetModConfigData("YUNA_LANGUAGE", true)
end
local dialogue = server and selected or nil
if dedicated and (dialogue == nil or dialogue == "auto") then
    -- With caves, DST starts both shards as dedicated servers and passes the
    -- host's game language to both through cluster_language.
    dialogue = GLOBAL.TheNet:GetDefaultServerLanguage()
end
local interface_language = dedicated and "en" or GLOBAL.LOC.GetLocaleCode()
if local_host and selected ~= nil and selected ~= "auto" then
    interface_language = selected
end
L.SetLanguage(interface_language, dialogue)

-- Character Select Screen Strings
STRINGS.CHARACTER_TITLES.yuna = L.title
STRINGS.CHARACTER_NAMES.yuna = "Yuna"
STRINGS.CHARACTER_ABOUTME.yuna = L.about
STRINGS.CHARACTER_DESCRIPTIONS.yuna = GLOBAL.table.concat({
    L.trait_bell,
    L.trait_spirit,
    L.trait_catcoon,
    L.trait_feral,
    L.trait_diet,
    L.trait_accuracy,
}, "\n")
STRINGS.CHARACTER_QUOTES.yuna = L.quote
STRINGS.CHARACTER_SURVIVABILITY.yuna = L.survival

-- Only the lobby details panel has a survival heading beside its portrait.
AddClassPostConstruct("widgets/redux/characterselect", function(self)
    local details = self.selectedportrait
    if not details or not details.survivability_title or not details.SetPortrait then return end

    local Text = require("widgets/text")
    local resources = details.survivability_title:AddChild(Text(GLOBAL.HEADERFONT, 18, "", GLOBAL.UICOLOURS.GOLD_UNIMPORTANT))
    resources:SetPosition(0, -48)
    local function Refresh(character)
        if character == "yuna" then
            resources:SetString(L.selection_resources:format(TUNING.YUNA_MAX_MANA or 100, TUNING.YUNA_MAX_STAMINA or 100))
            resources:Show()
        else
            resources:Hide()
        end
    end
    local set_portrait = details.SetPortrait
    function details:SetPortrait(character, ...)
        set_portrait(self, character, ...)
        Refresh(character)
    end
    Refresh(details.currentcharacter)
end)

-- Custom speech strings
STRINGS.CHARACTERS.YUNA = require "speech_yuna"

-- In-game character & skin names
STRINGS.NAMES.YUNA = "Yuna"
STRINGS.SKIN_NAMES.yuna_none = "Yuna"

local skin_modes = {
    {
        type = "ghost_skin",
        anim_bank = "ghost",
        idle_anim = "idle",
        scale = 0.75,
        offset = { 0, -25 }
    },
}

AddModCharacter("yuna", "FEMALE", skin_modes)
modimport("scripts/yuna_feral.lua")

local Burrow = require("yuna_burrow")
Burrow.Register()
Burrow.BlockRecipePlacement(GLOBAL.Map)
AddPrefabPostInit("world", function()
    Burrow.BlockRecipePlacement(GLOBAL.Map)
end)
AddComponentPostInit("builder", Burrow.BlockBuilding)
AddComponentPostInit("deployable", Burrow.BlockDeploying)
AddClassPostConstruct("components/inventoryitem_replica", Burrow.BlockDeploying)
AddComponentPostInit("birdspawner", Burrow.FilterBirdSpawns)
AddComponentPostInit("frograin", Burrow.FilterFrogRain)
AddBrainPostInit("rabbitbrain", Burrow.ConfigureRabbitBrain)
AddBrainPostInit("molebrain", Burrow.ConfigureMoleBrain)
local Bond = require("yuna_catcoon_bond")
local pet_catcoon = AddAction("YUNA_PET_CATCOON", L.bond_pet, Bond.Pet)
pet_catcoon.rmb = false
pet_catcoon.distance = 2
pet_catcoon.priority = 3
pet_catcoon.invalid_hold_action = true
pet_catcoon.strfn = function(act)
    return act.target ~= nil and act.target:HasTag("sleeping") and "WAKE" or "PET"
end
GLOBAL.STRINGS.ACTIONS.YUNA_PET_CATCOON = { PET = L.bond_pet, WAKE = L.bond_wake }
AddStategraphActionHandler("wilson", GLOBAL.ActionHandler(pet_catcoon, "doshortaction"))
AddStategraphActionHandler("wilson_client", GLOBAL.ActionHandler(pet_catcoon, "doshortaction"))

local Companion = require("yuna_catcoon_companion")
Companion.DepartRoom = Burrow.StepCalledResident
local CatcoonProgress = require("yuna_catcoon_progress")
local CatcoonProtection = require("yuna_catcoon_protection")
AddComponentPostInit("burnable", CatcoonProtection.ConfigureBurnable)
AddComponentPostInit("propagator", CatcoonProtection.ConfigurePropagator)
AddComponentPostInit("explosive", CatcoonProtection.ConfigureExplosive)
AddPrefabPostInit("beemine", CatcoonProtection.ConfigureBeeMine)
AddPrefabPostInit("bee", CatcoonProtection.ConfigureBee)
Bond.OnActivity = Companion.Activity
Bond.OnCollarChanged = Companion.Refresh
Bond.OnGoingHome = Companion.GoingHome
Bond.OnRetreatChanged = Companion.SyncRetreatSpeed
Bond.OnHealthChanged = Companion.SyncOwnerHealthById
Bond.MayFollow = Companion.MayFollow
Bond.IsGift = Companion.IsGift
Bond.OnGift = Companion.GivenGift

local function CatcoonAction(id, label, fn)
    local action = AddAction(id, label, fn)
    action.rmb = true
    action.distance = 2
    action.priority = 3
    action.invalid_hold_action = true
    AddStategraphActionHandler("wilson", GLOBAL.ActionHandler(action, "doshortaction"))
    AddStategraphActionHandler("wilson_client", GLOBAL.ActionHandler(action, "doshortaction"))
end

CatcoonAction("YUNA_FIT_COLLAR", L.collar_fit, Companion.Fit)
CatcoonAction("YUNA_CATCOON_MENU", L.collar_menu, Companion.Menu)
AddComponentAction("SCENE", "trader", function(inst, doer, actions, right)
    Bond.Collect(inst, doer, actions, right)
    Companion.CollectMenu(inst, doer, actions, right)
end)
AddModRPCHandler("yuna_catcoon", "command", Companion.Command)
AddModRPCHandler("yuna_catcoon", "surface_order", Companion.SurfaceOrder)
AddClientModRPCHandler("yuna_catcoon", "menu", function(...)
    if GLOBAL.ThePlayer and GLOBAL.ThePlayer.prefab == "yuna" then
        local Panel = require("widgets/yuna_catcoon_panel")
        GLOBAL.TheFrontEnd:PushScreen(Panel(...))
    end
end)
AddClientModRPCHandler("yuna_catcoon", "menu_sync", function(guid, mode, order)
    if GLOBAL.TheFrontEnd == nil then return end
    local screen = GLOBAL.TheFrontEnd:GetActiveScreen()
    if screen and screen.name == "YunaCatcoon" and screen.SyncState then
        screen:SyncState(guid, mode, order)
    end
end)
AddClientModRPCHandler("yuna_catcoon", "guide", function()
    if GLOBAL.ThePlayer ~= nil and GLOBAL.ThePlayer:IsValid() then
        local GuideScreen = require("widgets/yuna_catcoon_guide_screen")
        GLOBAL.TheFrontEnd:PushScreen(GuideScreen())
    end
end)
local function AttachYunaSwapState(player)
    local swapper = player.components.seamlessplayerswapper
    if swapper == nil then return end
    local swap = swapper.OnSeamlessCharacterSwap
    swapper.OnSeamlessCharacterSwap = function(self, old_player, ...)
        local saved_state
        if player.prefab == "wonkey" and old_player ~= nil and old_player.prefab == "yuna"
            and old_player._yuna_capture_swap ~= nil then
            player._yuna_swap_state = old_player:_yuna_capture_swap()
        elseif player.prefab == "yuna" and old_player ~= nil and old_player.prefab == "wonkey" then
            saved_state = old_player._yuna_swap_state
        end
        local ret = swap(self, old_player, ...)
        if saved_state ~= nil and player._yuna_restore_swap ~= nil then
            player:_yuna_restore_swap(saved_state)
        end
        return ret
    end
end
AddPrefabPostInit("yuna", function(player)
    if GLOBAL.TheWorld.ismastersim then
        Companion.Track(player)
        CatcoonProgress.AttachPlayerSwap(player)
        AttachYunaSwapState(player)
    end
end)
AddPrefabPostInit("wonkey", function(player)
    if not GLOBAL.TheWorld.ismastersim then return end
    CatcoonProgress.AttachPlayerSwap(player)
    AttachYunaSwapState(player)
    local save, load = player.OnSave, player.OnLoad
    player.OnSave = function(inst, data, ...)
        CatcoonProgress.SavePlayerXP(inst, data)
        if type(inst._yuna_swap_state) == "table" then
            local src = inst._yuna_swap_state
            local elapsed = math.max(0, GLOBAL.GetTime() - (GLOBAL.tonumber(src.saved_at) or GLOBAL.GetTime()))
            data.yuna_swap_state = {
                exhaustion = math.max(0, (GLOBAL.tonumber(src.exhaustion) or 0) - elapsed),
                hairball = math.max(0, (GLOBAL.tonumber(src.hairball) or 0) - elapsed),
                mana = src.mana,
                stamina = src.stamina,
                hood_up = src.hood_up == true,
                death_id = src.death_id,
                bell_equipped = src.bell_equipped == true,
            }
        end
        if save then return save(inst, data, ...) end
    end
    player.OnLoad = function(inst, data, ...)
        if data then
            CatcoonProgress.LoadPlayerXP(inst, data)
            if type(data.yuna_swap_state) == "table" then
                local src = data.yuna_swap_state
                inst._yuna_swap_state = {
                    exhaustion = GLOBAL.tonumber(src.exhaustion) or 0,
                    hairball = GLOBAL.tonumber(src.hairball) or 0,
                    mana = type(src.mana) == "number" and src.mana or nil,
                    stamina = type(src.stamina) == "number" and src.stamina or nil,
                    hood_up = src.hood_up == true,
                    death_id = src.death_id,
                    bell_equipped = src.bell_equipped == true,
                    saved_at = GLOBAL.GetTime(),
                }
            end
        end
        if load then return load(inst, data, ...) end
    end
end)

STRINGS.NAMES.YUNA_CATCOON_COLLAR = L.collar_item
STRINGS.RECIPE_DESC.YUNA_CATCOON_COLLAR = L.collar_recipe
STRINGS.CHARACTERS.GENERIC.DESCRIBE.YUNA_CATCOON_COLLAR = L.speech.collar_inspect
STRINGS.CHARACTERS.YUNA.DESCRIBE.YUNA_CATCOON_COLLAR = L.speech.collar_inspect_yuna
RegisterInventoryItemAtlas("images/inventoryimages/yuna_catcoon_collar.xml", "yuna_catcoon_collar.tex")
AddMinimapAtlas("images/inventoryimages/yuna_catcoon_collar.xml")
AddCharacterRecipe("yuna_catcoon_collar", {
    Ingredient("rope", 2), Ingredient("goldnugget", 1),
    Ingredient("petals", 2),
}, GLOBAL.TECH.NONE, {
    builder_tag = "yuna",
    atlas = "images/inventoryimages/yuna_catcoon_collar.xml",
    image = "yuna_catcoon_collar.tex",
}, { "TOOLS" })

STRINGS.NAMES.YUNA_CATCOON_GUIDE = L.guide_item
STRINGS.RECIPE_DESC.YUNA_CATCOON_GUIDE = L.guide_recipe
STRINGS.CHARACTERS.GENERIC.DESCRIBE.YUNA_CATCOON_GUIDE = L.speech.guide_inspect
STRINGS.CHARACTERS.YUNA.DESCRIBE.YUNA_CATCOON_GUIDE = L.speech.guide_inspect_yuna
RegisterInventoryItemAtlas("images/inventoryimages/yuna_catcoon_guide.xml", "yuna_catcoon_guide.tex")
AddCharacterRecipe("yuna_catcoon_guide", {
    Ingredient("cutgrass", 3), Ingredient("log", 2),
    Ingredient("petals", 2),
}, GLOBAL.TECH.NONE, {
    builder_tag = "yuna",
    atlas = "images/inventoryimages/yuna_catcoon_guide.xml",
    image = "yuna_catcoon_guide.tex",
}, { "TOOLS" })
local read_guide = AddAction("YUNA_READ_CATCOON_GUIDE", L.guide_read, function(act)
    local doer, item = act.doer, act.invobject
    if doer == nil or not doer:IsValid() or doer:HasAnyTag("playerghost", "dead")
        or item == nil or not item:IsValid() or not item:HasTag("yuna_catcoon_guide") then
        return false
    end
    SendModRPCToClient(GetClientModRPC("yuna_catcoon", "guide"), doer.userid)
    return true
end)
read_guide.rmb = true
read_guide.priority = 3
read_guide.invalid_hold_action = true
AddStategraphActionHandler("wilson", GLOBAL.ActionHandler(read_guide, "doshortaction"))
AddStategraphActionHandler("wilson_client", GLOBAL.ActionHandler(read_guide, "doshortaction"))
AddComponentAction("INVENTORY", "inventoryitem", function(inst, doer, actions)
    if inst:HasTag("yuna_catcoon_guide") and doer ~= nil and doer:IsValid()
        and not doer:HasAnyTag("playerghost", "dead", "riding") then
        table.insert(actions, read_guide)
    end
end)

local YUNA_CHARACTER_FISHING = { "fishingrod", "oceanfishingrod" }

AddClassPostConstruct("widgets/redux/craftingmenu_widget", function(self)
    local old_ApplyFilters = self.ApplyFilters
    self.ApplyFilters = function(widget, ...)
        old_ApplyFilters(widget, ...)
        if widget.owner == nil or widget.owner.prefab ~= "yuna"
            or widget.current_filter_name ~= "CHARACTER"
            or widget.crafting_hud == nil or widget.crafting_hud.valid_recipes == nil then
            return
        end
        local existing = {}
        for _, entry in ipairs(widget.filtered_recipes) do
            if entry.recipe ~= nil then
                existing[entry.recipe.name] = true
            end
        end
        local added = false
        for _, recipe_name in ipairs(YUNA_CHARACTER_FISHING) do
            local data = widget.crafting_hud.valid_recipes[recipe_name]
            if data ~= nil and not existing[recipe_name]
                and not data.meta.hide_due_to_missing_skin
                and data.meta.build_state ~= "hide" then
                table.insert(widget.filtered_recipes, data)
                added = true
            end
        end
        if added then
            if widget.crafting_hud:IsCraftingOpen() then
                widget:UpdateRecipeGrid(widget.focus and not GLOBAL.TheFrontEnd.tracking_mouse)
            elseif widget.recipe_grid ~= nil then
                widget.recipe_grid.dirty = true
            end
        end
    end

    local old_UpdateFilterButtons = self.UpdateFilterButtons
    self.UpdateFilterButtons = function(widget, ...)
        local rebuild = old_UpdateFilterButtons(widget, ...)
        if widget.owner == nil or widget.owner.prefab ~= "yuna"
            or widget.filter_buttons == nil or widget.crafting_hud == nil
            or widget.crafting_hud.valid_recipes == nil then
            return rebuild
        end
        local button = widget.filter_buttons["CHARACTER"]
        if button == nil then return rebuild end
        local has_buffered = false
        local extra_can_build = 0
        local has_unlocked = false
        for _, recipe_name in ipairs(YUNA_CHARACTER_FISHING) do
            local data = widget.crafting_hud.valid_recipes[recipe_name]
            if data ~= nil then
                if data.meta.can_build then
                    extra_can_build = extra_can_build + 1
                    if data.meta.build_state == "buffered" then
                        has_buffered = true
                    end
                elseif data.meta.build_state == "no_ingredients" then
                    has_unlocked = true
                end
            end
        end
        if button.bg ~= nil then
            if has_buffered then
                button.bg:SetTexture(GLOBAL.resolvefilepath(GLOBAL.CRAFTING_ATLAS), "filterslot_bg_buffered.tex")
            elseif (button.num_can_build or 0) == 0 and extra_can_build > 0 then
                button.bg:SetTexture(GLOBAL.resolvefilepath(GLOBAL.CRAFTING_ATLAS), "filterslot_bg_highlight.tex")
            end
        end
        if has_unlocked then
            button.has_unlocked = true
        end
        return rebuild
    end
end)

local Home = require("yuna_catcoon_home")
Companion.ReleaseResident = Home.CallResident
Companion.OnRefresh = Home.SyncName
local Fragment = require("yuna_catcoon_fragment")
CatcoonAction("YUNA_APPLY_CATCOON_FRAGMENT", L.fragment_apply, Home.UseFragment)
AddComponentAction("USEITEM", "inventoryitem", function(item, player, target, actions, right)
    Companion.CollectFit(item, player, target, actions, right)
    Home.CollectFragment(item, player, target, actions, right)
end)
STRINGS.NAMES.YUNA_CATCOON_FRAGMENT = L.fragment_name
STRINGS.CHARACTERS.GENERIC.DESCRIBE.YUNA_CATCOON_FRAGMENT = L.speech.fragment_inspect
RegisterInventoryItemAtlas("images/inventoryimages/yuna_catcoon_fragment.xml", "yuna_catcoon_fragment.tex")
Bond.OnDeath = Home.CatDied
Bond.OnStumpLost = Home.StumpLost
Bond.LivesLeft = Home.LivesLeft
local catcoon_rite = AddAction("YUNA_CATCOON_RITE", L.spirit_rite, Home.Rite)
catcoon_rite.rmb = true
catcoon_rite.distance = 2
catcoon_rite.priority = 4
catcoon_rite.invalid_hold_action = true
AddStategraphActionHandler("wilson", GLOBAL.ActionHandler(catcoon_rite, "dolongaction"))
AddStategraphActionHandler("wilson_client", GLOBAL.ActionHandler(catcoon_rite, "dolongaction"))
local relocate = AddAction("YUNA_MOVE_HOME", L.move_home, Home.Start)
relocate.rmb = true
relocate.priority = 2
relocate.distance = 2
relocate.invalid_hold_action = true
AddStategraphActionHandler("wilson", GLOBAL.ActionHandler(relocate, "doshortaction"))
AddStategraphActionHandler("wilson_client", GLOBAL.ActionHandler(relocate, "doshortaction"))
AddComponentAction("SCENE", "workable", function(inst, doer, actions, right)
    Home.Collect(inst, doer, actions, right)
    Home.CollectRite(inst, doer, actions, right)
end)
local settle = AddAction("YUNA_SETTLE_HOME", L.move_home, Home.Settle)
settle.distance = 1.5
AddStategraphActionHandler("catcoon", GLOBAL.ActionHandler(settle, "gohome"))

STRINGS.NAMES.YUNA_CATCOON_KIT = L.move_kit
STRINGS.RECIPE_DESC.YUNA_CATCOON_KIT = L.move_recipe
STRINGS.CHARACTERS.GENERIC.DESCRIBE.YUNA_CATCOON_KIT = L.speech.move_inspect
STRINGS.NAMES.YUNA_ABANDONED_STUMP = L.move_old
STRINGS.CHARACTERS.GENERIC.DESCRIBE.YUNA_ABANDONED_STUMP = L.speech.move_abandoned
RegisterInventoryItemAtlas("images/inventoryimages/yuna_catcoon_kit.xml", "yuna_catcoon_kit.tex")
AddCharacterRecipe("yuna_catcoon_kit", {
    Ingredient("boards", 4), Ingredient("rope", 2),
    Ingredient("cutgrass", 6), Ingredient("honey", 1),
}, GLOBAL.TECH.NONE, {
    builder_tag = "yuna",
    atlas = "images/inventoryimages/yuna_catcoon_kit.xml",
    image = "yuna_catcoon_kit.tex",
    placer = "yuna_catcoon_kit_placer",
    min_spacing = 3,
    no_deconstruction = true,
    testfn = Home.CanPlace,
}, { "STRUCTURES" })

local Fetch = require("yuna_fetch")
AddBrainPostInit("catcoonbrain", function(brain)
    Burrow.ConfigureCatcoonBrain(brain)
    Fetch.ConfigureBrain(brain)
    Bond.ConfigureBrain(brain)
    Home.ConfigureBrain(brain)
    Companion.ConfigureBrain(brain)
end)
AddPrefabPostInit("catcoon", function(cat)
    Companion.InitNameplate(cat)
    Fetch.AttachCatcoon(cat)
    if GLOBAL.TheWorld.ismastersim then
        Companion.Attach(cat)
        CatcoonProtection.Attach(cat)
        Fragment.Attach(cat)
        cat:ListenForEvent("attacked", Home.Cancel)
        cat:ListenForEvent("onremove", Home.Cancel)
    end
end)
AddPrefabPostInit("catcoonden", function(den)
    Home.InitLabel(den)
    Fetch.AttachStump(den)
    Home.AttachStump(den)
end)
STRINGS.NAMES.YUNA_BURROW_EXIT = L.den_exit
STRINGS.CHARACTERS.GENERIC.DESCRIBE.YUNA_BURROW_EXIT = L.speech.den_inspect
STRINGS.CHARACTERS.YUNA.DESCRIBE.YUNA_BURROW_EXIT = L.speech.den_inspect
local function RegisterPassageAction(id, label, priority)
    local action = AddAction(id, label, Burrow.Start)
    action.rmb = true
    action.priority = priority or 1
    action.distance = 1.5
    AddStategraphActionHandler("wilson", GLOBAL.ActionHandler(action, "jumpin_pre"))
    AddStategraphActionHandler("wilson_client", GLOBAL.ActionHandler(action, "jumpin_pre"))
end
RegisterPassageAction("YUNA_ENTER_DEN", L.den_enter)
-- The native Ransack action appears on both mouse buttons at the stump.
-- Keep it on left click and give Yuna's right-click entry precedence.
RegisterPassageAction("YUNA_ENTER_STUMP", L.stump_enter, GLOBAL.ACTIONS.ACTIVATE.priority + 1)
RegisterPassageAction("YUNA_EXIT_DEN", L.den_leave)
local open_den = AddAction("YUNA_OPEN_DEN", L.den_open_guests, Burrow.OpenForGuests)
open_den.rmb = true
open_den.distance = 1.5
open_den.invalid_hold_action = true
AddStategraphActionHandler("wilson", GLOBAL.ActionHandler(open_den, "domediumaction"))
AddStategraphActionHandler("wilson_client", GLOBAL.ActionHandler(open_den, "domediumaction"))
AddStategraphState("wilson", Burrow.state)
AddPlayerPostInit(Burrow.AttachGuest)
AddComponentPostInit("playeractionpicker", Burrow.AttachGuestPicker)
AddComponentPostInit("follower", Burrow.BlockFollowerPorting)
AddComponentAction("SCENE", "yuna_passage", Burrow.Collect)
local function AddBurrowEntrance(inst)
    if GLOBAL.TheWorld.ismastersim then inst:AddComponent("yuna_passage") end
end
AddPrefabPostInit("rabbithole", AddBurrowEntrance)
AddPrefabPostInit("molehill", AddBurrowEntrance)
AddPrefabPostInit("catcoonden", AddBurrowEntrance)

local Spirit = require("yuna_projection")
local Controls = require("yuna_spirit_controls")
local Skills = require("yuna_skills")
AddComponentPostInit("playeractionpicker", Skills.AttachClawActions)
AddStategraphState("wilson", Spirit.state)
AddStategraphState("wilson", Spirit.return_state)
AddStategraphState("wilson", Skills.meditate_state)
AddStategraphState("wilson", Skills.hood_state)
AddStategraphState("wilsonghost", Spirit.ghost_state)
AddStategraphState("bird", Spirit.bird_fly_state)
AddStategraphPostInit("bird", function(sg)
    Spirit.ConfigureBird(sg)
    Burrow.ConfigureBird(sg)
end)
AddStategraphPostInit("catcoon", Spirit.ConfigureCatcoon)
AddStategraphPostInit("gingerbreadpig", Spirit.ConfigureGingerbreadPig)
AddComponentPostInit("combat", Spirit.ConfigureShadowCombat)
AddModRPCHandler("yuna", "project", Spirit.Toggle)
AddModRPCHandler("yuna", "possess", Spirit.Possess)
AddModRPCHandler("yuna", "drive", Spirit.Drive)
AddModRPCHandler("yuna", "special", Spirit.Special)
AddModRPCHandler("yuna", "dodge", Skills.Dodge)
AddModRPCHandler("yuna", "meditate", Skills.ToggleMeditate)

-- Locomotor also covers peaceful mod creatures with no combat component.
AddComponentPostInit("locomotor", function(self, inst)
    if GLOBAL.TheWorld.ismastersim then
        inst:DoTaskInTime(0, Spirit.ConfigureHost)
    end
end)

local Bell = require("yuna_bell")
STRINGS.NAMES.YUNA_SPIRIT_BELL = L.bell
TUNING.STARTING_ITEM_IMAGE_OVERRIDE = TUNING.STARTING_ITEM_IMAGE_OVERRIDE or {}
TUNING.STARTING_ITEM_IMAGE_OVERRIDE.yuna_spirit_bell = {
    atlas = "images/inventoryimages/yuna_spirit_bell.xml",
    image = "yuna_spirit_bell_charged.tex",
}
STRINGS.RECIPE_DESC.YUNA_SPIRIT_BELL = L.recipe
STRINGS.CHARACTERS.GENERIC.DESCRIBE.YUNA_SPIRIT_BELL = L.speech.bell_inspect
STRINGS.CHARACTERS.YUNA.DESCRIBE.YUNA_SPIRIT_BELL = L.speech.bell_yuna
AddCharacterRecipe("yuna_spirit_bell", {
    Ingredient("goldnugget", 2),
    Ingredient("silk", 1),
    Ingredient("nightmarefuel", 1),
}, GLOBAL.TECH.NONE, {
    builder_tag = "yuna",
    atlas = "images/inventoryimages/yuna_spirit_bell.xml",
    image = "yuna_spirit_bell.tex",
    no_deconstruction = true,
    getlimitedrecipecount = Bell.CraftLimit,
    canbuild = Bell.CanCraft,
}, { "MAGIC" })

STRINGS.NAMES.YUNA_STRAWBALL = L.strawball
STRINGS.RECIPE_DESC.YUNA_STRAWBALL = L.strawball_recipe
STRINGS.CHARACTERS.GENERIC.DESCRIBE.YUNA_STRAWBALL = L.speech.strawball_inspect
STRINGS.CHARACTERS.YUNA.DESCRIBE.YUNA_STRAWBALL = L.speech.strawball_yuna
AddCharacterRecipe("yuna_strawball", { Ingredient("cutgrass", 3) }, GLOBAL.TECH.NONE, {
    builder_tag = "yuna",
    atlas = "images/inventoryimages/yuna_strawball.xml",
    image = "yuna_strawball.tex",
}, { "TOOLS" })
local throw_ball = AddAction("YUNA_THROW_STRAWBALL", L.throw_strawball, Fetch.Throw)
throw_ball.rmb = true
throw_ball.distance = Fetch.THROW_RANGE
throw_ball.customarrivecheck = function() return true end
throw_ball.invalid_hold_action = true
AddStategraphActionHandler("wilson", GLOBAL.ActionHandler(throw_ball, Fetch.ThrowState))
AddStategraphActionHandler("wilson_client", GLOBAL.ActionHandler(throw_ball, Fetch.ThrowState))
AddComponentAction("POINT", "inventoryitem", Fetch.CollectThrow)

AddPrefabPostInit("skeleton_player", Bell.HookSkeleton)
AddPrefabPostInit("shallow_grave_player", Bell.HookSkeleton)

AddComponentPostInit("playercontroller", function(self)
    local old_GetRightMouseAction = self.GetRightMouseAction
    self.GetRightMouseAction = function(pc, ...)
        if pc.inst == GLOBAL.ThePlayer and pc.inst.prefab == "yuna"
            and pc.inst:HasTag("playerghost") and pc.inst._projectionview == nil
            and Controls.ShouldSuppressGhostRMB(pc.inst) then
            return nil
        end
        return old_GetRightMouseAction(pc, ...)
    end
end)

AddClassPostConstruct("widgets/skinspuppet", function(self)
    local change_emote = self.DoChangeEmote
    function self:DoChangeEmote(...)
        if self.prefabname == "yuna" and self.queued_change_slot == "hand" then
            self.queued_change_slot = ""
            return
        end
        return change_emote(self, ...)
    end
end)

AddClassPostConstruct("widgets/hoverer", function(self)
    local old_OnUpdate = self.OnUpdate
    self.OnUpdate = function(hoverer, ...)
        old_OnUpdate(hoverer, ...)
        Controls.UpdateHover(hoverer)
    end
end)

AddClassPostConstruct("widgets/inventorybar", function(self)
    if self.owner ~= nil and self.owner.prefab == "yuna" then
        self:AddEquipSlot(BELL_SLOT, "images/yuna_bell_slot.xml", "yuna_bell_slot.tex")
    end
end)

AddClassPostConstruct("widgets/equipslot", function(self)
    if self.equipslot == BELL_SLOT then
        self:SetTooltip(STRINGS.NAMES.YUNA_SPIRIT_BELL)
    end
end)

AddClassPostConstruct("widgets/statusdisplays", function(self)
    if self.owner ~= nil and self.owner:HasTag("yuna") then
        local HudDrag = require("widgets/yuna_hud_drag")
        if self.owner._yuna_vessel then
            local CatcoonOrders = require("widgets/yuna_catcoon_orders")
            self.yuna_catcoon_orders = self:AddChild(CatcoonOrders(self.owner))
            HudDrag.ApplyDefault(self.yuna_catcoon_orders, -116, -140)
            HudDrag.Attach(self.yuna_catcoon_orders, "orders", self.yuna_catcoon_orders._buttons)
        end
        local YunaManaBadge = require("widgets/yuna_mana_badge")
        local YunaStaminaBadge = require("widgets/yuna_stamina_badge")
        local YunaAnimalHealthBadge = require("widgets/yuna_animal_health_badge")
        self.yuna_mana = self:AddChild(YunaManaBadge(self.owner))
        if self.heart ~= nil and self.stomach ~= nil and self.brain ~= nil then
            self.yuna_mana:AttachFrozenMeters(self.heart, self.stomach, self.brain)
        end
        HudDrag.ApplyDefault(self.yuna_mana, self.column1 or -120, 20)
        HudDrag.Attach(self.yuna_mana, "mana")

        self.yuna_stamina = self:AddChild(YunaStaminaBadge(self.owner))
        HudDrag.ApplyDefault(self.yuna_stamina, self.column1 or -120, -76)
        HudDrag.Attach(self.yuna_stamina, "stamina")

        if self.owner._yuna_catcoon_hp ~= nil then
            local YunaCatcoonHealthBadge = require("widgets/yuna_catcoon_health_badge")
            self.yuna_catcoon_health = self:AddChild(YunaCatcoonHealthBadge(self.owner))
            HudDrag.ApplyDefault(self.yuna_catcoon_health, self.column1 or -120, -150)
            HudDrag.Attach(self.yuna_catcoon_health, "catcoon_health")
        end

        self.yuna_animal_health = self:AddChild(YunaAnimalHealthBadge(self.owner))
        HudDrag.Attach(self.yuna_animal_health, "animal_health")
        self.yuna_animal_health:Hide()

        local function UpdatePossessionHUD(displays)
            if displays.owner == nil or displays.yuna_animal_health == nil then
                return
            end
            local vessel = displays.owner._yuna_vessel ~= nil and displays.owner._yuna_vessel:value() or nil
            local possessing = vessel ~= nil and vessel:IsValid() and vessel.prefab ~= "yuna_spirit"
            if possessing then
                if displays.heart ~= nil then
                    local hx, hy = displays.heart:GetPosition():Get()
                    HudDrag.ApplyDefault(displays.yuna_animal_health, hx, hy)
                    displays.heart:Hide()
                    if displays.heart.StopWarning ~= nil then displays.heart:StopWarning() end
                end
                if displays.stomach ~= nil then
                    displays.stomach:Hide()
                    if displays.stomach.StopWarning ~= nil then displays.stomach:StopWarning() end
                end
                if displays.brain ~= nil then
                    displays.brain:Hide()
                    if displays.brain.StopWarning ~= nil then displays.brain:StopWarning() end
                end
                if displays.moisturemeter ~= nil then displays.moisturemeter:Hide() end
                if displays.boatmeter ~= nil then displays.boatmeter:Hide() end
                if displays.yuna_stamina ~= nil then
                    displays.yuna_stamina:Hide()
                    if displays.yuna_stamina.StopWarning ~= nil then displays.yuna_stamina:StopWarning() end
                end
                displays.yuna_animal_health:Show()
                displays.yuna_animal_health:RefreshAnimalHealth()
            else
                displays.yuna_animal_health:Hide()
                if displays.yuna_animal_health.StopWarning ~= nil then
                    displays.yuna_animal_health:StopWarning()
                end
                if not displays.isghostmode then
                    if displays.heart ~= nil then displays.heart:Show() end
                    if displays.stomach ~= nil then displays.stomach:Show() end
                    if displays.brain ~= nil then displays.brain:Show() end
                    if displays.moisturemeter ~= nil then displays.moisturemeter:Show() end
                    if displays.boatmeter ~= nil then displays.boatmeter:Show() end
                    if displays.yuna_stamina ~= nil then displays.yuna_stamina:Show() end
                elseif displays.yuna_stamina ~= nil then
                    displays.yuna_stamina:Hide()
                    if displays.yuna_stamina.StopWarning ~= nil then displays.yuna_stamina:StopWarning() end
                end
            end
            if displays.yuna_mana ~= nil then
                displays.yuna_mana:Show()
            end
            if displays.yuna_catcoon_health ~= nil then
                displays.yuna_catcoon_health:SetHUDHidden(possessing or displays.isghostmode == true)
            end
        end

        local function LayoutMeters(on_boat)
            if not self.inst:IsValid() or not (self.yuna_mana and self.yuna_stamina
                and self.stomach and self.brain and self.heart) then return end
            local x1, y1 = self.stomach:GetPosition():Get()
            local x2, y2 = self.brain:GetPosition():Get()
            local x3, y3 = self.heart:GetPosition():Get()
            local dx = x1 - ((y2 == y1 or y2 == y3) and x2 or x3)
            local x = x1 + dx
            HudDrag.ApplyDefault(self.yuna_mana, x, y1)

            -- Read the final badge geometry. DST centres the number at 0,
            -- Combined Status puts it at -40.5 when its number plates are on.
            local num = self.yuna_mana.num
            local num_y = num and num:GetPosition().y or 0
            local spacing = num_y < -20 and 96 or 74
            local step = math.max(spacing, math.abs(y1 - y2), math.abs(y1 - y3))
            local y = y1 - step
            local stamina_x = x
            if on_boat and self.boatmeter then
                local bx, by = self.boatmeter:GetPosition():Get()
                if math.abs(stamina_x - bx) < 74 and math.abs(y - by) < 74 then
                    stamina_x = bx + (dx < 0 and -74 or 74)
                end
            end
            HudDrag.ApplyDefault(self.yuna_stamina, stamina_x, y)
            if self.yuna_catcoon_health ~= nil then
                local cat_x, cat_y = x, y - step
                if on_boat and self.boatmeter then
                    local bx, by = self.boatmeter:GetPosition():Get()
                    if math.abs(cat_x - bx) < 74 and math.abs(cat_y - by) < 74 then
                        cat_x = bx + (dx < 0 and -74 or 74)
                    end
                end
                HudDrag.ApplyDefault(self.yuna_catcoon_health, cat_x, cat_y)
                if self.yuna_catcoon_orders ~= nil then
                    local orders_offset = num_y < -20 and 74 or 58
                    HudDrag.ApplyDefault(self.yuna_catcoon_orders, cat_x + 26, cat_y - orders_offset)
                end
            end
        end

        self.inst:ListenForEvent("got_on_platform", function(_, platform)
            LayoutMeters(platform and platform.components.healthsyncer ~= nil)
        end, self.owner)
        self.inst:ListenForEvent("got_off_platform", function() LayoutMeters(false) end, self.owner)
        self.owner:DoTaskInTime(0, function()
            if self.inst:IsValid() and self.MoveToFront ~= nil then
                self:MoveToFront()
            end
        end)
        self.owner:DoTaskInTime(0.5, function()
            LayoutMeters(self.boatmeter and self.boatmeter.boat ~= nil)
            if self.inst:IsValid() then
                if self.MoveToFront ~= nil then
                    self:MoveToFront()
                end
                UpdatePossessionHUD(self)
            end
        end)

        self.inst:ListenForEvent("yuna_vesseldirty", function() UpdatePossessionHUD(self) end, self.owner)
        self.inst:ListenForEvent("yuna_vessel_seqdirty", function() UpdatePossessionHUD(self) end, self.owner)
        self.inst:ListenForEvent("yuna_animal_hpdirty", function() UpdatePossessionHUD(self) end, self.owner)

        local old_SetGhostMode = self.SetGhostMode
        self.SetGhostMode = function(displays, ghostmode, ...)
            old_SetGhostMode(displays, ghostmode, ...)
            UpdatePossessionHUD(displays)
        end

        UpdatePossessionHUD(self)
    end
end)

-- ============================================================================
-- MOD RPCs & KEYBIND HANDLERS (Toggle 4-Paw Quadruped Mode & Cat-Ear Hood)
-- ============================================================================

AddModRPCHandler("yuna", "toggle_quadruped", function(player)
    if player ~= nil and player.prefab == "yuna" and player.SetYunaQuadruped ~= nil
        and not player:HasTag("playerghost")
        and not player._yuna_meditating
        and player._yuna_ritual == nil
        and not (player.sg ~= nil and (player.sg:HasStateTag("busy") or player.sg:HasStateTag("attack") or player.sg:HasStateTag("yuna_meditating"))) then
        local current = player:HasTag("yuna_quadruped")
        player:SetYunaQuadruped(not current, true)
    end
end)

AddModRPCHandler("yuna", "toggle_hood", Skills.ToggleHood)

local function CanPlayerUseHotkey(allow_ghost)
    local player = GLOBAL.ThePlayer
    if player == nil or player.prefab ~= "yuna" or (not allow_ghost and player:HasTag("playerghost")) then
        return false
    end
    if GLOBAL.TheFrontEnd ~= nil then
        local active_screen = GLOBAL.TheFrontEnd:GetActiveScreen()
        if active_screen == nil or active_screen.name ~= "HUD" then
            return false
        end
    end
    if player.HUD ~= nil and player.HUD:HasInputFocus() then
        return false
    end
    return true
end

local function ResetHudLayout()
    require("widgets/yuna_hud_drag").ResetAll(function()
        if GLOBAL.ChatHistory ~= nil then
            GLOBAL.ChatHistory:SendCommandResponse(L.hud_reset_done)
        end
    end)
end

AddSimPostInit(function()
    if GLOBAL.TheInput == nil then
        return
    end

    local key = GLOBAL[TUNING.YUNA_SPIRIT_KEY]
    if key ~= nil then
        GLOBAL.TheInput:AddKeyDownHandler(key, function()
            if CanPlayerUseHotkey(true) then
                SendModRPCToServer(MOD_RPC["yuna"]["project"])
            end
        end)
    end
    GLOBAL.TheInput:AddMouseButtonHandler(Controls.OnMouse)
    GLOBAL.TheInput:AddControlHandler(GLOBAL.CONTROL_ACTION, function(down)
        if down then
            Controls.OnSpecial()
        end
    end)
    GLOBAL.TheInput:AddControlHandler(GLOBAL.CONTROL_ATTACK, function(down)
        if down then
            Controls.OnNonCombatAttackKey()
        end
    end)

    local quad_key = GLOBAL[KEY_QUADRUPED_NAME]
    if quad_key ~= nil then
        GLOBAL.TheInput:AddKeyDownHandler(quad_key, function()
            if CanPlayerUseHotkey() then
                SendModRPCToServer(MOD_RPC["yuna"]["toggle_quadruped"])
            end
        end)
    end

    if KEY_HOOD_NAME ~= nil and KEY_HOOD_NAME ~= "NONE" then
        local hood_key = GLOBAL[KEY_HOOD_NAME]
        if hood_key ~= nil then
            GLOBAL.TheInput:AddKeyDownHandler(hood_key, function()
                if CanPlayerUseHotkey() then
                    SendModRPCToServer(MOD_RPC["yuna"]["toggle_hood"])
                end
            end)
        end
    end

    local last_dodge_at
    local function TriggerDodge()
        local player = GLOBAL.ThePlayer
        local allow_ghost = player ~= nil and player._projectionview ~= nil and player._projectionview.animal == true
        if CanPlayerUseHotkey(allow_ghost) then
            local now = GLOBAL.GetTime()
            if last_dodge_at ~= nil and now - last_dodge_at < 0.3 then return end
            last_dodge_at = now
            local dir = Controls.GetDirection()
            local angle = (dir ~= nil and dir >= 0) and dir or nil
            SendModRPCToServer(MOD_RPC["yuna"]["dodge"], angle)
        end
    end

    if TUNING.YUNA_DODGE_KEY == "MOUSEBUTTON_MIDDLE" then
        GLOBAL.TheInput:AddMouseButtonHandler(function(button, down)
            if down and button == GLOBAL.MOUSEBUTTON_MIDDLE and GLOBAL.TheInput:GetHUDEntityUnderMouse() == nil then
                TriggerDodge()
            end
        end)
    else
        local dodge_keycode = GLOBAL[TUNING.YUNA_DODGE_KEY]
        if dodge_keycode ~= nil then
            GLOBAL.TheInput:AddKeyDownHandler(dodge_keycode, TriggerDodge)
        end
    end

    local last_meditate_at
    local meditate_keycode = GLOBAL[TUNING.YUNA_MEDITATE_KEY]
    if meditate_keycode ~= nil then
        GLOBAL.TheInput:AddKeyDownHandler(meditate_keycode, function()
            if CanPlayerUseHotkey(false) then
                local now = GLOBAL.GetTime()
                if last_meditate_at ~= nil and now - last_meditate_at < 0.25 then return end
                last_meditate_at = now
                if GLOBAL.TheInput:IsKeyDown(GLOBAL.KEY_SHIFT) then
                    SendModRPCToServer(MOD_RPC["yuna"]["meditate"], true)
                else
                    SendModRPCToServer(MOD_RPC["yuna"]["meditate"])
                end
            end
        end)
    end

    if TUNING.YUNA_HUD_RESET_KEY ~= nil and TUNING.YUNA_HUD_RESET_KEY ~= "NONE" then
        local reset_keycode = GLOBAL[TUNING.YUNA_HUD_RESET_KEY]
        if reset_keycode ~= nil then
            GLOBAL.TheInput:AddKeyDownHandler(reset_keycode, function()
                if CanPlayerUseHotkey(true) then
                    ResetHudLayout()
                end
            end)
        end
    end
end)
