local L = require("yuna_strings")
-- Only the owner moves the camera or sends input. The server chooses the vessel.
local Bell = require("yuna_bell")
local Controls = {}
local FOCUS = "yuna_projection"
local function GetOrderedTarget(player)
    local ent = player._yuna_spirit_target:value()
    return ent ~= nil and ent:IsValid() and ent or nil
end
local ANIMAL_TAGS = {
    "yuna_mod_npc",
    "animal", "smallcreature", "largecreature", "insect", "bird", "fish", "oceanfish",
    "hound", "spider", "bat", "worm", "squid", "otter", "slurper", "lavae", "monkey",
    "berrythief", "perd", "walrus", "pig", "manrabbit", "merm", "critter", "birchnutdrake",
}
local EXCLUDED_TAGS = {
    "epic", "smallepic", "boss", "raidboss", "miniboss", "rabbitking", "lordfruitfly",
    "player", "playerghost", "ghost", "structure", "wall", "mech", "INLIMBO",
    "chess", "shadowthrall", "crabking_claw", "bigbernie", "eyeofterror",
    "FX", "deadcreature", "corpse", "shadowminion", "shadowchesspiece", "shadowcreature",
}

local function GetAxis(pos_ctrl, neg_ctrl)
    local value = TheInput:GetAnalogControlValue(pos_ctrl) - TheInput:GetAnalogControlValue(neg_ctrl)
    if math.abs(value) < TUNING.CONTROLLER_DEADZONE_RADIUS then
        value = (TheInput:IsControlPressed(pos_ctrl) and 1 or 0) - (TheInput:IsControlPressed(neg_ctrl) and 1 or 0)
    end
    return value
end

local function GetDirection()
    local x = GetAxis(CONTROL_MOVE_RIGHT, CONTROL_MOVE_LEFT)
    local y = GetAxis(CONTROL_MOVE_UP, CONTROL_MOVE_DOWN)
    if math.abs(x) < TUNING.CONTROLLER_DEADZONE_RADIUS and math.abs(y) < TUNING.CONTROLLER_DEADZONE_RADIUS then
        return -1
    end
    local dir = TheCamera:GetRightVec() * x - TheCamera:GetDownVec() * y
    return math.floor(math.atan2(-dir.z, dir.x) * RADIANS + .5) % 360
end
Controls.GetDirection = GetDirection

local function CanDrive(player)
    return player == ThePlayer and player.HUD ~= nil and not player.HUD:HasInputFocus()
        and not IsPaused()
end

local function IsClientAnimal(ent, player, vessel)
    return ent ~= nil and ent:IsValid() and not ent.isplayer and ent ~= player and ent ~= vessel
        and ent.Network ~= nil and ent.AnimState ~= nil
        and ent.prefab ~= "bernie_active"
        and not ent:HasAnyTag(EXCLUDED_TAGS)
        and (not ent:HasTag("invisible") or ent.prefab == "worm")
        and (ent.prefab == "gingerbreadpig" or ent:HasAnyTag(ANIMAL_TAGS))
end

local function IsClientOwnSkeleton(ent, player)
    if ent == nil or not ent:IsValid() or player == nil then
        return false
    end
    local synced = player._yuna_skeleton ~= nil and player._yuna_skeleton:value() or nil
    return ent == synced
end

local function PositionSecondaryBelowPrimary(hoverer)
    local _, h0 = hoverer.text:GetRegionSize()
    local _, h1 = hoverer.secondarytext:GetRegionSize()
    local _, ty = hoverer.text:GetPosition():Get()
    local target_y = math.min(-30, (ty or 40) - (h0 or 30) * 0.5 - (h1 or 30) * 0.5 - 10)
    hoverer.secondarytext:SetPosition(0, target_y, 0)
end

local function GetHoverTarget(player, view)
    local target = TheInput:GetWorldEntityUnderMouse()
    if target == nil and (view == nil or not view.animal) then
        -- Swimming fish have NOCLICK. Pick only one directly under the pointer.
        local pt = TheInput:GetWorldPosition()
        if pt ~= nil then
            target = TheSim:FindEntities(pt.x, 0, pt.z, 1.5, { "oceanfishable_creature" })[1]
        end
    end
    return target
end

function Controls.ShouldSuppressGhostRMB(player)
    if player == nil or not CanDrive(player) or TheInput:GetHUDEntityUnderMouse() ~= nil then
        return false
    end
    local target = GetHoverTarget(player, nil)
    return IsClientAnimal(target, player, nil) or IsClientOwnSkeleton(target, player)
end

local function BuildViewText(vessel)
    if vessel.prefab == "yuna_spirit" then
        local key = TUNING.YUNA_SPIRIT_KEY:sub(5)
        return L.spirit_title,
            L.float_hint:format(key),
            { .78, .94, 1, 1 }
    end
    local name = vessel.GetDisplayName ~= nil and vessel:GetDisplayName() or vessel.prefab
    return name, nil, vessel:HasTag("yuna_can_attack") and { 1, .78, .55, 1 } or { .72, .96, .9, 1 }
end

local function ClearHighlights(view)
    if view == nil or view.highlights == nil then
        return
    end
    for ent in pairs(view.highlights) do
        if ent:IsValid() and ent.AnimState ~= nil then
            ent.AnimState:SetHighlightColour()
        end
    end
    view.highlights = {}
end

local function ApplySpiritHighlights(player, origin, view, include_body)
    if not origin:IsValid() then
        ClearHighlights(view)
        return
    end
    local ox, _, oz = origin.Transform:GetWorldPosition()
    local hover_target = CanDrive(player) and GetHoverTarget(player, include_body and view or nil) or nil
    local next_highlights = {}
    local ordered = GetOrderedTarget(player)

    for _, ent in ipairs(TheSim:FindEntities(ox, 0, oz, 24)) do
        if IsClientAnimal(ent, player, include_body and origin or nil) then
            local in_reach = origin:GetDistanceSqToInst(ent) <= 25
            local hovered = ent == hover_target
            local combat = ent:HasTag("yuna_can_attack")
            local r, g, b
            if combat then
                if hovered and in_reach then
                    r, g, b = 0.48, 0.16, 0.07
                elseif in_reach then
                    r, g, b = 0.30, 0.09, 0.04
                elseif hovered then
                    r, g, b = 0.26, 0.09, 0.04
                else
                    r, g, b = 0.14, 0.04, 0.02
                end
            else
                if hovered and in_reach then
                    r, g, b = 0.10, 0.38, 0.40
                elseif in_reach then
                    r, g, b = 0.04, 0.24, 0.26
                elseif hovered then
                    r, g, b = 0.06, 0.22, 0.24
                else
                    r, g, b = 0.02, 0.12, 0.14
                end
            end
            if ent == ordered then r, g, b = .65, .48, .18 end
            ent.AnimState:SetHighlightColour(r, g, b, 0)
            next_highlights[ent] = true
        end
    end

    if include_body and hover_target == player and player.AnimState ~= nil then
        player.AnimState:SetHighlightColour(0.22, 0.24, 0.34, 0)
        next_highlights[player] = true
    end

    if not include_body and player:HasTag("playerghost") then
        local skel = player._yuna_skeleton ~= nil and player._yuna_skeleton:value() or nil
        if skel ~= nil and skel:IsValid() and skel.AnimState ~= nil and origin:GetDistanceSqToInst(skel) <= 22 * 22 then
            local mode = Bell.Status(player)
            if mode == "charged" then
                skel.AnimState:SetHighlightColour(0.45, 0.42, 0.14, 0)
            elseif mode == "emergency" then
                skel.AnimState:SetHighlightColour(0.55, 0.21, 0.09, 0)
            else
                skel.AnimState:SetHighlightColour(0.12, 0.30, 0.42, 0)
            end
            next_highlights[skel] = true
        end
    end

    for ent in pairs(view.highlights) do
        if not next_highlights[ent] and ent:IsValid() and ent.AnimState ~= nil then
            ent.AnimState:SetHighlightColour()
        end
    end
    view.highlights = next_highlights
end

local function UpdateHighlights(player, view)
    if not view.vessel:IsValid() then
        ClearHighlights(view)
    elseif view.animal then
        local target = GetOrderedTarget(player)
        if target ~= view.highlighted_attack then
            ClearHighlights(view)
            view.highlighted_attack = target
            if target ~= nil and target.AnimState ~= nil then
                target.AnimState:SetHighlightColour(.65, .27, .14, 0)
                view.highlights[target] = true
            end
        end
    else
        ApplySpiritHighlights(player, view.vessel, view, true)
    end
end

local function UpdateGhostBanner(player, gview)
    if gview == nil or gview.title == nil or gview.hint == nil then
        return
    end
    local mana = math.floor((player._yuna_mana ~= nil and player._yuna_mana:value() or 0) * 0.1)
    local mode = Bell.Status(player)
    local time = Bell.Time(player._yuna_exhaustion:value())
    local title = L.ghost_mana .. mana
    local hint = L.ghost_possess
    if mode == "charged" then
        gview.title:SetColour(0.65, 1, 0.85, 1)
        hint = L.ghost_bell .. hint
    elseif mode == "emergency" then
        title = title .. L.ghost_ready
        gview.title:SetColour(1, 0.76, 0.48, 1)
        hint = L.ghost_penalty .. hint
    else
        title = title .. L.ghost_wait .. time
        gview.title:SetColour(0.78, 0.94, 1, 1)
    end
    gview.title:SetString(title)
    gview.hint:SetString(hint)
end

local function ClearGhostVision(player)
    local gview = player._yuna_ghostview
    if gview ~= nil then
        player._yuna_ghostview = nil
        gview.task:Cancel()
        if gview.onmanadirty ~= nil then
            player:RemoveEventCallback("yuna_manadirty", gview.onmanadirty)
        end
        if gview.title ~= nil then
            gview.title:Kill()
        end
        if gview.hint ~= nil then
            gview.hint:Kill()
        end
        ClearHighlights(gview)
    end
end

local function RefreshGhostVision(player)
    if player ~= ThePlayer then
        return
    end
    if player:HasTag("playerghost") and player._projectionview == nil then
        if player._yuna_ghostview == nil then
            local gview = { highlights = {} }
            if player.HUD ~= nil and player.HUD.controls ~= nil and player.HUD.controls.top_root ~= nil then
                local Text = require("widgets/text")
                gview.title = player.HUD.controls.top_root:AddChild(Text(UIFONT, 26, ""))
                gview.title:SetClickable(false)
                gview.title:SetPosition(0, -48)
                gview.hint = player.HUD.controls.top_root:AddChild(Text(UIFONT, 20, ""))
                gview.hint:SetClickable(false)
                gview.hint:SetPosition(0, -76)
                UpdateGhostBanner(player, gview)
            end
            gview.onmanadirty = function(inst)
                if inst._yuna_ghostview == gview then
                    UpdateGhostBanner(inst, gview)
                end
            end
            player:ListenForEvent("yuna_manadirty", gview.onmanadirty)
            player._yuna_ghostview = gview
            gview.task = player:DoPeriodicTask(0.15, function(inst)
                if inst._yuna_ghostview == gview and inst:HasTag("playerghost") and inst._projectionview == nil then
                    ApplySpiritHighlights(inst, inst, gview, false)
                    UpdateGhostBanner(inst, gview)
                    local ordered = GetOrderedTarget(inst)
                    if ordered ~= nil then
                        local active = CanDrive(inst)
                        local angle = active and GetDirection() or -1
                        if (not active or angle >= 0) and gview.cancel_sent_for ~= ordered then
                            gview.cancel_sent_for = ordered
                            SendModRPCToServer(GetModRPC("yuna", "drive"), 0, angle, nil, nil, nil, not active)
                        end
                    else
                        gview.cancel_sent_for = nil
                    end
                else
                    ClearGhostVision(inst)
                end
            end)
            ApplySpiritHighlights(player, player, gview, false)
        end
    else
        ClearGhostVision(player)
    end
end

local function Drive(player, target)
    local view = player._projectionview
    if view == nil or not view.vessel:IsValid() or view.seq == 0 then
        return
    end
    local active = CanDrive(player)
    local raw_angle = active and target == nil and GetDirection() or -1
    local angle = raw_angle >= 0 and math.floor(raw_angle + 0.5) % 360 or -1
    local attack = active and view.can_attack and TheInput:IsControlPressed(CONTROL_ATTACK) or false
    local sprint = active and view.animal and (TheInput:IsKeyDown(KEY_LSHIFT) or TheInput:IsKeyDown(KEY_RSHIFT)) or false
    local now = GetTime()
    if target ~= nil or angle ~= view.angle or attack ~= view.attack or sprint ~= view.sprint
        or active ~= view.active or now >= view.refresh then
        view.angle, view.attack, view.sprint, view.active, view.refresh = angle, attack, sprint, active, now + .2
        SendModRPCToServer(GetModRPC("yuna", "drive"), view.seq, angle, attack, target, sprint, not active)
    end
    if view.bar ~= nil then
        view.bar:Refresh()
    end
    if now >= (view.next_highlight or 0) then
        view.next_highlight = now + .15
        UpdateHighlights(player, view)
    end
    if not view.ghost then
        local far = player:GetDistanceSqToInst(view.vessel) >= 30 * 30
        if far ~= view.far then
            view.far = far
            if far then
                view.title:SetString(L.far)
                view.title:SetColour(1, 0.45, 0.35, 1)
            else
                view.title:SetString(view.title_text)
                view.title:SetColour(unpack(view.title_colour))
            end
        end
    end
end

local function ClearView(player)
    local view = player._projectionview
    if view ~= nil then
        player._projectionview = nil
        view.task:Cancel()
        player:RemoveEventCallback("onremove", view.removed, view.vessel)
        ClearHighlights(view)
        if view.title ~= nil then
            view.title:Kill()
        end
        if view.bar ~= nil then view.bar:Kill() end
        if view.hint ~= nil then view.hint:Kill() end
        if TheFocalPoint ~= nil then
            TheFocalPoint.components.focalpoint:StopFocusSource(player, FOCUS)
            -- Restore the burrow framing before the next rendered frame.
            if player._yuna_den_view then player._yuna_den_view.HoldZoom() end
        end
    end
    RefreshGhostVision(player)
end

local function Refresh(player)
    if player ~= ThePlayer then
        return
    end
    local vessel = player._yuna_vessel:value()
    local seq = player._yuna_vessel_seq:value()
    if player._projectionview ~= nil and player._projectionview.vessel == vessel then
        player._projectionview.seq = seq
        return
    end
    ClearView(player)
    if vessel == nil or not vessel:IsValid() or player.HUD == nil
        or player.HUD.controls == nil or player.HUD.controls.top_root == nil or TheFocalPoint == nil then
        RefreshGhostVision(player)
        return
    end
    ClearGhostVision(player)
    TheFocalPoint.components.focalpoint:StartFocusSource(player, FOCUS, vessel, 50, 51, 10)
    local Text = require("widgets/text")
    local is_ghost = player:HasTag("playerghost")
    local title_text, controls_text, title_colour = BuildViewText(vessel)
    local view = {
        vessel = vessel,
        seq = seq,
        animal = vessel.prefab ~= "yuna_spirit",
        ghost = is_ghost,
        can_attack = vessel:HasTag("yuna_can_attack"),
        title_text = title_text,
        title_colour = title_colour,
        highlights = {},
        refresh = 0,
        next_highlight = 0,
    }
    view.title = player.HUD.controls.top_root:AddChild(Text(UIFONT, 26, title_text))
    view.title:SetClickable(false)
    view.title:SetPosition(0, view.animal and -35 or -48)
    view.title:SetColour(unpack(title_colour))
    if view.animal then
        local ActionBar = require("widgets/yuna_action_bar")
        view.bar = player.HUD.controls.top_root:AddChild(ActionBar(player, view))
        view.bar:SetPosition(0, -82)
    else
        view.hint = player.HUD.controls.top_root:AddChild(Text(UIFONT, 20, controls_text))
        view.hint:SetClickable(false)
        view.hint:SetPosition(0, -76)
    end
    player._projectionview = view
    view.removed = function()
        if player._projectionview == view then
            ClearView(player)
        end
    end
    player:ListenForEvent("onremove", view.removed, vessel)
    view.task = player:DoPeriodicTask(FRAMES, Drive)
    if not view.animal then
        UpdateHighlights(player, view)
    end
end

function Controls.Attach(player)
    if not TheNet:IsDedicated() then
        player:ListenForEvent("playeractivated", Refresh)
        player:ListenForEvent("yuna_vesseldirty", Refresh)
        player:ListenForEvent("yuna_vessel_seqdirty", Refresh)
        player:ListenForEvent("ghostvision", RefreshGhostVision)
        player:ListenForEvent("playerdeactivated", function(inst)
            ClearView(inst)
            ClearGhostVision(inst)
        end)
        player:ListenForEvent("onremove", function(inst)
            ClearView(inst)
            ClearGhostVision(inst)
        end)
    end
end

function Controls.UpdateHover(hoverer)
    if hoverer == nil or hoverer.isFE or hoverer.owner ~= ThePlayer then
        return
    end
    local player = ThePlayer
    local view = player ~= nil and player._projectionview or nil
    if view == nil then
        hoverer.secondarytext:SetPosition(0, -30, 0)
        if player ~= nil and player.prefab == "yuna" and player:HasTag("playerghost") and CanDrive(player)
            and TheInput:GetHUDEntityUnderMouse() == nil
            and (player.HUD.controls == nil or player.HUD.controls:GetTooltip() == nil) then
            local target = GetHoverTarget(player, nil)
            if IsClientOwnSkeleton(target, player) then
            local mode = Bell.Status(player)
            local str = L.bones
            local colour = mode == "charged" and { 1, 0.9, 0.45, 1 }
                or (mode == "emergency" and { 1, 0.7, 0.45, 1 } or { 0.68, 0.92, 1, 1 })
            local secondarystr
            if mode == "blocked" then
                secondarystr = L.wait .. Bell.Time(player._yuna_exhaustion:value())
            elseif player:GetDistanceSqToInst(target) > 25 then
                secondarystr = L.closer
            elseif mode == "charged" then
                secondarystr = L.revive
            else
                secondarystr = L.emergency
            end
                hoverer.text:SetColour(unpack(colour))
                hoverer.text:SetString(str)
                hoverer.text:Show()
                hoverer.secondarytext:SetString(secondarystr)
                hoverer.secondarytext:Show()
                PositionSecondaryBelowPrimary(hoverer)
                local changed = hoverer.str ~= str or hoverer.secondarystr ~= secondarystr
                hoverer.str = str
                hoverer.secondarystr = secondarystr
                if changed then
                    local pos = TheInput:GetScreenPosition()
                    hoverer:UpdatePosition(pos.x, pos.y)
                end
            elseif IsClientAnimal(target, player, nil) then
                local combat = target:HasTag("yuna_can_attack")
                local in_reach = player:GetDistanceSqToInst(target) <= 25
                local secondarystr = in_reach
                    and (combat and L.rmb_combat or L.rmb_passive)
                    or L.rmb_follow
                hoverer.secondarytext:SetString(secondarystr)
                hoverer.secondarytext:Show()
                if hoverer.str ~= nil then
                    PositionSecondaryBelowPrimary(hoverer)
                end
                local changed = hoverer.secondarystr ~= secondarystr
                hoverer.secondarystr = secondarystr
                if changed then
                    local pos = TheInput:GetScreenPosition()
                    hoverer:UpdatePosition(pos.x, pos.y)
                end
            end
        end
        return
    end
    if not view.vessel:IsValid() or not CanDrive(player) then
        return
    end
    if TheInput:GetHUDEntityUnderMouse() ~= nil
        or (player.HUD.controls ~= nil and player.HUD.controls:GetTooltip() ~= nil) then
        return
    end
    local target = GetHoverTarget(player, view)
    if target == nil then
        return
    end

    local str = target.GetDisplayName ~= nil and target:GetDisplayName() or nil
    local colour = NORMAL_TEXT_COLOUR
    local secondarystr = nil
    if not view.animal then
        if target == player then
            str = str or "Yuna"
            colour = { 0.85, 0.93, 1, 1 }
            secondarystr = L.return_body
        elseif IsClientAnimal(target, player, view.vessel) then
            local combat = target:HasTag("yuna_can_attack")
            local in_reach = view.vessel:GetDistanceSqToInst(target) <= 25
            colour = combat and { 1, 0.72, 0.52, 1 } or { 0.68, 0.96, 0.96, 1 }
            secondarystr = in_reach
                and (combat and L.click_combat or L.click_passive)
                or L.click_follow
        end
    else
        if target == player then
            str = str or "Yuna"
            secondarystr = L.release_hint:format(TUNING.YUNA_SPIRIT_KEY:sub(5))
        elseif view.can_attack and target ~= view.vessel and target:HasTag("_combat")
            and not target:HasAnyTag("player", "playerghost", "structure", "wall", "companion", "INLIMBO") then
            colour = { 1, 0.72, 0.52, 1 }
            secondarystr = L.lock_hint
        end
    end

    if str == nil then
        return
    end
    hoverer.text:SetColour(unpack(colour or NORMAL_TEXT_COLOUR))
    hoverer.text:SetString(str)
    hoverer.text:Show()
    if secondarystr ~= nil then
        hoverer.secondarytext:SetString(secondarystr)
        hoverer.secondarytext:Show()
        PositionSecondaryBelowPrimary(hoverer)
    else
        hoverer.secondarytext:SetPosition(0, -30, 0)
        hoverer.secondarytext:Hide()
    end
    local changed = hoverer.str ~= str or hoverer.secondarystr ~= secondarystr
    hoverer.str = str
    hoverer.secondarystr = secondarystr
    if changed then
        local pos = TheInput:GetScreenPosition()
        hoverer:UpdatePosition(pos.x, pos.y)
    end
end

local last_possess_at
local function AllowPossess()
    local now = GetTime()
    if last_possess_at ~= nil and now - last_possess_at < 0.15 then
        return false
    end
    last_possess_at = now
    return true
end

function Controls.OnMouse(button, down)
    local player = ThePlayer
    local view = player ~= nil and player._projectionview or nil
    if view == nil then
        if down and button == MOUSEBUTTON_RIGHT and player ~= nil and player.prefab == "yuna"
            and player:HasTag("playerghost") and CanDrive(player)
            and TheInput:GetHUDEntityUnderMouse() == nil then
            local target = GetHoverTarget(player, nil)
            local pt = TheInput:GetWorldPosition()
            local net_target = (target ~= nil and target.Network ~= nil) and target or nil
            if (net_target ~= nil or pt ~= nil) and (IsClientOwnSkeleton(target, player) or AllowPossess()) then
                SendModRPCToServer(GetModRPC("yuna", "possess"), 0, net_target, pt ~= nil and pt.x or nil, pt ~= nil and pt.z or nil)
            end
        end
        return
    end
    if not down or not view.vessel:IsValid() or view.seq == 0 or not CanDrive(player)
        or TheInput:GetHUDEntityUnderMouse() ~= nil then
        return
    end
    local target = GetHoverTarget(player, view)
    if not view.animal then
        if button == MOUSEBUTTON_RIGHT or button == MOUSEBUTTON_LEFT then
            if target == player then
                SendModRPCToServer(GetModRPC("yuna", "project"))
                return
            end
            local pt = TheInput:GetWorldPosition()
            local net_target = (target ~= nil and target.Network ~= nil) and target or nil
            if (net_target ~= nil or pt ~= nil) and AllowPossess() then
                SendModRPCToServer(GetModRPC("yuna", "possess"), view.seq, net_target, pt ~= nil and pt.x or nil, pt ~= nil and pt.z or nil)
            end
        end
    elseif button == MOUSEBUTTON_RIGHT then
        SendModRPCToServer(GetModRPC("yuna", "possess"), view.seq)
    elseif button == MOUSEBUTTON_LEFT and view.can_attack and target ~= nil and target.Network ~= nil and target ~= view.vessel then
        Drive(player, target)
    end
end

function Controls.OnSpecial()
    local player = ThePlayer
    local view = player ~= nil and player._projectionview or nil
    if view == nil or not view.vessel:IsValid() or view.seq == 0 or not CanDrive(player) then
        return
    end
    if view.animal then
        SendModRPCToServer(GetModRPC("yuna", "special"), view.seq)
    elseif AllowPossess() then
        SendModRPCToServer(GetModRPC("yuna", "possess"), view.seq, nil, nil, nil, true)
    end
end

function Controls.OnNonCombatAttackKey()
    local player = ThePlayer
    local view = player ~= nil and player._projectionview or nil
    if view ~= nil and view.animal and not view.can_attack then
        Controls.OnSpecial()
    end
end

return Controls
