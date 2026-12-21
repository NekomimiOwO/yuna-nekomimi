local Layout = require("yuna_burrow_layout")
local Burrow = require("yuna_burrow")

local assets = {
    Asset("ANIM", "anim/rabbit_hole.zip"),
    Asset("ANIM", "anim/catcoon_den.zip"),
    Asset("ANIM", "anim/yuna_catcoon_floor.zip"),
    Asset("ANIM", "anim/log.zip"),
    Asset("ANIM", "anim/acorn.zip"),
    Asset("ANIM", "anim/mole_build.zip"),
    Asset("ANIM", "anim/mole_basic.zip"),
    Asset("ANIM", "anim/yuna_burrow_floor.zip"),
    Asset("ANIM", "anim/yuna_burrow_floor_b.zip"),
    Asset("ANIM", "anim/yuna_burrow_floor_c.zip"),
    Asset("ANIM", "anim/rock_stalagmite.zip"),
    Asset("ANIM", "anim/cave_ferns.zip"),
    Asset("ANIM", "anim/mushrooms.zip"),
    Asset("ANIM", "anim/grass.zip"),
    Asset("ANIM", "anim/grass1.zip"),
    Asset("ANIM", "anim/cutgrass.zip"),
    Asset("ANIM", "anim/bulb_plant_single.zip"),
}

local function ClearScenery(inst)
    for _, prop in ipairs(inst._scenery or {}) do
        if prop:IsValid() then prop:Remove() end
    end
    inst._scenery = nil
    inst._shownseed = nil
end

-- One replicated exit. All scenery is visual-only, with no spawners, collision,
-- resources, save records or server-side entities for each rock and blade.
local function Decorate(inst)
    local seed = inst._layoutseed:value()
    -- Other holes, the shoreline and other clients must never see this
    -- backdrop, even when the opening is in their network relevance area.
    local view = ThePlayer and ThePlayer._yuna_den_view
    local visible = seed ~= 0 and view and view.exit == inst
    local molehill = inst._molehill:value() == true
    local trunk = inst._catcoonden:value() == true
    local opening = trunk and "trunk" or molehill and "molehill" or "rabbithole"
    if inst._shown_opening ~= opening then
        inst._shown_opening = opening
        if inst._scenery then ClearScenery(inst) end
        inst.AnimState:SetBank(trunk and "catcoon_den" or molehill and "mole" or "rabbithole")
        inst.AnimState:SetBuild(trunk and "catcoon_den" or molehill and "mole_build" or "rabbit_hole")
        inst.AnimState:PlayAnimation(molehill and "mound_idle" or "idle", molehill)
        local scale = trunk and 1.05 or molehill and 1.28 or 1.65
        inst.Transform:SetScale(scale, scale, scale)
        if trunk then
            inst.Light:SetRadius(9.5)
            inst.Light:SetColour(.82, .98, .71)
        end
    end
    inst.AnimState:OverrideMultColour(1, 1, 1, visible and 1 or 0)
    inst.Light:Enable(visible == true)
    if not visible then
        if inst._scenery then ClearScenery(inst) end
        return
    end
    if inst._shownseed == seed then return end
    ClearScenery(inst)
    inst._shownseed = seed
    inst._scenery = {}
    local x, _, z = inst.Transform:GetWorldPosition()
    local plan = Layout.Make(seed, trunk)
    local pick = Layout.Random(seed + 17)
    local function art(bank, build, anim, dx, dz, scale, warmth)
        local prop = CreateEntity()
        prop.entity:AddTransform()
        prop.entity:AddAnimState()
        prop:AddTag("FX")
        prop:AddTag("NOCLICK")
        prop.persists = false
        prop.Transform:SetPosition(x + dx, 0, z + dz)
        prop.Transform:SetScale(scale, scale, scale)
        prop.AnimState:SetBank(bank)
        prop.AnimState:SetBuild(build)
        prop.AnimState:PlayAnimation(anim, true)
        if warmth then prop.AnimState:SetMultColour(.78, .59, .47, 1) end
        table.insert(inst._scenery, prop)
        return prop.AnimState
    end
    -- Both decals use the same origin. The engine can depth-sort separate
    -- tiles differently as the camera turns, even with distinct sort orders.
    -- OnGround at rotation zero maps sprite X/Y directly to world X/Z.
    local function ground(bank, anim, order)
        local a = art(bank, bank, anim, 0, 0, 1)
        a:SetOrientation(ANIM_ORIENTATION.OnGround)
        a:SetLayer(LAYER_BACKGROUND)
        a:SetSortOrder(order)
        a:SetOceanBlendParams(0)
        return a
    end
    -- A local ground plane, never an overlay on the player's HUD or world.
    local matte = ground("yuna_burrow_floor", "dark", 2)
    matte:SetMultColour(0, 0, 0, 1)
    ground(plan.floorbank, plan.flooranim, 5)
    -- Small client-only pools of light. Reuse scenery entities and keep the
    -- same seeded layout, even when several visitors share this burrow.
    local function glow(radius, red, green, blue)
        local prop = inst._scenery[#inst._scenery]
        prop.entity:AddLight()
        prop.Light:SetRadius(radius)
        prop.Light:SetIntensity(.49)
        prop.Light:SetFalloff(.72)
        prop.Light:SetColour(red, green, blue)
        prop.Light:Enable(true)
    end
    if trunk then
        -- Ferns and rotting wood trace the outer cut, leaving the middle
        -- free for the Catcoon, its cache and the visible exit.
        for _, cell in ipairs(plan.cells) do
            for _, d in ipairs(plan.sides) do
                if not plan.grid[(cell.x+d[1])*10 + cell.z+d[2]] then
                    local offset = (pick()-.5)*1.8
                    local px = cell.x*4 + d[1]*1.42 + d[2]*offset
                    local pz = cell.z*4 + d[2]*1.42 + d[1]*offset
                    if pick(4) ~= 1 then
                        art("ferns", "cave_ferns", "f"..pick(10), px, pz, .47 + .33*pick())
                            :SetMultColour(.92, 1, .75, 1)
                    end
                    if pick(4) == 1 then
                        art("log", "log", "idle", px+d[1]*.48, pz+d[2]*.48, .64)
                            :SetMultColour(.72, .7, .47, 1)
                    end
                end
            end
        end
        for i = 1, 5 do
            local a = i * math.pi * .4
            art("acorn", "acorn", "idle", plan.nx+math.cos(a)*.92,
                plan.nz+math.sin(a)*.82, .46 + pick()*.25)
        end
        art("bulb_plant_single", "bulb_plant_single", "idle", plan.nx*1.23, plan.nz*1.23, .66)
        glow(2.7, .59, .75, .37)
        return
    end
    local mushrooms, rootlit = 0, false
    local function sprout(dx, dz, variety)
        local s = .65 + .32 * pick()
        if variety == 1 then
            art("grass", "grass1", "idle", dx, dz, s * .8)
        elseif variety == 2 then
            art("ferns", "cave_ferns", "f"..pick(10), dx, dz, s)
        else
            art("mushrooms", "mushrooms", ({"red","green","blue"})[pick(3)], dx, dz, s)
            if mushrooms < 2 then
                glow(2.1, .58, .42, .22)
                mushrooms = mushrooms + 1
            end
        end
    end
    for _, cell in ipairs(plan.cells) do
        for _, d in ipairs(plan.sides) do
            if not plan.grid[(cell.x + d[1]) * 10 + cell.z + d[2]] then
                local px, pz = cell.x * 4 + d[1] * 2, cell.z * 4 + d[2] * 2
                -- Leave gaps for the exposed roots and the soil cross section.
                if pick(3) ~= 1 then
                    local offset = (pick() - .5) * 2.2
                    local dx, dz = px + offset * d[2], pz + offset * d[1]
                    local anim = pick(4) == 1 and "med" or "low"
                    art("rock_stalagmite", "rock_stalagmite", anim, dx, dz, .47 + .27 * pick(), true)
                    -- Graze the exposed roots on the wall opposite the nest.
                    if not rootlit and dx * plan.nx + dz * plan.nz < 0 then
                        glow(2.65, .52, .32, .14)
                        rootlit = true
                    end
                end
                if pick(4) ~= 1 then
                    sprout(px - d[1] * .65, pz - d[2] * .65, pick(3) == 1 and pick(3) or plan.theme)
                end
            end
        end
    end
    -- A straw nest with a luminous sprout behind it, clear of the rabbit.
    for i = 1, 8 do
        local a = i * math.pi / 4
        art("cutgrass", "cutgrass", "idle", plan.nx + math.cos(a) * .95,
            plan.nz + math.sin(a) * .8, .7 + pick() * .25)
    end
    art("bulb_plant_single", "bulb_plant_single", "idle", plan.nx * 1.23, plan.nz * 1.23, .75)
    glow(3.25, .7, .53, .3)
end

local function fn()
    local inst = CreateEntity()
    inst.entity:AddTransform()
    inst.entity:AddAnimState()
    inst.entity:AddLight()
    inst.entity:AddNetwork()
    -- The first floor tiles touch the opening before its center has ground.
    -- Protect the anchor from the engine's temporary void-tile cleanup.
    inst:AddTag("ignorewalkableplatformdrowning")
    inst:AddTag("staysthroughvirtualrooms")
    inst:AddTag("yuna_burrow_exit")
    -- The same opening and scale as 1.9.0. Draw it above both ground planes.
    inst.AnimState:SetBank("rabbithole")
    inst.AnimState:SetBuild("rabbit_hole")
    inst.AnimState:PlayAnimation("idle")
    inst.Transform:SetScale(1.65, 1.65, 1.65)
    inst.AnimState:SetLayer(LAYER_WORLD_BACKGROUND)
    inst.AnimState:SetSortOrder(6)
    inst.Light:SetRadius(13)
    inst.Light:SetIntensity(.78)
    inst.Light:SetFalloff(.65)
    inst.Light:SetColour(1, .8, .55)
    inst.Light:Enable(TheNet:IsDedicated())
    inst.Light:EnableClientModulation(true)
    inst._catcoonden = net_bool(inst.GUID, "yuna.catcoonden", "yunaburrowdirty")
    inst._molehill = net_bool(inst.GUID, "yuna.molehill", "yunaburrowdirty")
    inst._layoutseed = net_uint(inst.GUID, "yuna.burrowseed", "yunaburrowdirty")
    inst:AddComponent("raindome")
    inst.entity:SetPristine()
    if not TheNet:IsDedicated() then
        inst.AnimState:OverrideMultColour(1, 1, 1, 0)
        inst:ListenForEvent("yunaburrowdirty", Decorate)
        inst:ListenForEvent("onremove", ClearScenery)
        -- The seed and the exit can arrive in either order on a remote client.
        local function Refresh() Decorate(inst) end
        inst:ListenForEvent("yuna_den_view_changed", Refresh, TheWorld)
        inst:ListenForEvent("playeractivated", Refresh, TheWorld)
        inst:DoTaskInTime(0, Decorate)
    end
    if not TheWorld.ismastersim then return inst end
    inst:AddComponent("inspectable")
    inst:AddComponent("yuna_passage")
    inst.OnSave = Burrow.SaveExit
    inst.OnLoadPostPass = Burrow.LoadExit
    return inst
end

return Prefab("yuna_burrow_exit", fn, assets, { "dirt_puff" })
