local L = require("yuna_strings").speech
local Bond = require("yuna_catcoon_bond")
local Routine = require("yuna_catcoon_routine")
local Fetch = {}

local BALL = "yuna_strawball"
Fetch.THROW_RANGE = 9
local INVITE_RANGE = 10
local KEEP_RANGE = 12
local FETCH_TIMEOUT = 24
local RETURNS_TO_BEFRIEND = 3
local FRIENDSHIP_TIME = 120

local function IsLand(pos)
    return TheWorld.Map:IsPassableAtPoint(pos.x, 0, pos.z)
        and not TheWorld.Map:IsOceanAtPoint(pos.x, 0, pos.z)
end

local function IsYuna(player)
    return player ~= nil and player:IsValid() and player.prefab == "yuna"
        and not player:HasAnyTag("playerghost", "dead", "INLIMBO")
end

local function IsHeldBy(ball, player)
    local inv = player.replica.inventory
    return inv ~= nil and inv:GetEquippedItem(EQUIPSLOTS.HANDS) == ball
end

local function IsAvailableTo(cat, player)
    if Bond.IsOtherOwner(cat, player) then return false end
    local follower = cat.components.follower
    local leader = follower:GetLeader()
    return leader == player or (leader == nil and (follower.cached_player_leader_userid == nil
        or follower.cached_player_leader_userid == player.userid))
end

local function CanPlay(cat, player)
    if (cat._yuna_bond and cat._yuna_bond.retreating) or cat._yuna_duel_target
        or (cat._yuna_evade_until and cat._yuna_evade_until > GetTime()) or not cat:IsValid() or cat:IsInLimbo() or cat._yuna_pilot ~= nil
        or cat._yuna_den_home ~= nil or cat.components.health:IsDead()
        or not cat:HasTag("catcoon") or not IsAvailableTo(cat, player)
        or cat:HasAnyTag("fire", "frozen", "sleeping")
        or cat.sg:HasAnyStateTag("panic", "sleeping", "frozen", "dead") then
        return false
    end
    return Bond.CanDistract(cat)
end

-- The only inventory item stays on safe ground. A non-persistent visual
-- follows the head while carrying, so losing the carrier cannot delete it.
local function SyncCarriedBall(ball, play)
    if play.cat:IsValid() and not play.cat:IsInLimbo() then
        local pos = play.cat:GetPosition()
        if IsLand(pos) then ball.Physics:Teleport(pos.x, 0, pos.z) end
    end
end

local function ReleaseBall(ball, play)
    if play.visual == nil then return end
    if play.visual:IsValid() then play.visual:Remove() end
    play.visual = nil
    if not ball:IsValid() then return end
    ball.AnimState:ShowSymbol("ball")
    ball:RemoveTag("NOCLICK")
    ball.components.inventoryitem.canbepickedup = true
end

local function CancelFlight(ball)
    if ball._yuna_land_task ~= nil then
        ball._yuna_land_task:Cancel()
        ball._yuna_land_task = nil
    end
    local had_flight = ball._yuna_landing ~= nil or ball._yuna_fetch_return ~= nil
    ball._yuna_landing = nil
    ball._yuna_fetch_return = nil
    if ball:IsValid() then
        local projectile = ball.components.complexprojectile
        if projectile ~= nil and ball:HasTag("activeprojectile") then
            projectile:Cancel()
        end
        if had_flight then
            ball:RemoveTag("NOCLICK")
            local item = ball.components.inventoryitem
            if item ~= nil then
                item.canbepickedup = true
            end
            if not ball:IsInLimbo() and (item == nil or not item:IsHeld()) then
                if ball.Physics ~= nil then
                    local x, y, z = ball.Transform:GetWorldPosition()
                    if y > 0 then ball.Physics:Teleport(x, 0, z) end
                end
                if ball.AnimState ~= nil then
                    ball.AnimState:PlayAnimation("idle")
                end
            end
        end
    end
end

function Fetch.Stop(ball)
    CancelFlight(ball)
    local play = ball._yuna_fetch
    if play == nil then return end
    ball._yuna_fetch = nil
    ReleaseBall(ball, play)
    if play.owner._yuna_fetch_ball == ball then play.owner._yuna_fetch_ball = nil end
    if play.cat ~= nil and play.cat._yuna_fetch_ball == ball then
        play.cat._yuna_fetch_ball = nil
        local loco = play.cat.components.locomotor
        if play.cat:IsValid() and loco ~= nil and ((loco.bufferedaction ~= nil and loco.bufferedaction.target == ball)
            or (play.following and loco.bufferedaction == nil)) then
            loco:Clear()
        end
    end
    play.task:Cancel()
end

local function UpdateInvitation(ball)
    local play = ball._yuna_fetch
    local owner = play.owner
    if not IsYuna(owner) or owner._projection ~= nil or owner._yuna_burrow ~= nil
        or (play.expires ~= nil and GetTime() >= play.expires) then
        Fetch.Stop(ball)
        return
    end
    if play.cat ~= nil then
        if not CanPlay(play.cat, owner) or not owner:IsNear(play.cat, KEEP_RANGE)
            or (play.phase == "fetch" and not ball:IsNear(play.cat, KEEP_RANGE + Fetch.THROW_RANGE)) then
            if play.phase == "show" then
                play.cat._yuna_fetch_ball = nil
                play.cat, play.ready, play.following = nil, nil, nil
            else
                Fetch.Stop(ball)
            end
        elseif play.phase == "carry" then
            SyncCarriedBall(ball, play)
        end
        return
    end
    local origin = play.phase == "fetch" and ball or owner
    local x, y, z = origin.Transform:GetWorldPosition()
    local cat
    for _, candidate in ipairs(TheSim:FindEntities(x, y, z, INVITE_RANGE, { "catcoon", "_combat" }, { "INLIMBO" })) do
        if candidate._yuna_fetch_ball == nil and candidate.entity:IsVisible()
            and owner:IsNear(candidate, KEEP_RANGE) and CanPlay(candidate, owner) then
            if candidate.components.follower:GetLeader() == owner then
                cat = candidate
                break
            end
            cat = cat or candidate
        end
    end
    if cat ~= nil then
        play.cat = cat
        cat._yuna_fetch_ball = ball
    end
end

local function Invite(ball, owner)
    if owner._yuna_burrow ~= nil then return end
    local previous = owner._yuna_fetch_ball
    if previous ~= nil then Fetch.Stop(previous) end
    local play = { owner = owner, phase = "show" }
    ball._yuna_fetch = play
    owner._yuna_fetch_ball = ball
    play.task = ball:DoPeriodicTask(.25, UpdateInvitation)
    UpdateInvitation(ball)
end

function Fetch.Equip(ball, owner)
    owner.AnimState:OverrideSymbol("swap_object", BALL, "swap_object")
    owner.AnimState:Show("ARM_carry")
    owner.AnimState:Hide("ARM_normal")
    if IsYuna(owner) then Invite(ball, owner) end
end

function Fetch.Unequip(ball, owner)
    owner.AnimState:ClearOverrideSymbol("swap_object")
    owner.AnimState:Hide("ARM_carry")
    owner.AnimState:Show("ARM_normal")
    if ball._yuna_fetch ~= nil and ball._yuna_fetch.phase == "show" then Fetch.Stop(ball) end
end

local function RecordReturn(ball, play)
    local owner, cat = play.owner, play.cat
    if not IsYuna(owner) or owner._projection ~= nil or not ball:IsNear(owner, 2.5)
        or owner.components.leader == nil or owner.components.minigame_participator ~= nil
        or not CanPlay(cat, owner) then
        return
    end
    local confidence = Bond.Returned(cat, owner)
    if cat.components.follower:GetLeader() ~= nil or (cat._yuna_bond and cat._yuna_bond.owner) then return end

    local key = owner.userid ~= nil and owner.userid ~= "" and owner.userid or owner
    local trust = cat._yuna_fetch_trust or {}
    cat._yuna_fetch_trust = trust
    local count = (trust[key] or 0) + 1
    if count < RETURNS_TO_BEFRIEND then
        trust[key] = count
        if owner.components.talker ~= nil then
            owner.components.talker:Say(L.fetch_trust)
        end
        return
    end

    trust[key] = nil
    owner.components.leader:AddFollower(cat)
    local duration = confidence >= 80 and 240 or confidence >= 60 and 210
        or confidence >= 40 and 180 or FRIENDSHIP_TIME
    cat.components.follower:AddLoyaltyTime(duration)
    cat.last_hairball_time = GetTime()
    cat.hairball_friend_interval = math.random(TUNING.MIN_HAIRBALL_FRIEND_INTERVAL, TUNING.MAX_HAIRBALL_FRIEND_INTERVAL)
    owner:PushEvent("makefriend")
    if owner.components.talker ~= nil then owner.components.talker:Say(L.fetch_friend) end
end

function Fetch.Land(ball)
    local pos = ball._yuna_landing
    if pos == nil then return end
    ball._yuna_landing = nil
    if ball._yuna_land_task ~= nil then
        ball._yuna_land_task:Cancel()
        ball._yuna_land_task = nil
    end
    ball:RemoveTag("NOCLICK")
    ball.components.inventoryitem.canbepickedup = true
    ball.Physics:Teleport(pos.x, 0, pos.z)
    ball.AnimState:PlayAnimation("idle")
    local returned = ball._yuna_fetch_return
    ball._yuna_fetch_return = nil
    if returned ~= nil then RecordReturn(ball, returned) end
    local play = ball._yuna_fetch
    if play ~= nil then
        play.phase = play.phase == "bat" and "paw" or "fetch"
        UpdateInvitation(ball)
    end
end

local function Launch(ball, owner, pos, height, speed)
    ball._yuna_landing = pos
    ball:AddTag("NOCLICK")
    ball.components.inventoryitem.canbepickedup = false
    ball.AnimState:PlayAnimation("spin", true)
    local projectile = ball.components.complexprojectile
    projectile:SetLaunchOffset(Vector3(0, height, 0))
    local distance = math.sqrt(ball:GetDistanceSqToPoint(pos))
    local min_speed = projectile:CalculateMinimumSpeedForDistance(distance)
    projectile:SetHorizontalSpeed(math.max(speed or 13, min_speed or 0))
    projectile:Launch(Vector3(pos.x, 0, pos.z), owner)
    -- Inventory physics can keep the sphere above the default hit height.
    -- End a short tap at its target instead of letting it overshoot and snap back.
    local duration = distance / math.max(projectile.velocity.x, .01)
    if ball._yuna_land_task ~= nil then
        ball._yuna_land_task:Cancel()
        ball._yuna_land_task = nil
    end
    ball._yuna_land_task = ball:DoTaskInTime(math.clamp(duration, FRAMES, 1.3), function(inst)
        inst._yuna_land_task = nil
        if inst:IsValid() and inst.components.complexprojectile ~= nil and inst:HasTag("activeprojectile") then
            inst.components.complexprojectile:Hit()
        end
    end)
end

local function IsThrowPoint(player, pos)
    if pos == nil then return false end
    local dist_sq = player:GetDistanceSqToPoint(pos)
    return dist_sq >= .25 and dist_sq <= Fetch.THROW_RANGE^2 and IsLand(pos)
        and not TheWorld.Map:IsGroundTargetBlocked(pos)
end

function Fetch.CollectThrow(ball, doer, pos, actions, right)
    if right and ball.prefab == BALL and IsYuna(doer) and IsHeldBy(ball, doer)
        and IsThrowPoint(doer, pos) then
        table.insert(actions, ACTIONS.YUNA_THROW_STRAWBALL)
    end
end

function Fetch.ThrowState(inst, act)
    local pos = act:GetActionPoint()
    if pos ~= nil then inst:FacePoint(pos:Get()) end
    return "throw"
end

function Fetch.Throw(act)
    local ball, owner = act.invobject, act.doer
    local pos = act:GetActionPoint()
    if ball == nil or not ball:IsValid() or ball.prefab ~= BALL or not IsYuna(owner)
        or owner._projection ~= nil or owner.components.rider:IsRiding()
        or owner.components.inventory:GetEquippedItem(EQUIPSLOTS.HANDS) ~= ball
        or not IsThrowPoint(owner, pos) then
        return false
    end
    if ball._yuna_fetch == nil then Invite(ball, owner) end
    local play = ball._yuna_fetch
    if play ~= nil then
        play.phase = "flight"
        play.expires = GetTime() + FETCH_TIMEOUT
    end
    local thrown = owner.components.inventory:DropItem(ball, true)
    if thrown ~= ball or ball.components.inventoryitem.owner ~= nil then
        Fetch.Stop(ball)
        return false
    end
    Launch(ball, owner, pos, .9)
    return true
end

local function BatBall(ball, play)
    -- Knock the toy a short distance to either side, then follow it on foot.
    local start, goal = ball:GetPosition(), play.owner:GetPosition()
    local dx, dz = goal.x - start.x, goal.z - start.z
    local dist = math.sqrt(dx*dx + dz*dz)
    if dist > 1 then
        dx, dz = dx/dist, dz/dist
        local side = math.random() < .5 and -1 or 1
        local tap = Vector3(start.x + dx*.85 - dz*side, 0, start.z + dz*.85 + dx*side)
        if IsLand(tap) and not TheWorld.Map:IsGroundTargetBlocked(tap) then
            play.phase = "bat"
            Launch(ball, play.cat, tap, .12, 4.6)
            return
        end
    end
    play.phase = "paw"
end

function Fetch.OnPlay(ball, cat, airborne)
    local play = ball._yuna_fetch
    if play == nil or play.cat ~= cat or not IsYuna(play.owner) or not CanPlay(cat, play.owner)
        or not cat:IsNear(ball, 3.5) or ball.components.inventoryitem.owner ~= nil then
        return false
    end
    if airborne and play.phase == "fetch" then
        BatBall(ball, play)
    elseif not airborne and play.phase == "paw" and cat:IsNear(ball, 1.8) then
        local visual = SpawnPrefab("yuna_strawball_carry")
        if visual == nil then
            Fetch.Stop(ball)
            return false
        end
        play.visual, play.phase = visual, "carry"
        visual.entity:SetParent(cat.entity)
        visual.Follower:FollowSymbol(cat.GUID, "catcoon_head", 0, 80, 0)
        ball:AddTag("NOCLICK")
        ball.components.inventoryitem.canbepickedup = false
        ball.AnimState:HideSymbol("ball")
        SyncCarriedBall(ball, play)
    else
        return false
    end
    return true
end

local function BringBack(cat, ball, play, loco)
    local owner = play.owner
    if not cat:IsNear(owner, 1.65) then
        if not play.following or not loco:HasDestination() then
            loco:GoToEntity(owner, nil, true)
            play.following = true
        end
        return
    end
    local pos = owner:GetPosition()
    if not IsLand(pos) then return end
    loco:Stop()
    cat:ForceFacePoint(pos:Get())
    SyncCarriedBall(ball, play)
    local start = ball:GetPosition()
    local dx, dz = pos.x - start.x, pos.z - start.z
    local dist = math.sqrt(dx*dx + dz*dz)
    Fetch.Stop(ball)
    if dist <= .8 then
        RecordReturn(ball, play)
    elseif dist <= 2 then
        local drop = Vector3(pos.x - .6*dx/dist, 0, pos.z - .6*dz/dist)
        ball._yuna_fetch_return = play
        Launch(ball, cat, IsLand(drop) and drop or pos, .42, 4)
    end
end

local function FindFetchDetour(cat, owner, ball)
    if not cat:IsNear(owner, 2.8) then return end
    local start, goal = cat:GetPosition(), ball:GetPosition()
    local x, _, z = owner.Transform:GetWorldPosition()
    local dx, dz = goal.x - start.x, goal.z - start.z
    local length = math.sqrt(dx*dx + dz*dz)
    if length <= 2 then return end
    dx, dz = dx/length, dz/length
    local along = (x - start.x)*dx + (z - start.z)*dz
    local side = (x - start.x)*dz - (z - start.z)*dx
    if along <= 0 or along >= length or math.abs(side) >= 1.15 then return end
    -- A direct walk to the toy can collide with Yuna after a throw past her.
    local left = Vector3(x - dx*1.25 - dz*2.2, 0, z - dz*1.25 + dx*2.2)
    local right = Vector3(x - dx*1.25 + dz*2.2, 0, z - dz*1.25 - dx*2.2)
    if IsLand(left) then return left end
    if IsLand(right) then return right end
end

local function WalkToBall(cat, ball, play, loco)
    if play.waypoint ~= nil and cat:GetDistanceSqToPoint(play.waypoint) <= .65^2 then
        play.waypoint = nil
    end
    if play.waypoint == nil then
        play.waypoint = FindFetchDetour(cat, play.owner, ball)
        if play.waypoint ~= nil then
            loco:GoToPoint(play.waypoint, nil, true)
            return
        end
    end
    if play.waypoint ~= nil then
        if not loco:HasDestination() then loco:GoToPoint(play.waypoint, nil, true) end
    elseif loco.bufferedaction == nil or loco.bufferedaction.target ~= ball then
        loco:PushAction(BufferedAction(cat, ball, ACTIONS.CATPLAYAIR), true)
    end
end

local function Step(cat)
    local ball = cat._yuna_fetch_ball
    local play = ball._yuna_fetch
    local loco = cat.components.locomotor
    if cat.sg:HasStateTag("busy") then return end
    play.ready = true
    if cat.components.combat.target ~= nil then
        cat.components.combat:DropTarget()
        loco:Clear()
    end
    if play.phase == "fetch" then
        play.following = nil
        WalkToBall(cat, ball, play, loco)
    elseif play.phase == "paw" then
        if loco.bufferedaction == nil or loco.bufferedaction.target ~= ball then
            loco:PushAction(BufferedAction(cat, ball, ACTIONS.CATPLAYGROUND), true)
        end
    elseif play.phase == "carry" then
        BringBack(cat, ball, play, loco)
    elseif play.phase == "flight" or play.phase == "bat" then
        if loco:HasDestination() then loco:Stop() end
        cat:ForceFacePoint(ball.Transform:GetWorldPosition())
    elseif cat:IsNear(play.owner, 2.4) then
        if loco:HasDestination() then loco:Stop() end
        play.following = nil
        cat:ForceFacePoint(play.owner.Transform:GetWorldPosition())
    elseif not play.following or not loco:HasDestination() then
        loco:GoToEntity(play.owner, nil, true)
        play.following = true
    end
end

function Fetch.ConfigureBrain(brain)
    local cat = brain.inst
    local root = brain.bt.root
    local play = WhileNode(function()
        local ball = cat._yuna_fetch_ball
        return ball ~= nil and ball:IsValid() and ball._yuna_fetch ~= nil
            and IsYuna(ball._yuna_fetch.owner) and CanPlay(cat, ball._yuna_fetch.owner)
    end, "Play fetch", ActionNode(function() Step(cat) end))
    play.parent = root
    -- Keep the native panic nodes ahead of the invitation.
    table.insert(root.children, math.min(4, #root.children + 1), play)
end

local function PersistTrust(inst)
    local on_save, on_load = inst.OnSave, inst.OnLoad
    inst.OnSave = function(entity, data)
        local refs = on_save ~= nil and on_save(entity, data) or nil
        data.yuna_bond = entity._yuna_bond
        if entity._yuna_fetch_trust ~= nil then
            local saved = {}
            for id, count in pairs(entity._yuna_fetch_trust) do
                if type(id) == "string" then saved[id] = count end
            end
            if next(saved) ~= nil then data.yuna_fetch_trust = saved end
        end
        return refs
    end
    inst.OnLoad = function(entity, data, ...)
        if on_load ~= nil then on_load(entity, data, ...) end
        entity._yuna_fetch_trust = data ~= nil and data.yuna_fetch_trust or nil
        Bond.Restore(entity, data and data.yuna_bond)
    end
end

function Fetch.AttachStump(den)
    if not TheWorld.ismastersim then return end
    PersistTrust(den)
    Bond.AttachStump(den)
    local spawner = den.components.childspawner
    local on_spawn = spawner.onspawned
    -- The native spawner replaces a resident with a count while it is inside.
    den:ListenForEvent("childgoinghome", function(inst, data)
        if data.child.prefab == "catcoon" then
            inst._yuna_fetch_trust = data.child._yuna_fetch_trust
            Bond.Move(data.child, inst)
        end
    end)
    spawner:SetSpawnedFn(function(inst, child)
        if on_spawn ~= nil then on_spawn(inst, child) end
        if child.prefab == "catcoon" then
            Bond.Move(inst, child)
            if not inst._yuna_exit then Routine.Depart(child._yuna_bond) end
            child._yuna_fetch_trust = inst._yuna_fetch_trust
            inst._yuna_fetch_trust = nil
        end
    end)
end

function Fetch.AttachCatcoon(cat)
    if not TheWorld.ismastersim then return end
    PersistTrust(cat)
    Bond.Attach(cat)
    local combat = cat.components.combat
    local retarget = combat.targetfn
    combat.targetfn = function(inst, ...)
        local ball = inst._yuna_fetch_ball
        local play = ball ~= nil and ball._yuna_fetch or nil
        if not inst._yuna_move and (play == nil or not play.ready) and retarget ~= nil then
            return retarget(inst, ...)
        end
    end
    local function StopPlaying(inst)
        if inst._yuna_fetch_ball ~= nil then Fetch.Stop(inst._yuna_fetch_ball) end
    end
    cat:ListenForEvent("attacked", StopPlaying)
    cat:ListenForEvent("yuna_catcoon_retreat", StopPlaying)
    cat:ListenForEvent("enterlimbo", StopPlaying)
    cat:ListenForEvent("onremove", StopPlaying)
end

return Fetch
