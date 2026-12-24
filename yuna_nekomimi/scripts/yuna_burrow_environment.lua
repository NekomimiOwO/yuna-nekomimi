-- One native roof per occupied burrow. Its entire radius fits inside the
-- reserved, impassable moat. No changes to the forest's weather or clock.
local Environment = {}

function Environment.Open(exit)
    local roof = exit.components.raindome
    roof:SetRadius(15)
    roof:Enable()
    exit:AddComponent("lightningblocker")
    exit.components.lightningblocker:SetBlockRange(15)
end

function Environment.Shelter(player, exit, inside)
    -- The dome's normal scan protects rabbits and loose items. Cover the
    -- visitor immediately on both sides of the crossing, between scans.
    if inside then
        if not player.components.rainimmunity then player:AddComponent("rainimmunity") end
        player.components.rainimmunity:AddSource(exit)
    elseif player.components.rainimmunity then
        player.components.rainimmunity:RemoveSource(exit)
    end
end

-- The rest of this file runs only for the current camera's owner. Weather
-- creates these local, long-lived emitters when it creates the world.
local PRECIPITATION = { rain = true, snow = true, lunarhail = true, pollen = true }
local function PauseWeather(view)
    local emitters = EmitterManager.awakeEmitters.infiniteLifetimes
    view.weather = {}
    for fx in pairs(emitters) do
        if PRECIPITATION[fx.prefab] and fx.VFXEffect then
            table.insert(view.weather, fx)
        end
    end
    for _, fx in ipairs(view.weather) do
        EmitterManager:Hibernate(fx)
        fx.VFXEffect:ClearAllParticles(0)
    end
end

local NEUTRAL = "images/colour_cubes/identity_colourcube.tex"
local ROOM_CC = { day = NEUTRAL, dusk = NEUTRAL, night = NEUTRAL, full_moon = NEUTRAL }
local MIX = "yuna_burrow"
local AMBIENCE = "set_ambience/ambience"
local function BeginAudio(player, view)
    -- Keep the normal level for creatures, movement, voices, UI and music.
    -- With the full level table DST can also return from a higher-priority mix.
    if not TheMixer.mixes[MIX] then
        local levels = {}
        for bus, gain in pairs(TheMixer.mixes.normal.levels) do levels[bus] = gain end
        levels[AMBIENCE] = .36
        TheMixer:AddNewMix(MIX, .35, 2, levels)
    end
    TheMixer:PushMix(MIX)
    view.filter = { lowdsp = { set_ambience = 950 }, duration = .35 }
    player:PushEvent("pushdsp", view.filter)
    view.sound = TheFocalPoint.SoundEmitter
    view.sound:PlaySound("dontstarve/AMB/caves/main", MIX, .36)
    TheWorld.components.ambientsound:SetWavesEnabled(false)
end

local function Volume(emitter, name, gain)
    if emitter ~= nil and emitter:PlayingSound(name) then emitter:SetVolume(name, gain) end
end

-- DST creates and destroys the rain loops as precipitation changes. Leave
-- their intensity, timing and the thunder events under the weather component.
local function WeatherVolume(view, inside)
    local world = TheWorld ~= nil and TheWorld.SoundEmitter or nil
    Volume(world, "waves", inside and 0 or 1)
    Volume(world, "rain", inside and .5 or 1)
    Volume(view.sound, "treerainsound", inside and 0 or 1)
    Volume(view.sound, "umbrellarainsound", inside and 0 or 1)
    Volume(view.sound, "barriersound", inside and 0 or 1)
end

function Environment.Start(player, view)
    if view.sheltered or player ~= ThePlayer or TheNet:IsDedicated()
        or TheWorld == nil or TheWorld.components == nil
        or TheWorld.components.ambientlighting == nil
        or TheWorld.components.ambientsound == nil
        or TheFocalPoint == nil or TheFocalPoint.SoundEmitter == nil then return end
    view.sheltered = true
    PauseWeather(view)
    BeginAudio(player, view)

    -- The camera uses wall time. A simulation tick can publish sky light
    -- after it, so also set the local light after the simulation finishes.
    -- On frames with only a camera update we still apply the same light.
    view.light_loop = TheFocalPoint.components.updatelooper or TheFocalPoint:AddComponent("updatelooper")
    view.apply_light = function()
        if view.sheltered and player == ThePlayer then
            local mark = view.exit and view.exit:IsValid() and view.exit._catcoonden
            if mark and mark:value() then
                TheSim:SetVisualAmbientColour(.245, .28, .205)
            else
                TheSim:SetVisualAmbientColour(.28, .225, .16)
            end
        end
    end
    view.light_loop:AddPostUpdateFn(view.apply_light)
end

-- Only set the rendered light. The simulation light and vision sources
-- still follow the native conditions, including when focus changes with X.
function Environment.Update(player, view)
    if not view.sheltered or player ~= ThePlayer then return end
    local watcher = player.components.raindomewatcher
    if watcher and watcher ~= view.watcher then
        -- The roof is solid. Suppress the umbrella's lens, rim and barrier
        -- hum only on this active player, including arrivals under an umbrella.
        view.watcher = watcher
        player:StopUpdatingComponent(watcher)
        if watcher:IsUnderRainDome() then
            watcher.underdome = false
            player:PushEvent("exitraindome")
        end
    end
    local vision = player.components.playervision
    local cc = vision and vision:GetCCTable()
    if cc then
        -- Preserve native ghost/equipment filters. PlayerVision publishes
        -- their changes itself and we resume the room tint when they end.
        view.tint = nil
    elseif not view.tint then
        view.tint = true
        player:PushEvent("ccoverrides", ROOM_CC)
    end
    view.apply_light()
    WeatherVolume(view, true)
end

function Environment.Stop(player, view)
    if not view.sheltered then return end
    view.sheltered = nil
    if view.light_loop ~= nil and view.apply_light ~= nil then
        view.light_loop:RemovePostUpdateFn(view.apply_light)
    end
    for _, fx in ipairs(view.weather or {}) do
        if fx:IsValid() then EmitterManager:Wake(fx) end
    end
    if view.watcher and player ~= nil and player:IsValid() and player.components.raindomewatcher == view.watcher then
        player:StartUpdatingComponent(view.watcher)
    end
    if TheWorld ~= nil and TheWorld.components ~= nil and TheWorld.components.ambientsound ~= nil then
        TheWorld.components.ambientsound:SetWavesEnabled(not TheWorld:HasTag("cave"))
    end
    WeatherVolume(view, false)
    if view.sound ~= nil then view.sound:KillSound(MIX) end
    if player ~= nil and player:IsValid() then
        player:PushEvent("popdsp", view.filter)
    end
    TheMixer:PopMix(MIX)
    if view.tint and player ~= nil and player:IsValid() then
        local vision = player.components.playervision
        player:PushEvent("ccoverrides", vision and vision:GetCCTable() or nil)
    end
    -- Re-publish the live colour, including weather and Yuna's current
    -- night vision. The outside phase may have changed during the visit.
    if TheWorld ~= nil and TheWorld.components ~= nil and TheWorld.components.ambientlighting ~= nil then
        TheWorld.components.ambientlighting:OnUpdate(0)
    end
end

return Environment
