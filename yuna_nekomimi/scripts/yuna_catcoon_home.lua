local UI = require("yuna_strings")
local L = UI.speech
local Bond = require("yuna_catcoon_bond")
local Progress = require("yuna_catcoon_progress")
local Fragment = require("yuna_catcoon_fragment")
local Layout = require("yuna_burrow_layout")
local Home = {}

local KIT = "yuna_catcoon_kit"
local RANGE = 10
local DAY = TUNING.TOTAL_DAY_TIME
local SPIRIT_FADE_TIME, REHOUSE_DELAY = 1.6, 30
local RITE_MANA, RITE_FUEL, RITE_LIVES = 40, 2, 9
local Suspend, RestoreAtKit, Source

local function BondName(inst)
    return inst and inst._yuna_bond and inst._yuna_bond.collar and inst._yuna_bond.collar.name or nil
end

local function CopyBondName(state, inst)
    local profile = inst and inst._yuna_bond and inst._yuna_bond.collar
    state.name = profile and profile.name or nil
    state.name_author_netid = state.name and profile.name_author_netid or nil
end

local function FormatHomeLabel(name, author)
    if name ~= nil and name ~= "" then
        if ApplyLocalWordFilter ~= nil and TEXT_FILTER_CTX_CHAT ~= nil and author ~= nil and author ~= "" then
            name = ApplyLocalWordFilter(name, TEXT_FILTER_CTX_CHAT, author)
        end
        if name ~= nil and name ~= "" then
            return UI.home_label_named:format(name)
        end
    end
    return UI.home_label
end

local function UpdateHomeLabel(den)
    local label = den._yuna_home_label
    local show = den._yuna_home_show ~= nil and den._yuna_home_show:value() == true
    if not show then
        if label then label.Label:Enable(false) end
        return
    end
    if not label then
        label = CreateEntity()
        label.entity:AddTransform()
        label.entity:AddLabel()
        label:AddTag("CLASSIFIED")
        label:AddTag("NOCLICK")
        label.persists = false
        label.entity:SetParent(den.entity)
        label.Label:SetFont(DEFAULTFONT)
        label.Label:SetFontSize(22)
        label.Label:SetColour(1, .91, .72)
        label.Label:SetWorldOffset(0, 2.6, 0)
        label.Label:SetUIOffset(0, 8, 0)
        den._yuna_home_label = label
    end
    local name = den._yuna_home_name and den._yuna_home_name:value() or ""
    local author = den._yuna_home_author and den._yuna_home_author:value() or ""
    label.Label:SetText(FormatHomeLabel(name, author))
    label.Label:Enable(true)
end

local function QueueHomeLabel(den)
    den:DoTaskInTime(0, UpdateHomeLabel)
end

function Home.InitLabel(den)
    den._yuna_home_show = net_bool(den.GUID, "yuna_catcoonden.show", "yuna_denlabel_dirty")
    den._yuna_home_name = net_string(den.GUID, "yuna_catcoonden.name", "yuna_denlabel_dirty")
    den._yuna_home_author = net_string(den.GUID, "yuna_catcoonden.author", "yuna_denlabel_dirty")
    if not TheWorld.ismastersim then
        den:ListenForEvent("yuna_denlabel_dirty", QueueHomeLabel)
        QueueHomeLabel(den)
    end
end

function Home.SyncLabel(den)
    if not den or not den:IsValid() or not den._yuna_home_show then return end
    local state = den._yuna_house
    local visible = state ~= nil and not state.lost and not den:HasTag("burnt")
        and (not state.empty or state.spirit == true)
    local name = visible and (state.name or BondName(den) or "") or ""
    local author = ""
    if name ~= "" then
        author = state.name_author_netid or (state.owner and TheNet:GetNetIdForUser(state.owner)) or ""
    end
    den._yuna_home_name:set(name)
    den._yuna_home_author:set(author)
    den._yuna_home_show:set(visible)
    if not TheNet:IsDedicated() then UpdateHomeLabel(den) end
end

function Home.SyncName(cat)
    local den = cat and Source(cat) or nil
    local bond = cat and cat._yuna_bond or nil
    if den and den:IsValid() and den._yuna_house and bond and bond.owner
        and den._yuna_house.owner == bond.owner then
        CopyBondName(den._yuna_house, cat)
        Home.SyncLabel(den)
    end
end

function Home.CanPlace(point)
    return not TheWorld:HasTag("cave") and TUNING.CATCOONDEN_ENABLED
        and TheWorld.Map:GetPlatformAtPoint(point.x, 0, point.z, .5) == nil
        and TheWorld.Map:IsPassableAtPoint(point.x, 0, point.z)
        and not TheWorld.Map:IsOceanAtPoint(point.x, 0, point.z)
end

local function OwnerCanMove(player, kit)
    return player and player:IsValid() and player.prefab == "yuna"
        and not player:HasAnyTag("playerghost", "dead", "riding", "INLIMBO")
        and not player._projection and not player._yuna_burrow
        and kit and kit:IsValid() and kit.prefab == KIT
end

function Home.Collect(kit, player, actions, right)
    if right and kit.prefab == KIT and OwnerCanMove(player, kit) then
        table.insert(actions, ACTIONS.YUNA_MOVE_HOME)
    end
end

-- Only the native spawner can release the saved resident. A missing resident
-- is not a vacant slot for regeneration, even after a world reload.
local function Reserve(den, state)
    if den._yuna_house then return end
    den._yuna_house = state
    RemoveFromRegrowthManager(den)
    local spawner = den.components.childspawner
    spawner:StopRegen()
    spawner.StartRegen = function() end
    spawner.DoRegen = function() end
    -- A normal hammer strike may have to release the resident in the rain.
    local release = spawner.ReleaseAllChildren
    function spawner:ReleaseAllChildren(...)
        local test = self.canspawnfn
        self.canspawnfn = nil
        local ok, result = pcall(release, self, ...)
        self.canspawnfn = test
        if not ok then error(result, 0) end
        return result
    end
    local can_spawn = spawner.CanSpawn
    function spawner:CanSpawn()
        local bond = den._yuna_bond
        return bond ~= nil and bond.owner == state.owner and not state.empty
            and self.childreninside == 1 and next(self.childrenoutside) == nil
            and can_spawn(self)
    end
    local spawned = spawner.onspawned
    spawner:SetSpawnedFn(function(inst, child)
        local had_stored = inst._yuna_bond ~= nil and inst._yuna_bond.stored_hp ~= nil
        if spawned then spawned(inst, child) end
        if state.health then
            if not had_stored and child.components.health and not child.components.health:IsDead() then
                child.components.health:SetCurrentHealth(math.min(state.health, child.components.health.maxhealth))
            end
            state.health = nil
        end
    end)
    -- The vanilla wake callback refills an exhausted stump after a season.
    den.OnEntityWake = nil
    den.OnEntitySleep = nil
    local function Retire()
        state.empty = true
        spawner:StopSpawning()
        spawner:SetMaxChildren(0)
        den.AnimState:PlayAnimation("dead", true)
        Home.SyncLabel(den)
    end
    spawner.onchildkilledfn = function(inst, child)
        -- Either death listener may run first, especially while possessed.
        if state.spirit or (child and child._yuna_companion_death) then return end
        local bond = child and child._yuna_bond
        if bond and bond.owner == state.owner then
            Home.CatDied(child, inst)
            return
        end
        den.lives_left = math.max(0, den.lives_left - 1)
        Retire()
    end
    if state.empty then Retire() end
    Home.SyncLabel(den)
end

Source = function(cat)
    return cat.components.homeseeker and cat.components.homeseeker.home or nil
end

local function PreserveWildBond(cat, former_den)
    local bond = cat and cat._yuna_bond
    if not bond or bond.owner or cat._yuna_wild_bond_saved then return end
    cat._yuna_wild_bond_saved = true
    local den = former_den or Source(cat)
    local spawner = den and den:IsValid() and den.prefab == "catcoonden" and den.components.childspawner or nil
    if not spawner or den:HasTag("burnt") or den._yuna_house or den._yuna_bond then return end
    if former_den ~= den and not spawner.childrenoutside[cat] then return end
    local kept, has_trust = {}, false
    for id, record in pairs(bond.players or {}) do
        local trust = math.max(0, (record.trust or 0) - 10)
        if trust > 0 then
            record.trust = trust
            kept[id] = record
            has_trust = true
        end
    end
    if not has_trust then return end
    bond.players = kept
    den._yuna_fetch_trust = cat._yuna_fetch_trust
    cat._yuna_fetch_trust = nil
    Bond.Move(cat, den)
end

function Home.CallResident(den)
    local house, spawner = den._yuna_house, den.components.childspawner
    if not spawner or spawner.childreninside ~= 1 or next(spawner.childrenoutside)
        or den.lives_left <= 0 or den:HasAnyTag("burnt", "fire")
        or (house and (house.empty or house.spirit)) then return end
    -- The explicit order may wake the resident even when the stump is out
    -- of sight or its normal schedule would keep it inside.
    local gate, offscreen = spawner.canspawnfn, spawner.spawnoffscreen
    spawner.canspawnfn, spawner.spawnoffscreen = nil, true
    local ok, child = pcall(spawner.SpawnChild, spawner, nil, "catcoon")
    spawner.canspawnfn, spawner.spawnoffscreen = gate, offscreen
    if not ok then error(child, 0) end
    return child
end

function Home.AttachStump(den)
    if not TheWorld.ismastersim then return end
    den:ListenForEvent("onburnt", Home.StumpLost)
    local spawner = den.components.childspawner
    local onkilled = spawner.onchildkilledfn
    spawner.onchildkilledfn = function(inst, child)
        if child and child._yuna_companion_death then return end
        if child and child._yuna_bond and child._yuna_bond.owner then
            Home.CatDied(child, inst)
        else
            if child and child._yuna_bond and not child._yuna_bond.owner then
                PreserveWildBond(child, inst)
            end
            if onkilled then
                local lives_before = inst.lives_left
                onkilled(inst, child)
                Fragment.AfterWildDeath(inst, child, lives_before)
            end
        end
    end
    local inspect = den.components.inspectable
    if inspect then
        local describe = inspect.getspecialdescription
        inspect.getspecialdescription = function(inst, viewer)
            local state = inst._yuna_house
            if state and viewer and viewer.userid == state.owner then
                local text = L.spirit_lives:format(inst.lives_left)
                if state.rehouse_at then return text .. " " .. L.spirit_on_its_way end
                if state.spirit then
                    return text .. " " .. (state.return_at and L.spirit_resting or L.spirit_exhausted)
                end
                return text
            end
            if describe then return describe(inst, viewer) end
        end
    end
    local save, load, load_post = den.OnSave, den.OnLoad, den.OnLoadPostPass
    den.OnSave = function(inst, data)
        data.yuna_house = inst._yuna_house
        return save(inst, data)
    end
    den.OnLoad = function(inst, data, ...)
        load(inst, data, ...)
        if data and data.yuna_house then
            Reserve(inst, data.yuna_house)
            if data.yuna_house.spirit then Suspend(inst) end
        end
    end
    den.OnLoadPostPass = function(inst, ...)
        if load_post then load_post(inst, ...) end
        local state = inst._yuna_house
        if state then
            if not state.name or not state.name_author_netid then
                if BondName(inst) then
                    CopyBondName(state, inst)
                elseif inst.components.childspawner then
                    for child in pairs(inst.components.childspawner.childrenoutside or {}) do
                        if child._yuna_bond and child._yuna_bond.owner == state.owner and BondName(child) then
                            CopyBondName(state, child)
                            break
                        end
                    end
                end
            end
            Home.SyncLabel(inst)
        end
    end
end

local function Check(move)
    local kit, player, cat, den = move.kit, move.player, move.cat, move.den
    if not OwnerCanMove(player, kit) or not player.userid or kit._builderid ~= player.userid
        or not player:IsNear(kit, RANGE) or not Home.CanPlace(kit:GetPosition()) then
        return L.move_invalid
    end
    if not cat or not cat:IsValid() or cat.prefab ~= "catcoon" or not cat._yuna_bond
        or cat._yuna_bond.owner ~= player.userid or cat.components.health:IsDead()
        or cat:IsInLimbo() or cat._yuna_den_home or cat._yuna_pilot
        or not cat:IsNear(kit, RANGE) or Source(cat) ~= den then
        return L.move_near
    end
    if not Bond.CanDistract(cat) or cat:HasAnyTag("fire", "frozen", "sleeping")
        or cat.sg:HasAnyStateTag("panic", "attack", "frozen", "sleeping")
        or (cat._yuna_fetch_ball and cat._yuna_fetch_ball._yuna_fetch
            and cat._yuna_fetch_ball._yuna_fetch.phase ~= "show") then
        return L.move_wait
    end
    if den then
        if not den:IsValid() or den.prefab ~= "catcoonden" or den.lives_left <= 0
            or den:HasAnyTag("fire", "burnt") or den._yuna_bond then return L.move_invalid end
        if den._yuna_exit or den:HasTag("yuna_den_guest_open") then return L.move_occupied end
        local spawner = den.components.childspawner
        if not spawner or not spawner.childrenoutside[cat] or spawner.childreninside ~= 0
            or spawner:CountChildrenOutside() ~= 1
            or (spawner.gohomevalidatefn and not spawner.gohomevalidatefn(den)) then
            return L.move_invalid
        end
        local stock = den.components.inventory
        if stock:NumItems() + cat.components.inventory:NumItems() > stock.maxslots then
            return L.move_full
        end
    end
end

local function Tell(player, text)
    if player and player:IsValid() and player.components.talker then
        player.components.talker:Say(text)
    end
end

local function Clear(move)
    if move.timeout then move.timeout:Cancel() end
    if move.cat._yuna_move == move then move.cat._yuna_move = nil end
    if move.kit._yuna_move == move then move.kit._yuna_move = nil end
end

function Home.Cancel(inst)
    local move = inst._yuna_move
    if move then Clear(move) end
end

function Home.Start(act)
    local player, kit = act.doer, act.target
    if not OwnerCanMove(player, kit) or not player:IsNear(kit, 3) then return false end
    local cat = TheWorld._yuna_companions and TheWorld._yuna_companions[player.userid]
    if cat and cat:IsValid() then
        if cat.prefab == "yuna_catcoon_lost_soul" then
            if kit._builderid ~= player.userid then
                Tell(player, L.move_invalid)
                return true
            end
            return RestoreAtKit(player, kit, cat)
        end
        local state = cat.prefab == "catcoonden" and cat._yuna_house or nil
        if state and state.owner == player.userid and state.spirit then
            Tell(player, L.move_spirit_housed)
            return true
        end
    end
    if not cat or cat.prefab ~= "catcoon" then
        Tell(player, L.move_near)
        return true
    end
    local move = { player = player, cat = cat, kit = kit, den = Source(cat) }
    local reason = Check(move)
    if reason or kit._yuna_move or cat._yuna_move then
        Tell(player, reason or L.move_wait)
        return true
    end
    if cat.components.combat.target then
        cat.components.combat:DropTarget()
        cat.components.locomotor:Clear()
    end
    cat._yuna_move, kit._yuna_move = move, move
    move.timeout = kit:DoTaskInTime(15, function()
        Clear(move)
        Tell(player, L.move_wait)
    end)
    return true
end

function Home.ConfigureBrain(brain)
    local root = brain.bt.root
    local settle = DoAction(brain.inst, function(cat)
        local move = cat._yuna_move
        if not move or cat.sg:HasStateTag("busy") then return end
        local reason = Check(move)
        if reason then
            Clear(move)
            Tell(move.player, reason)
            return
        end
        local action = BufferedAction(cat, move.kit, ACTIONS.YUNA_SETTLE_HOME)
        move.action = action
        return action
    end, "Move into new stump", true, 15)
    settle.parent = root
    table.insert(root.children, math.min(4, #root.children + 1), settle)
end

-- Commit only at the end of the Catcoon's own walk and entry animation.
-- Moving the original entity retains inventory slots, timers and remaining lives.
function Home.Settle(act)
    local cat, kit = act.doer, act.target
    local move = cat._yuna_move
    if not move or move.action ~= act or move.kit ~= kit or kit._yuna_move ~= move then
        return false
    end
    local reason = Check(move)
    Clear(move)
    if reason or not cat:IsNear(kit, 3) then
        Tell(move.player, reason or L.move_wait)
        return false
    end
    local den = move.den
    local x, _, z = kit.Transform:GetWorldPosition()
    if den then
        local old = SpawnPrefab("yuna_abandoned_stump")
        if not old then return false end
        local sx, _, sz = den.Transform:GetWorldPosition()
        old.Transform:SetPosition(sx, 0, sz)
        local bond = cat._yuna_bond
        if not bond.origin_stump then
            bond.origin_stump = { x = sx, z = sz }
            old._yuna_origin_owner = bond.owner
        end
        Reserve(den, { owner = move.player.userid, seed = Layout.Seed(sx, sz), name = BondName(cat) })
    else
        -- A companion whose stump was destroyed has no spawner to move.
        den = SpawnPrefab("catcoonden")
        if not den then return false end
        local spawner = den.components.childspawner
        spawner.childreninside = 0
        spawner:TakeOwnership(cat)
        den.lives_left = 1
        Reserve(den, { owner = move.player.userid, seed = Layout.Seed(x, z), name = BondName(cat) })
    end
    if den._yuna_house then
        CopyBondName(den._yuna_house, cat)
        Home.SyncLabel(den)
    end
    den.Physics:Teleport(x, 0, z)
    den:CacheItemsAtHome(cat)
    local spawner = den.components.childspawner
    cat._yuna_settling_home = true
    spawner:TakeInChild(cat, false)
    -- A freshly spawned native stump starts with an immediate release.
    -- Give the resident a normal stay before it can emerge at the new site.
    if spawner.useexternaltimer then
        spawner.spawntimerset(den, spawner:GetTimeToNextSpawn())
    else
        spawner.timetonextspawn = spawner:GetTimeToNextSpawn()
    end
    kit:Remove()
    Tell(move.player, L.move_done)
    return true
end

local function WorldTime()
    return (TheWorld.state.cycles + TheWorld.state.time) * DAY
end

local function LivesLeft(cat)
    local den = Source(cat)
    return den and den:IsValid() and not den:HasAnyTag("burnt", "fire") and den.lives_left or 1
end
Home.LivesLeft = LivesLeft

local function PlaySpirit(cat)
    local x, y, z = cat.Transform:GetWorldPosition()
    local fx = SpawnPrefab("yuna_catcoon_spirit_fx")
    if fx then
        fx.Transform:SetPosition(x, y + .65, z)
        fx:FadeOut(SPIRIT_FADE_TIME)
    end
end

local function MoveToLostSoul(from, spirit)
    local soul = SpawnPrefab("yuna_catcoon_lost_soul")
    if not soul then return end
    soul.Transform:SetPosition(from.Transform:GetWorldPosition())
    soul._yuna_house = spirit
    Bond.Move(from, soul)
    return soul
end

local function ReopenOrigin(bond)
    local origin = bond.origin_stump
    if not origin then return end
    for _, shell in ipairs(TheSim:FindEntities(origin.x, 0, origin.z, .2, { "structure" })) do
        if shell.prefab == "yuna_abandoned_stump" and shell:IsValid()
            and shell._yuna_origin_owner == bond.owner then
            local den = SpawnPrefab("catcoonden")
            if not den then return end
            den.Physics:Teleport(origin.x, 0, origin.z)
            local state = { owner = bond.owner, seed = Layout.Seed(origin.x, origin.z) }
            state.name = bond.collar and bond.collar.name or nil
            state.name_author_netid = state.name and bond.collar.name_author_netid or nil
            Reserve(den, state)
            bond.origin_stump = nil -- The original is now the current home again.
            shell:Remove()
            return den
        end
    end
end

local function HouseSpirit(from, den, lives, return_at, released, delay)
    local state = den._yuna_house
    if not state then
        local x, _, z = den.Transform:GetWorldPosition()
        Reserve(den, { owner = from._yuna_bond.owner, seed = Layout.Seed(x, z), name = BondName(from) })
        state = den._yuna_house
    end
    CopyBondName(state, from)
    den.lives_left = lives
    state.spirit, state.return_at, state.spirit_released = true, return_at, released
    den._yuna_spirit_arrives_at = delay
    Bond.Move(from, den)
    Suspend(den)
end

local function StopSoulTimer(den)
    if den._yuna_soul_task then
        den._yuna_soul_task:Cancel()
        den._yuna_soul_task = nil
    end
end

local function RefreshSpirit(den)
    local state = den._yuna_house
    if state.spirit and not state.rehouse_at and not state.return_at and den.lives_left == 0 then
        den:AddTag("yuna_catcoon_needs_rite")
    else
        den:RemoveTag("yuna_catcoon_needs_rite")
    end
    den:PushEvent("yuna_catcoon_spirit_changed")
    Home.SyncLabel(den)
end

local function UpdateReturn(den)
    local state, spawner, bond = den._yuna_house, den.components.childspawner, den._yuna_bond
    if not state.spirit then return end
    local now = WorldTime()
    if state.rehouse_at then
        if state.rehouse_at > now then return end
        state.rehouse_at = nil
        if not state.return_at then StopSoulTimer(den) end
        RefreshSpirit(den)
    end
    if not state.return_at or state.return_at > now
        or not bond or not spawner or next(spawner.childrenoutside)
        or den:HasAnyTag("burnt", "fire") then return end
    -- Use the resident's maximum after the death penalty when its prefab spawns.
    bond.stored_hp = Progress.MaxHealth(bond)
    bond.stored_at = nil
    state.return_at, state.spirit, state.empty, state.spirit_released = nil, nil, nil, nil
    RefreshSpirit(den)
    den.playing_dead_anim = nil
    den.AnimState:PlayAnimation("idle", true)
    den.components.activatable.inactive = true
    StopSoulTimer(den)
    spawner:SetMaxChildren(1)
    spawner:StartSpawning()
    -- If someone is visiting the room, give that room first use of the slot.
    if spawner.onoccupied then spawner.onoccupied(den) end
end

Suspend = function(den)
    local state = den._yuna_house
    local spawner = den.components.childspawner
    state.empty, state.health = true, nil
    den.playing_dead_anim = true
    den.AnimState:PlayAnimation("dead", true)
    if spawner then
        spawner.queued_spawn = false
        spawner:StopSpawning()
        spawner:SetMaxChildren(0)
    end
    if den.components.activatable then den.components.activatable.inactive = false end
    if (state.rehouse_at or state.return_at) and not den._yuna_soul_task then
        den._yuna_soul_task = den:DoPeriodicTask(1, UpdateReturn, 0)
    end
    RefreshSpirit(den)
end

function Home.CatDied(cat, former_den)
    local bond = cat._yuna_bond
    if not bond then return end
    if not bond.owner then
        PreserveWildBond(cat, former_den)
        return
    end
    if cat._yuna_companion_death then return end
    cat._yuna_companion_death = true
    Progress.OnDeath(bond)
    local den = former_den or Source(cat)
    local spawner = den and den:IsValid() and den.components.childspawner or nil
    local has_home = spawner and (former_den == den or spawner.childrenoutside[cat])
        and not den:HasTag("burnt")
        and (not den._yuna_house or den._yuna_house.owner == bond.owner)
    local lives = has_home and math.max(0, den.lives_left - 1) or 0
    local return_at = lives > 0 and WorldTime() + DAY or nil
    local record = bond.players[bond.owner]
    bond.rest_until, bond.trip_at, bond.retreating = nil, nil, nil
    if record.trust == 100 then
        for _, owner in ipairs(AllPlayers) do
            if owner.userid == bond.owner and owner.components.sanity and not owner:HasAnyTag("dead", "playerghost") then
                owner.components.sanity:DoDelta(-5)
                break
            end
        end
    end
    record.trust = math.max(0, record.trust - 10)
    bond.gift_due = math.max(bond.gift_due or 0, WorldTime() + DAY)
    if bond.collar then
        bond.collar.order = "follow"
        bond.collar.x, bond.collar.z = nil, nil
        bond.collar.shelter, bond.collar.called = nil, nil
    end
    PlaySpirit(cat)
    if not has_home then den = ReopenOrigin(bond) end
    if den then
        HouseSpirit(cat, den, lives, return_at, nil, GetTime() + SPIRIT_FADE_TIME)
    else
        MoveToLostSoul(cat, { lives = 0 })
    end
end

function Home.StumpLost(den)
    local state, bond = den._yuna_house, den._yuna_bond
    if state then
        state.lost = true
        Home.SyncLabel(den)
    end
    if not bond then return end
    if not bond.owner then
        Bond.Forget(den)
        return
    end
    if state and state.spirit then
        local origin = ReopenOrigin(bond)
        if origin then
            HouseSpirit(den, origin, den.lives_left, state.return_at, state.spirit_released,
                den._yuna_spirit_arrives_at)
        elseif not MoveToLostSoul(den, { lives = den.lives_left, return_at = state.return_at,
                spirit_released = state.spirit_released }) then
            return
        end
        state.spirit, state.return_at, state.rehouse_at = nil, nil, nil
        RefreshSpirit(den)
    else
        -- Emergency packing for a living resident the native spawner could not release.
        if not MoveToLostSoul(den, { lives = den.lives_left, return_at = WorldTime() }) then return end
    end

    local spawner = den.components.childspawner
    if spawner then
        spawner:StopSpawning()
        spawner:SetMaxChildren(0)
    end
    StopSoulTimer(den)
end

RestoreAtKit = function(player, kit, soul)
    if not soul:IsValid() or not soul._yuna_house or not soul._yuna_bond or
        soul._yuna_bond.owner ~= player.userid or not Home.CanPlace(kit:GetPosition()) then return false end
    local den = SpawnPrefab("catcoonden")
    if not den then return false end
    local x, _, z = kit.Transform:GetWorldPosition()
    den.Physics:Teleport(x, 0, z)
    local saved = soul._yuna_house
    local rehouse_at = WorldTime() + REHOUSE_DELAY
    den.lives_left = saved.lives
    local state = { owner = player.userid, seed = Layout.Seed(x, z), spirit = true,
        rehouse_at = rehouse_at,
        return_at = saved.return_at and math.max(rehouse_at, saved.return_at),
        spirit_released = saved.spirit_released }
    CopyBondName(state, soul)
    Reserve(den, state)
    Bond.Move(soul, den)
    Suspend(den)
    soul:Remove()
    kit:Remove()
    Tell(player, L.spirit_rehoused)
    return true
end

function Home.CollectRite(den, player, actions, right)
    if right and den.prefab == "catcoonden" and den:HasTag("yuna_catcoon_needs_rite")
        and player and player.prefab == "yuna" and not player:HasAnyTag("playerghost", "dead", "riding") then
        table.insert(actions, ACTIONS.YUNA_CATCOON_RITE)
    end
end

function Home.CollectFragment(item, player, den, actions, right)
    if right and item.prefab == Fragment.PREFAB and den and den.prefab == "catcoonden"
        and den:HasTag("yuna_catcoon_needs_rite") and Bond.IsYuna(player) and not player:HasTag("riding") then
        table.insert(actions, ACTIONS.YUNA_APPLY_CATCOON_FRAGMENT)
    end
end

local function ExhaustedSpirit(den, player)
    if not Bond.IsYuna(player) or player._yuna_burrow or player:HasTag("riding")
        or not den or not den:IsValid() or den.prefab ~= "catcoonden" or den:HasAnyTag("fire", "burnt")
        or not player:IsNear(den, 3) then return false end
    local state, bond = den._yuna_house, den._yuna_bond
    if not state or not state.spirit or state.rehouse_at or state.return_at or den.lives_left ~= 0
        or not bond or bond.owner ~= player.userid or state.owner ~= player.userid then return false end
    return state
end

local function StartReturn(den, state, lives)
    state.spirit_released = true
    state.return_at = WorldTime() + DAY
    den.lives_left = lives
    Suspend(den)
end

function Home.UseFragment(act)
    local den, player, item = act.target, act.doer, act.invobject
    local state = ExhaustedSpirit(den, player)
    if not state or not item or not item:IsValid() or item.prefab ~= Fragment.PREFAB
        or item.components.inventoryitem:GetGrandOwner() ~= player then return false end
    StartReturn(den, state, 1)
    item:Remove()
    Tell(player, L.fragment_return)
    return true
end

function Home.Rite(act)
    local den, player = act.target, act.doer
    local state = ExhaustedSpirit(den, player)
    if not state then return false end
    local inv = player.components.inventory
    if not player.GetYunaMana or player:GetYunaMana() < RITE_MANA
        or not inv:Has("nightmarefuel", RITE_FUEL) or not inv:Has("purplegem", 1) then
        Tell(player, L.spirit_need)
        return true
    end
    StartReturn(den, state, RITE_LIVES)
    inv:ConsumeByName("nightmarefuel", RITE_FUEL)
    inv:ConsumeByName("purplegem", 1)
    player:DoYunaManaDelta(-RITE_MANA)
    Tell(player, L.spirit_started)
    return true
end

return Home
