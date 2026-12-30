-- Run from the project root with Lua 5.1. No game files are modified.
package.path = "yuna_nekomimi/scripts/?.lua;" .. package.path
package.preload.easing = function()
    return { inSine = function(t, b, c, d) return b + c * (1 - math.cos(math.pi * t / (2 * d))) end }
end
local function noop() end
local function yes() return true end
local function no() return false end
local function id(a) return a end
local function near(a,b)
    assert(math.abs(a-b)<0.00001, tostring(a).." ~= "..tostring(b))
end
local now, serial = 0, 0
function GetTime() return now end
function math.clamp(n, lo, hi) return math.max(lo,math.min(n,hi)) end
local function net()
    local function set(self,value) self.v=value end
    return {value=function(self) return self.v end, set=set, set_local=set}
end
net_bool, net_entity, net_tinybyte, net_ushortint = net, net, net, net
net_byte, net_string, net_uint = net, net, net
FRAMES=1/30
State, TimeEvent, FlattenTree = id, noop, id
function Vector3(x, y, z)
    return { x = x or 0, y = y or 0, z = z or 0,
        Get = function(s) return s.x, s.y, s.z end,
        DistSq = function(a, b) local dx, dz = a.x - b.x, a.z - b.z; return dx * dx + dz * dz end }
end
function EventHandler(name,fn) return {name=name,fn=fn} end
function ActionNode(action) return {action=action} end
function Asset(kind,path) return {kind=kind,path=path} end
TheNet={ IsDedicated=yes, GetIsServer=yes, GetIsHosting=no, GetServerGameMode=function() return "survival" end, GetNetIdForUser=noop }
TheWorld={ ismastersim=true, state={phase="day",isday=true}, HasTag=no,
    Map={ IsPassableAtPoint=yes, IsLandTileAtPoint=yes, IsAboveGroundAtPoint=yes, IsOceanAtPoint=no },
    Pathfinder={ IsClear=yes, KillSearch=noop } }
EQUIPSLOTS={HEAD=1,HANDS=2,BODY=3,YUNA_SPIRIT_BELL="yuna_spirit_bell"}
FOODTYPE={MEAT="MEAT"}
TUNING={TOTAL_DAY_TIME=480,GAMEMODE_STARTING_ITEMS={DEFAULT={}},WILSON_HUNGER_RATE=75/480,DEFAULT_ATTACK_RANGE=2,
        YUNA_QUAD_SPEED_MULT=1.25,YUNA_QUAD_HUNGER_MULT=1.15,
        MOISTURE_SANITY_PENALTY_MAX=-1/18,MOISTURE_WET_THRESHOLD=35}
AllPlayers,Ents={},{}
local function modifiers()
    return {SetModifier=function(self,src,n) self.v=n end,RemoveModifier=function(self) self.v=nil end}
end
local function entity(kind)
    serial = serial+1
    local p={GUID=serial, prefab=kind, userid="u"..serial, tags={},events={},
        components={}, IsValid=function(self)return not self.removed end,
        Remove=function(self)self.removed=true end,
        entity={GetParent=noop,IsVisible=yes}, Transform={GetWorldPosition=function()return 0,0,0 end},
        Physics={Teleport=noop,SetActive=noop,Stop=noop},MiniMapEntity={SetIcon=noop,SetEnabled=function(self,on) self.enabled=on end},
        AnimState={Hide=noop,OverrideSymbol=noop,ClearOverrideSymbol=noop,SetDeltaTimeMultiplier=noop,PlayAnimation=noop,PushAnimation=noop,IsCurrentAnimation=no},
        IsInLimbo=no,watched={},ClearBufferedAction=noop,StopBrain=noop,RestartBrain=noop,Show=noop,
        GetDistanceSqToInst=function(self) return self.dist or 0 end,
        GetPosition=function(self) local x,y,z=self.Transform:GetWorldPosition(); return Vector3(x,y,z) end}
    function p:WatchWorldState(name,fn)
        self.watched[name]=self.watched[name] or {}
        table.insert(self.watched[name],fn)
    end
    function p:HasTag(k) return self.tags[k]==true end
    function p:AddTag(k) self.tags[k]=true end
    function p:RemoveTag(k) self.tags[k]=nil end
    function p:HasAnyTag(...)
        local args = type((...))=="table" and (...) or {...}
        for _,k in ipairs(args) do if self:HasTag(k) then return true end end
        return false
    end
    function p:ListenForEvent(name,fn,src)
        local e=(src or self).events
        e[name]=e[name] or {}
        e[name][fn]=true
    end
    function p:RemoveEventCallback(name,fn,src)
        local e=(src or self).events
        if e[name] then e[name][fn]=nil end
    end
    function p:PushEvent(name,data)
        for fn in pairs(self.events[name] or {}) do fn(self,data) end
    end
    function p:DoTaskInTime(delay,fn)
        local task={delay=delay,fn=fn,Cancel=function(t)t.stopped=true end}
        if delay==0 then fn(self) end
        return task
    end
    p.DoPeriodicTask=p.DoTaskInTime
    p.sg={currentstate={name="idle"},HasStateTag=no,sg={name="test"},statemem={}}
    p.components.locomotor={Stop=noop,RemoveExternalSpeedMultiplier=noop,SetExternalSpeedMultiplier=noop}
    p.components.health={penalty=0,IsDead=function(h)return h.currenthealth<=0 end,
        IsHurt=function(h) return h.currenthealth<(h.maxhealth or 0) end,
        GetMaxWithPenalty=function(h) return h.maxhealth*(1-h.penalty) end,
        SetMaxHealth=function(h,n)h.maxhealth=n h.currenthealth=n end,
        SetCurrentHealth=function(h,n)h.currenthealth=n end,ForceUpdateHUD=noop,
        DoDelta=function(h,n)h.currenthealth=h.currenthealth+n end}
    Ents[serial]=p
    return p
end
local function create_inventory_item()
    local item=entity("yuna_spirit_bell")
    item.entity.AddTransform=noop
    item.entity.AddAnimState=noop
    item.entity.AddNetwork=noop
    item.entity.SetPristine=noop
    item.AnimState.SetBank=noop
    item.AnimState.SetBuild=noop
    item.AnimState.PlayAnimation=function(self,name)self.clip=name end
    item.Transform.SetPosition=noop
    function item:AddComponent(name)
        if name=="inventoryitem" then
            self.components[name]={
                ChangeImageName=function(c,image)c.imagename=image end,
            }
        elseif name=="finiteuses" then
            self.components[name]={
                n=100, SetMaxUses=function(c,n)c.max=n end, SetDoesNotStartFull=noop,
                GetUses=function(c)return c.n end,
                SetUses=function(c,n)c.n=n self:PushEvent("percentusedchange",{percent=n/c.max}) end,
            }
        else
            self.components[name]={}
        end
    end
    return item
end
CreateEntity=create_inventory_item
MakeInventoryPhysics, MakeInventoryFloatable, MakeHauntableLaunch=noop,noop,noop
function Prefab(name,fn,assets)
    assert(name=="yuna_spirit_bell")
    assert(assets and #assets==3, "bell art must be registered on the prefab")
    local files={}
    for _,asset in ipairs(assets) do files[asset.kind]=asset.path end
    assert(files.ANIM=="anim/yuna_spirit_bell.zip")
    assert(files.ATLAS=="images/inventoryimages/yuna_spirit_bell.xml")
    assert(files.IMAGE=="images/inventoryimages/yuna_spirit_bell.tex")
    return fn
end
local make_bell=require("prefabs/yuna_spirit_bell")
do
    local saved_prefab, saved_create = Prefab, CreateEntity
    local constructors = {}
    Prefab = function(name, fn) constructors[name] = fn end
    CreateEntity = function()
        local inst = create_inventory_item()
        inst.Transform.SetScale = function(_, x, y, z) inst.scale = { x, y, z } end
        inst.AnimState.SetMultColour = function(_, r, g, b, alpha) inst.alpha = alpha end
        inst.AddComponent = function(self, name)
            if name == "fader" then
                self.components.fader = {
                    Fade = function(_, from, to, duration) self.fade = { from, to, duration } end,
                }
            end
        end
        return inst
    end
    assert(loadfile("yuna_nekomimi/scripts/prefabs/yuna_catcoon_soul.lua"))()
    local resting = constructors.yuna_catcoon_spirit_rest()
    local dying = constructors.yuna_catcoon_spirit_fx()
    assert(resting.AnimState.clip == "spirit_rest" and resting.alpha == .76)
    assert(dying.AnimState.clip == "spirit_float" and dying.alpha == .88)
    for axis = 1, 3 do
        near(resting.scale[axis], 1.62)
        near(dying.scale[axis], 1.08)
    end
    assert(resting:HasTag("NOCLICK") and resting.persists == false and not resting.FadeOut)
    dying:FadeOut(1.6)
    assert(dying.fade[1] == .88 and dying.fade[2] == 0 and dying.fade[3] == 1.6)
    Prefab, CreateEntity = saved_prefab, saved_create
    print("OK: both Catcoon spirits are 50% larger, with the same opacity and death fade")
end
function SpawnPrefab(name)
    if name=="yuna_spirit" then return entity(name) end
    if name=="yuna_spirit_bell" then return make_bell() end
end
local function inv_bell(player)
    local inv=player.components.inventory
    return inv:GetEquippedItem(EQUIPSLOTS.YUNA_SPIRIT_BELL) or inv.itemslots[1]
end
local function charged(player)
    local item=inv_bell(player)
    return item~=nil and item.components.finiteuses:GetUses()>0
end
local function spend_charge(player)
    inv_bell(player).components.finiteuses:SetUses(0)
end
package.loaded["prefabs/player_common"]=function(_,_,_,common,master) return {common=common,master=master} end
local yuna=require "prefabs/yuna"
local Bell=require "yuna_bell"
local Skills=require "yuna_skills"
local Spirit=require "yuna_projection"
-- Only an ordinary, valid melee target gets an empty-hand ATTACK.
do
    local old_actions, old_inspect = ACTIONS, CONTROL_FORCE_INSPECT
    ACTIONS={ATTACK={},WALKTO={},LOOKAT={},HARVEST={}}
    CONTROL_FORCE_INSPECT=42
    local p=entity("yuna")
    local inv={GetActiveItem=noop,GetEquippedItem=noop,IsHeavyLifting=no,IsFloaterHeld=no}
    p.replica={inventory=inv,combat={CanTarget=yes,IsAlly=no}}
    p.components.playercontroller={IsControlPressed=no}
    local picker={
        GetLeftClickActions=function(self) return {{action=self.default or ACTIONS.LOOKAT}} end,
        SortActionList=function(_,actions,target) return {{action=actions[1],target=target}} end,
    }
    Skills.AttachClawActions(picker,p)
    local function expect(t,action)
        local found=picker:GetLeftClickActions(nil,t)[1]
        assert(found.action==action and (action~=ACTIONS.ATTACK or found.target==t),t.prefab)
    end
    local hive=entity("beehive")
    hive:AddTag("structure")
    hive.replica={combat={}}
    expect(hive,ACTIONS.ATTACK)
    p:AddTag("yuna_quadruped")
    expect(hive,ACTIONS.ATTACK)
    for _,name in ipairs({"evergreen","rock1","beebox"}) do
        local t=entity(name)
        t.replica={}
        expect(t,ACTIONS.LOOKAT)
    end
    for _,tag in ipairs({"wall","mustforceattack","player","companion","noattack"}) do
        hive:AddTag(tag)
        expect(hive,ACTIONS.LOOKAT)
        hive:RemoveTag(tag)
    end
    picker.default=ACTIONS.HARVEST
    expect(hive,ACTIONS.HARVEST)
    picker.default=nil
    inv.GetEquippedItem=yes
    expect(hive,ACTIONS.LOOKAT)
    inv.GetEquippedItem=noop
    p.components.playercontroller.IsControlPressed=yes
    expect(hive,ACTIONS.LOOKAT)
    p.components.playercontroller.IsControlPressed=no
    p.TargetForceAttackOnly=yes
    expect(hive,ACTIONS.LOOKAT)
    p.TargetForceAttackOnly=no
    p.replica.combat.CanTarget=no
    expect(hive,ACTIONS.LOOKAT)
    ACTIONS,CONTROL_FORCE_INSPECT=old_actions,old_inspect
    print("OK: claw targeting respects melee restrictions, tool actions and interactions")
end
local function create(data,ghost,item_charge,custom_sanity_rate)
    local p=entity("yuna")
    table.insert(AllPlayers,p)
    if ghost then p:AddTag("playerghost") end
    local c=p.components
    c.moisture={waterproofnessmodifiers=modifiers()}
    c.eater={
        SetOnEatFn=noop,
        SetDiet=function(self,diet) self.diet=diet end,
        SetStrongStomach=function(self,on) self.strongstomach=on end,
    }
    c.combat={externaldamagemultipliers=modifiers(),externaldamagetakenmultipliers=modifiers(),
        SetDefaultDamage=function(self,n)self.damage=n end,SetAttackPeriod=noop,
        SetRange=function(self,attack,hit) self.attackrange=attack self.hitrange=hit or attack end,
        GetWeapon=function(self) return self.test_weapon end,
        DoAttack=function(self) self.test_attacks=(self.test_attacks or 0)+1 end,
        CanHitTarget=function(self) return self.test_in_range ~= false end,
        ClearAttackTemps=function(self) self.temprange=nil self.temppos=nil end}
    p.GetPosition=function() return Vector3(0,0,0) end
    c.inventory={fuel=1,itemslots={},equipslots={},IsHeavyLifting=no,GetActiveItem=noop,
        GetEquippedItem=function(i,slot)return i.equipslots[slot] end,
        Equip=function(i,item)
            local eq=item.components.equippable
            if not p:HasTag(eq.restrictedtag) then return end
            for k,v in pairs(i.itemslots) do
                if v==item then i.itemslots[k]=nil end
            end
            i.equipslots[eq.equipslot]=item
        end,
        GiveItem=function(i,item)i.itemslots[1]=item return 1 end,
        Has=function(i,k,n) return k=="nightmarefuel" and i.fuel>=n end,
        ConsumeByName=function(i,k,n)assert(i:Has(k,n)) i.fuel=i.fuel-n end}
    for _,key in ipairs({"sanity","hunger"}) do
        c[key]={externalmodifiers=modifiers(),burnratemodifiers=modifiers(),
            SetMax=function(t,n)t.current=n t.max=n end,SetCurrent=function(t,n)t.current=n end,
            GetMaxWithPenalty=function(t)return t.max end,
            DoDelta=function(t,amount)t:SetCurrent(math.clamp(t.current+amount,0,t.max)) end}
    end
    c.sanity.custom_rate_fn = custom_sanity_rate
    c.sanity.light_immunity = {}
    function c.sanity:SetLightDrainImmune(enabled, source)
        self.light_immunity[source] = enabled or nil
    end
    function p.sg:GoToState(name,target)
        if self.currentstate.onexit then self.currentstate.onexit(p) end
        self.statemem={}
        if name=="yuna_projection" then
            self.currentstate=p:HasTag("playerghost") and Spirit.ghost_state or Spirit.state
        elseif name=="yuna_meditate" then
            self.currentstate=Skills.meditate_state
        else
            self.currentstate={name=name}
        end
        if self.currentstate.onenter then self.currentstate.onenter(p,target) end
    end
    yuna.common(p)
    yuna.master(p)
    if item_charge~=nil then
        local item=make_bell()
        item.components.finiteuses:SetUses(item_charge)
        c.inventory:GiveItem(item)
    end
    if data~=nil then p:OnLoad(data) else p:OnNewSpawn() end
    return p
end
local function die(p,kind)
    for slot,item in pairs(p.components.inventory.itemslots) do
        if not item.components.inventoryitem.keepondeath then
            p.components.inventory.itemslots[slot]=nil
        end
    end
    for slot,item in pairs(p.components.inventory.equipslots) do
        if not item.components.inventoryitem.keepondeath then
            p.components.inventory.equipslots[slot]=nil
        end
    end
    local b=entity(kind or "skeleton_player")
    function b:SetSkeletonDescription(ch,who,cause,pk,uid) self.char=ch self.userid=uid end
    Bell.HookSkeleton(b)
    b:SetSkeletonDescription("yuna","Yuna","hound",nil,p.userid)
    p:AddTag("playerghost")
    p:PushEvent("ms_becameghost")
    return b
end
local function confirm(p)
    p:RemoveTag("playerghost")
    p.components.health.currenthealth=50
    p:PushEvent("ms_respawnedfromghost")
end
local function tick(p,n)
    for i=1,n do p._yuna_mana_task.fn(p) end
end
local player=create()
local other=create()
local c=player.components
assert(charged(player) and player._yuna_exhaustion:value()==0)
near(c.combat.damage,27.2)
player:SetYunaHood(true,true)
near(c.moisture.waterproofnessmodifiers.v,.70)
player:SetYunaQuadruped(true,false)
near(c.combat.damage*c.combat.externaldamagemultipliers.v,34)
player:SetYunaQuadruped(false,false)
assert(player:HasTag("MEAT_eater") and not player:HasTag("strongstomach") and not player:HasTag("OMNI_eater"))
assert(#c.eater.diet==2 and c.eater.diet[1]==FOODTYPE.MEAT and c.eater.diet[2]=="YUNA_HONEY" and not c.eater.strongstomach)
assert(player:HasTag("YUNA_HONEY_eater"))
local dish=entity("fishsticks")
dish:AddTag("preparedfood")
dish:AddTag("edible_MEAT")
local mod=c.eater.custom_stats_mod_fn
local h,f,s=mod(player,40,37.5,5,dish)
near(h,50)
near(f,43.125)
near(s,8.75)
local fish=entity("fish")
fish:AddTag("edible_MEAT")
h,f,s=mod(player,8,10,0,fish)
near(h,9.2)
near(f,11.5)
near(s,3)
h,f,s=mod(player,8,10,-10,fish)
assert(s==3)
local meat=entity("meat")
meat:AddTag("edible_MEAT")
meat:AddTag("rawmeat")
h,f,s=mod(player,-3,25,-10,meat)
assert(h==-3 and s==0)
meat:RemoveTag("rawmeat")
h,f,s=mod(player,-3,25,-10,meat)
assert(h==-3 and s==-10)
near(f,28.75)
local monster=entity("monstermeat")
monster:AddTag("edible_MEAT")
monster:AddTag("monstermeat")
monster:AddTag("rawmeat")
h,f,s=mod(player,-20,18.75,-15,monster)
assert(h==0)
near(f,21.5625)
near(s,-7.5)
monster:RemoveTag("rawmeat")
h,f,s=mod(player,-3,18.75,-10,monster)
assert(h==0)
near(f,21.5625)
near(s,-5)
h,f,s=mod(player,3,12,5,entity("carrot"))
assert(h==3 and f==12 and s==5)
do
    local pilot = create()
    local combat = pilot.components.combat
    local target = entity("accuracy_target")
    target.components.combat = {}
    local missed, text = 0, nil
    pilot:ListenForEvent("onmissother", function(_, data)
        assert(data.target == target)
        missed = missed + 1
    end)
    pilot.components.talker = { Say = function(_, value) text = value end }
    local random = math.random
    math.random = function() return .149 end
    combat:DoAttack(target)
    assert(missed==1 and combat.test_attacks==nil and text==require("yuna_strings").melee_miss)
    pilot:SetYunaQuadruped(true,false)
    combat:DoAttack(target)
    assert(missed==2 and combat.test_attacks==nil)
    pilot:SetYunaQuadruped(false,false)
    math.random = function() return .15 end
    combat:DoAttack(target)
    assert(missed==2 and combat.test_attacks==1)
    math.random = function() return .149 end
    combat:DoAttack(target, nil, entity("projectile"))
    assert(missed==2 and combat.test_attacks==2)
    local launcher = entity("launcher")
    launcher.components.weapon = { CanRangedAttack = yes }
    combat:DoAttack(target, launcher)
    assert(missed==2 and combat.test_attacks==3)
    local melee = entity("melee")
    melee.components.weapon = { CanRangedAttack = no }
    combat.test_weapon = melee
    combat:DoAttack(target)
    assert(missed==3 and combat.test_attacks==3)
    combat.test_in_range = false
    combat:DoAttack(target)
    assert(missed==3 and combat.test_attacks==4)
    pilot._projection = {}
    combat.test_in_range = true
    combat:DoAttack(target)
    assert(missed==3 and combat.test_attacks==5)
    pilot._projection = nil
    math.random = random
end
local bones=die(player)
local foreignBones=die(other)
player:SetYunaMana(0)
tick(player,5)
near(player:GetYunaMana(),3)
assert(not Bell.TryReturn(player,foreignBones) and not Bell.TryReturn(other,bones))
local unknown=entity("skeleton_player")
unknown.char="yuna"
assert(not Bell.TryReturn(player,unknown))
local wrong=create()
wrong.prefab="wilson"
wrong:AddTag("playerghost")
assert(not Bell.CanCharge(wrong) and not Bell.TryReturn(wrong,bones))
player.dist=26
assert(not Bell.TryReturn(player,bones))
player.dist=0
Spirit.Possess(player,0,bones)
assert(player._yuna_return and charged(player) and not bones.removed)
assert(not Bell.TryReturn(player,bones))
c.sanity.current=120
confirm(player)
assert(bones.removed and not charged(player) and c.health.currenthealth==1 and c.sanity.current==120)
assert(c.health.maxhealth==150 and player._yuna_exhaustion:value()==0)
confirm(other)
assert(charged(other) and not foreignBones.removed)
local fresh=die(other)
assert(not Bell.TryReturn(other,foreignBones))
assert(Bell.Matches(other,fresh))
print("OK: identity, distance, stale bones, charged and allied revival, food, combat, rain")
local emergency=die(player,"shallow_grave_player")
player:SetYunaMana(0)
assert(Bell.TryReturn(player,emergency))
assert(player._yuna_exhaustion:value()==0)
c.health.penalty=.25
confirm(player)
assert(c.health.maxhealth==150 and c.hunger.max==150 and c.sanity.max==150)
assert(c.health:GetMaxWithPenalty()==15 and c.sanity:GetMaxWithPenalty()==30)
assert(c.health.currenthealth==1 and c.hunger.current==45 and c.sanity.current==20)
assert(Bell.Ceiling(125,300,"sanity")==25)
assert(c.health.penalty==.25 and player._yuna_exhaustion:value()==300)
local blocked=die(player)
assert(not Bell.TryReturn(player,blocked))
now=150
tick(player,1)
assert(c.health.maxhealth==150 and c.sanity.max==150 and c.hunger.max==150)
assert(c.health:GetMaxWithPenalty()==83 and c.sanity:GetMaxWithPenalty()==90)
assert(Bell.Ceiling(150,150,true)==98)
assert(c.health.currenthealth==1 and c.hunger.current==45 and c.sanity.current==20)
local save={is_ghost=true}
player:OnSave(save)
local bs={}
blocked:OnSave(bs)
assert(save.yuna_bell_item and save.yuna_bell==nil and save.yuna_exhaustion==150)
now=1120
local reloaded=create(save,true,0)
reloaded.userid=player.userid
blocked:OnLoad(bs)
Bell.RefreshBones(reloaded)
assert(reloaded._yuna_skeleton:value()==blocked and reloaded._yuna_exhaustion:value()==150)
assert(not charged(reloaded) and not Bell.TryReturn(reloaded,blocked))
local function animal(hp,maximum)
    local a=entity("hound")
    a:AddTag("animal")
    a:AddTag("yuna_can_attack")
    a.components.health:SetMaxHealth(maximum)
    a.components.health.currenthealth=hp
    return a
end
local function hurt(a,hp)
    local h=a.components.health
    h.currenthealth=hp
    if hp<=0 then a:PushEvent("death") end
    a:PushEvent("healthdelta")
end
do
    local hunter = create()
    hunter:SetYunaHood(true, true)
    local prey = animal(100, 100)
    local fx = {}
    local original_spawn = SpawnPrefab
    SpawnPrefab = function(name)
        if name == "minotaur_blood1" or name == "shadowstrike_slash_fx" then
            fx[name] = (fx[name] or 0) + 1
            return { Transform = { SetPosition = noop } }
        end
        return original_spawn(name)
    end
    local worldstate = TheWorld.state
    for _, phase in ipairs({"day", "dusk", "night"}) do
        TheWorld.state = { phase = phase, isday = phase == "day" }
        hunter:PushEvent("onhitother", { target = prey, damage = 40, from_doattack = true })
        assert(prey.components.health.currenthealth == 100 and not prey._yuna_bleed_task)
    end
    hunter:SetYunaQuadruped(true, false)
    for _ = 1, 3 do
        hunter:PushEvent("onhitother", { target = prey, damage = 40, from_doattack = true })
    end
    assert(prey.components.health.currenthealth == 85 and fx.shadowstrike_slash_fx == 1)
    for _ = 1, 4 do prey._yuna_bleed_task.fn(prey) end
    assert(prey.components.health.currenthealth == 69 and fx.minotaur_blood1 == 4 and not prey._yuna_bleed_task)
    SpawnPrefab = original_spawn
    TheWorld.state = worldstate
end
local pet=animal(55,100)
reloaded:SetYunaMana(50)
Spirit.Possess(reloaded,0,pet)
assert(reloaded._projection.ghost_mode and reloaded._projection.animal==pet)
tick(reloaded,5)
near(reloaded:GetYunaMana(),46.5)
do
    local owner = reloaded.userid
    reloaded.userid = "test_owner"
    pet._yuna_bond={owner="test_owner",players={test_owner={trust=100}}}
    tick(reloaded,5)
    near(reloaded:GetYunaMana(),46.5-3.5*.75)
    pet._yuna_bond.players.test_owner.trust=99
    tick(reloaded,5)
    near(reloaded:GetYunaMana(),46.5-3.5*1.75)
    pet._yuna_bond.owner="other"
    pet._yuna_bond.players.other={trust=100}
    tick(reloaded,5)
    near(reloaded:GetYunaMana(),46.5-3.5*2.75)
    pet._yuna_bond=nil
    reloaded.userid=owner
    reloaded:SetYunaMana(46.5)
end
print("OK: Catcoon possession discount requires matching owner and full trust")
local hp=reloaded.components.health.currenthealth
hurt(pet,0)
assert(reloaded._projection==nil and reloaded.components.health.currenthealth==hp)
now=1269.9
tick(reloaded,1)
assert(reloaded._yuna_exhaustion:value()==1 and not Bell.TryReturn(reloaded,blocked))
now=1270
tick(reloaded,1)
assert(reloaded._yuna_exhaustion:value()==0 and reloaded.components.health.maxhealth==150)
assert(Bell.TryReturn(reloaded,blocked))
confirm(reloaded)
near(reloaded.components.sanity:GetMaxWithPenalty(),30)
print("OK: no mana emergency, fixed bases, 10/30/20% caps, 150 s save/load, ghost possession, retry at exactly 300 s")
local q=create()
local inv=q.components.inventory
spend_charge(q)
q:SetYunaMana(49)
Skills.ToggleMeditate(q,true)
assert(not q._yuna_ritual and inv.fuel==1)
q:SetYunaMana(20)
q:SetYunaStamina(20)
q.components.health.currenthealth=150
q.components.hunger.current=150
local old_ishurt=q.components.health.IsHurt
q.components.health.IsHurt=function(h) return h.currenthealth<h.maxhealth end
Skills.ToggleMeditate(q)
assert(q._yuna_meditating and not q._yuna_ritual)
tick(q,5)
for _=1,5 do q.sg.statemem.meditate_task.fn(q) end
near(q:GetYunaMana(),21.5)
near(q:GetYunaStamina(),24)
assert(q._yuna_stamina_rate:value()==1)
near(q.components.sanity.externalmodifiers.v,2.5/60)
near(q.components.health.currenthealth,150)
near(q.components.hunger.current,150)
q:SetYunaMana(20)
q:SetYunaStamina(20)
q.components.health.currenthealth=100
q.components.hunger.current=100
for _=1,5 do q.sg.statemem.meditate_task.fn(q) end
tick(q,5)
near(q:GetYunaMana(),21.5)
near(q.components.health.currenthealth,100.5)
near(q:GetYunaStamina(),17.5)
assert(q._yuna_stamina_rate:value()==2)
near(q.components.hunger.current,99.9)
q:SetYunaStamina(0)
q.sg.statemem.meditate_task.fn(q)
tick(q,5)
near(q:GetYunaStamina(),0)
assert(q._yuna_stamina_rate:value()==0)
near(q.components.health.currenthealth,100.5)
near(q.components.hunger.current,99.9)
q.components.health.IsHurt=old_ishurt
q.components.health.currenthealth=150
q.components.hunger.current=150
q:SetYunaMana(100)
q:SetYunaStamina(100)
Skills.ToggleMeditate(q,true)
local first=q._yuna_ritual
assert(first and first.delay==3)
q.sg:GoToState("hit")
assert(first.stopped and not q._yuna_ritual and inv.fuel==1 and q:GetYunaMana()==100)
Skills.ToggleMeditate(q,true)
inv.fuel=0
q._yuna_ritual.fn(q)
assert(not charged(q) and q:GetYunaMana()==100)
inv.fuel=1
Skills.ToggleMeditate(q,true)
local r=q._yuna_ritual
Skills.ToggleMeditate(q,true)
assert(r==q._yuna_ritual)
r.fn(q)
assert(charged(q) and q:GetYunaMana()==50 and inv.fuel==0)
Skills.ToggleMeditate(q,true)
assert(not q._yuna_ritual)
local old=create({yuna_mana=12})
assert(charged(old))
die(old)
spend_charge(old)
Skills.ToggleMeditate(old,true)
assert(not old._yuna_ritual)
print("OK: fallback for old saves, 3 s ritual, interrupts, fuel recheck, one charge, no ghost recharge")
local function pilot(hp,cap)
    local a=animal(hp,cap)
    now=now+0.2
    q.sg:GoToState("yuna_projection")
    local ss=q._projection
    Spirit.Possess(q,ss.seq,a)
    assert(ss.animal==a)
    return a
end
q:SetYunaMana(25)
q.sg:GoToState("yuna_projection")
tick(q,5)
near(q:GetYunaMana(),26)
Spirit.Return(q,false)
q.components.health.currenthealth=150
local a=pilot(40,100)
hurt(a,25)
hurt(a,0)
near(q.components.health.currenthealth,130)
local b=pilot(100,100)
hurt(b,12)
hurt(b,100)
hurt(b,0)
near(q.components.health.currenthealth,80)
local d=pilot(80,100)
hurt(d,1)
Spirit.Return(q,false)
hurt(d,0)
near(q.components.health.currenthealth,80)
local e=pilot(15,50)
hurt(e,0)
near(q.components.health.currenthealth,72.5)
print("OK: projection regen, injured host, healing cap, lethal hit, manual return and successive hosts")
local x=create()
local target=die(x)
assert(Bell.TryReturn(x,target))
x:PushEvent("respawnfromghost",{source=entity("reviver")})
confirm(x)
assert(charged(x) and not target.removed and x.components.health.currenthealth==50)
local spirit=die(x)
spend_charge(x)
assert(Bell.TryReturn(x,spirit))
confirm(x)
local restart=now
x:SetYunaMana(80)
Skills.ToggleMeditate(x,true)
x._yuna_ritual.fn(x)
assert(charged(x))
local paid=die(x)
assert(Bell.TryReturn(x,paid))
confirm(x)
assert(not charged(x) and x.components.health.currenthealth==1)
assert(x._yuna_exhaustion:value()==300)
local last=15
for sec=1,300 do
    now=restart+sec
    Bell.Tick(x)
    assert(x.components.health.maxhealth==150 and x.components.hunger.max==150 and x.components.sanity.max==150)
    local ceiling=x.components.health:GetMaxWithPenalty()
    assert(ceiling>=last and (sec==300 or ceiling<150))
    assert(x.components.health.currenthealth==1)
    assert(x._yuna_exhaustion:value()==300-sec)
    last=ceiling
end
assert(last==150 and x.components.hunger.max==150 and x.components.sanity.max==150)
assert(x.components.hunger.current==45 and x.components.sanity.current==20)
local monster=animal(500,500)
monster:AddTag("epic")
die(x)
Spirit.Possess(x,0,monster)
assert(not x._projection)
print("OK: competing revive, charged return during emergency, all 300 timer steps, boss exclusion")
do
    local old=create({yuna_exhaustion=300,yuna_bell_item=true})
    assert(old.components.hunger.current==15)
    local patient=create({yuna_exhaustion=300,yuna_bell_item=true,yuna_fixed_base=true})
    local stats=patient.components
    stats.health:SetCurrentHealth(100)
    stats.hunger:DoDelta(150)
    stats.sanity:DoDelta(150)
    assert(stats.health.currenthealth==15 and stats.hunger.current==45 and stats.sanity.current==30)
    stats.hunger:DoDelta(-5)
    stats.sanity:DoDelta(-2)
    now=now+150
    Bell.Tick(patient)
    assert(stats.health.currenthealth==15 and stats.hunger.current==40 and stats.sanity.current==28)
    stats.health.penalty=.25
    stats.sanity:DoDelta(200)
    stats.hunger:DoDelta(200)
    assert(stats.sanity.current==90 and stats.hunger.current==98)
    now=now+150
    Bell.Tick(patient)
    near(stats.health:GetMaxWithPenalty(),112.5)
    assert(stats.sanity.current==90 and stats.hunger.current==98)
    stats.hunger:DoDelta(200)
    stats.sanity:DoDelta(200)
    assert(stats.sanity.current==150 and stats.hunger.current==150)
end
print("OK: legacy hunger, recovery without refill, gain limits and existing penalties")
-- Exercise the same callbacks registered by modmain, with host input.
local pt = YUNA_TEST_PT == true
local zh = YUNA_TEST_ZH == true
local function pick(en_s, pt_s, zh_s) return zh and zh_s or (pt and pt_s or en_s) end
LOC = { GetLocaleCode = function() return pick("en", "pt", "zh") end }
local env=setmetatable({locale=LOC.GetLocaleCode()},{__index=_G})
setfenv(assert(loadfile("yuna_nekomimi/modinfo.lua")),env)()
local cfg={}
for _,v in ipairs(env.configuration_options) do cfg[v.name]=v.default end
assert(env.name==pick("Yuna - The Nekomimi","Yuna - Gata Espiritual","Yuna - 猫娘"))
assert(env.version=="2.2.3" and cfg.CATCOON_LONG_FOLLOW=="medium" and cfg.KEY_HUD_RESET=="KEY_F7" and cfg.YUNA_LANGUAGE=="auto" and cfg.QUAD_SPEED_MULT==1.25 and cfg.CLAW_DAMAGE==27.2 and cfg.NIGHT_VISION_MODE=="quad")
for i, value in ipairs({"auto", "en", "pt_BR", "zh"}) do
    assert(env.configuration_options[1].options[i].data == value)
end
do
    local route_opt
    for _,v in ipairs(env.configuration_options) do
        if v.name=="CATCOON_LONG_FOLLOW" then route_opt=v end
    end
    assert(route_opt and route_opt.default=="medium" and #route_opt.options==4)
    local expected_vals={false,"light","medium","high"}
    for i,val in ipairs(expected_vals) do assert(route_opt.options[i].data==val) end
end
-- Applying the host's language updates Yuna's settings menu.
do
    local function info(locale)
        local t={locale=locale}
        setfenv(assert(loadfile("yuna_nekomimi/modinfo.lua")),t)()
        return t
    end
    local data, screen_class, hook=info("en"), {}, nil
    local function load_menu()
        local frontend={
            modinfo=data, ipairs=ipairs, pairs=pairs,
            GLOBAL={LOC=LOC, KnownModIndex={GetModInfo=function(_,name) if name=="yuna" then return data end end}},
            require=function() return screen_class end,
            AddClassPostConstruct=function(_,fn) assert(not hook); hook=fn end,
        }
        setfenv(assert(loadfile("yuna_nekomimi/modservercreationmain.lua")),frontend)()
    end
    local function compare(expected)
        assert(data.name==expected.name and data.description==expected.description)
        for i,opt in ipairs(data.configuration_options) do
            local ref=expected.configuration_options[i]
            assert(opt.name==ref.name and opt.default==ref.default and opt.label==ref.label and opt.hover==ref.hover)
            for j,c in ipairs(opt.options) do
                local r=ref.options[j]
                assert(c.data==r.data and c.description==r.description and c.hover==r.hover)
            end
        end
    end
    data.configuration_options[2].saved="light"
    load_menu()
    local apply=function(_,value) data.configuration_options[1].saved=value end
    local panel={ modname="yuna", Apply=apply }
    hook(panel)
    local unrelated={ modname="other", Apply=apply }
    hook(unrelated)
    assert(unrelated.Apply==apply)
    for _, value in ipairs({"pt_BR","zh","en","auto"}) do
        panel:Apply(value)
        compare(info(value=="auto" and LOC.GetLocaleCode() or value))
        load_menu()
        compare(info(value=="auto" and LOC.GetLocaleCode() or value))
        assert(data.configuration_options[1].saved==value)
    end
    data.configuration_options[1].saved=nil
    load_menu()
    compare(info(LOC.GetLocaleCode()))
    for _, alias in ipairs({"zhr", "chs", "zh_CN", "zh-cn"}) do
        local zinfo = info(alias)
        assert(zinfo.name == info("zh").name and zinfo.description == info("zh").description)
    end
    assert(data.configuration_options[2].saved=="light")
    print("OK: Apply and reload translate Yuna's settings without changing other saved options")
end
GLOBAL=_G
Map={CanDeployRecipeAtPoint=yes}
STRINGS=setmetatable({}, {__index=function(t,k) t[k]={} return t[k] end})
AddMinimapAtlas,AddModCharacter,modimport,AddComponentPostInit,AddStategraphState=noop,noop,noop,noop,noop
local component_hooks={}
function AddComponentPostInit(name,fn) component_hooks[name]=fn end
function AddBrainPostInit(name,fn) assert((name=="rabbitbrain" or name=="molebrain" or name=="catcoonbrain") and type(fn)=="function") end
local widget_hooks,graph_hooks={},{}
function AddStategraphPostInit(name,fn) graph_hooks[name]=fn end
function AddClassPostConstruct(name,fn) widget_hooks[name]=fn end
STRINGS.CHARACTERS.GENERIC={
    DESCRIBE={FISH="generic fish", AXE="generic axe", BAT={GENERIC="generic bat",ACID="acid bat"}},
    ANNOUNCE_EAT={INVALID="generic refusal"},
}
package.loaded.speech_wilson=STRINGS.CHARACTERS.GENERIC
LanguageTranslator={
    languages={pt=true, zh=true},
    GetTranslatedString=function(self,path,language)
        assert(language==(zh and "zh" or "pt"))
        if path=="STRINGS.CHARACTERS.GENERIC.DESCRIBE.AXE" then
            return language=="zh" and "一把斧头。" or "machado"
        end
    end,
}
local rpc, hooks, inputs = {}, {}, {}
function AddClientModRPCHandler(mod,name,fn) assert(mod=="yuna_catcoon" and (name=="menu" or name=="menu_sync" or name=="guide") and type(fn)=="function") end
RegisterInventoryItemAtlas=noop
MOD_RPC={yuna={meditate="meditate"}}
function GetModConfigData(name) return cfg[name] end
function AddModRPCHandler(mod,name,fn) rpc[name]=fn end
function AddPrefabPostInit(prefab,fn) hooks[prefab]=fn end
function AddPrefabPostInitAny(fn) hooks.any=fn end
function AddSimPostInit(fn) fn() end
KEY_SHIFT=402
KEY_V,KEY_X,KEY_H,KEY_Z=118,120,104,122
local shift=false
TheInput={AddKeyDownHandler=function(self,key,f) inputs[key]=f end,
    AddMouseButtonHandler=noop, AddControlHandler=noop, IsKeyDown=function(self,key)return key==KEY_SHIFT and shift end}
TheFrontEnd={GetActiveScreen=function()return {name="HUD"} end}
ThePlayer=create()
ThePlayer.HUD={HasInputFocus=no}
local sent=0
function SendModRPCToServer(name,...)
    sent=sent+1
    rpc[name](ThePlayer,...)
end
local bell_recipe
TECH={NONE={ORPHANAGE=0}}
function Ingredient(name,amount) return {type=name,amount=amount} end
function AddCharacterRecipe(name,ingredients,tech,config,filters)
    assert(tech==TECH.NONE)
    if name=="yuna_catcoon_collar" then
        assert(config.builder_tag=="yuna" and config.image=="yuna_catcoon_collar.tex")
        local amounts={}
        for _, ingredient in ipairs(ingredients) do amounts[ingredient.type]=ingredient.amount end
        assert(#ingredients==3 and amounts.rope==2 and amounts.goldnugget==1 and amounts.petals==2 and not amounts.nightmarefuel)
        return
    end
    assert(config.builder_tag=="yuna")
    if name=="yuna_catcoon_kit" then
        assert(config.placer=="yuna_catcoon_kit_placer" and config.testfn)
        assert(config.atlas=="images/inventoryimages/yuna_catcoon_kit.xml" and config.image=="yuna_catcoon_kit.tex")
        local amounts={}
        for _, ingredient in ipairs(ingredients) do amounts[ingredient.type]=ingredient.amount end
        assert(#ingredients==4 and amounts.boards==4 and amounts.rope==2 and amounts.cutgrass==6 and amounts.honey==1)
        return
    end
    if name=="yuna_catcoon_guide" then
        assert(filters[1]=="TOOLS" and config.image=="yuna_catcoon_guide.tex" and config.builder_tag=="yuna")
        local amounts={}
        for _, ingredient in ipairs(ingredients) do amounts[ingredient.type]=ingredient.amount end
        assert(#ingredients==3 and amounts.cutgrass==3 and amounts.log==2 and amounts.petals==2)
        return
    end
    if name=="yuna_strawball" then
        assert(filters[1]=="TOOLS" and config.image=="yuna_strawball.tex")
        assert(#ingredients==1 and ingredients[1].type=="cutgrass" and ingredients[1].amount==3)
        return
    end
    assert(name=="yuna_spirit_bell" and filters[1]=="MAGIC" and config.image=="yuna_spirit_bell.tex")
    config.name, config.product, config.level = name, name, tech
    config.ingredients,config.character_ingredients,config.tech_ingredients=ingredients,{},{}
    bell_recipe=config
end
cfg.NIGHT_VISION_MODE="always"
ACTIONS=ACTIONS or {}
ACTIONS.ACTIVATE = ACTIONS.ACTIVATE or {id="ACTIVATE",priority=2}
MAX_VIRTUALROOMSETS=32
VIRTUALROOM_BOUNDINGBOXES,VIRTUALROOMSETHASHTONAME,VIRTUALROOMSETNAMETOHASH={},{},{}
hash=id
local scene_action, player_postinit
function AddPlayerPostInit(fn) player_postinit=fn end
local registered_component_actions = {}
function AddComponentAction(category,component,fn)
    local key = category .. ":" .. component
    assert(not registered_component_actions[key], "duplicate component action " .. key)
    registered_component_actions[key] = true
    if category=="POINT" then
        assert(component=="inventoryitem" and fn==require("yuna_fetch").CollectThrow)
        return
    end
    if category=="SCENE" and (component=="workable" or component=="trader") then
        assert(type(fn)=="function")
        return
    end
    if category=="USEITEM" or category=="INVENTORY" then
        assert(component=="inventoryitem" and type(fn)=="function")
        return
    end
    assert(category=="SCENE" and component=="yuna_passage")
    scene_action=fn
end
function AddAction(name,label,fn)
    ACTIONS[name]={id=name,str=label,fn=fn}
    return ACTIONS[name]
end
ActionHandler,AddStategraphActionHandler=id,noop
package.loaded["components/skinner"] = true
SetSkinsOnAnim = noop
-- Start as a player using the default world setting. The server emulation resumes
-- after the client has registered its localized actions, speech and widgets.
TheNet.IsDedicated = no
dofile("yuna_nekomimi/modmain.lua")
TheNet.IsDedicated = yes
assert(TUNING.YUNA_NIGHT_VISION_MODE=="quad")
do
    local gestures={}
    local puppet={DoChangeEmote=function(self)
        gestures[#gestures+1]=self.queued_change_slot
    end}
    widget_hooks["widgets/skinspuppet"](puppet)
    puppet.prefabname,puppet.queued_change_slot="yuna","hand"
    puppet:DoChangeEmote()
    assert(puppet.queued_change_slot=="" and #gestures==0)
    puppet.queued_change_slot="body"
    puppet:DoChangeEmote()
    puppet.prefabname,puppet.queued_change_slot="wilson","hand"
    puppet:DoChangeEmote()
    assert(#gestures==2 and gestures[1]=="body" and gestures[2]=="hand")
end
do
    local layout = require("yuna_burrow_layout")
    local h = entity("rabbithole")
    h.iscollapsed = net()
    h.iscollapsed:set(false)
    local p = entity("yuna")
    local function first(target, player, right)
        local list = {}
        scene_action(target, player, list, right)
        return list[1]
    end
    assert(first(h, p, true) == ACTIONS.YUNA_ENTER_DEN)
    local stump = entity("catcoonden")
    local rmb = { ACTIONS.ACTIVATE }
    scene_action(stump, p, rmb, true)
    table.sort(rmb, function(a,b) return a.priority > b.priority end)
    assert(rmb[1] == ACTIONS.YUNA_ENTER_STUMP and rmb[2] == ACTIONS.ACTIVATE)
    assert(rmb[1].str == pick("Enter stump", "Entrar no tronco", "进入树桩"))
    assert(first(stump,p,false) == nil and first(stump,entity("wilson"),true) == nil)
    stump:AddTag("burnt")
    assert(first(stump,p,true) == nil)
    assert(first(h, p, false) == nil and first(h, entity("wilson"), true) == nil)
    local guest = entity("wilson")
    guest:AddTag("player")
    player_postinit(guest)
    assert(guest._yuna_den_exit and guest._yuna_den_map_hidden)
    assert(first(h, guest, true) == nil)
    h:AddTag("yuna_den_guest_open")
    assert(first(h, guest, true) == ACTIONS.YUNA_ENTER_DEN)
    h:RemoveTag("yuna_den_guest_open")
    assert(first(h, guest, true) == nil)
    assert(ACTIONS.YUNA_OPEN_DEN.str == pick("Open for guests", "Abrir para visitantes", "允许访客进入"))
    local owner, dedicated = ThePlayer, TheNet.IsDedicated
    ThePlayer, TheNet.IsDedicated = p, no
    p.components.playercontroller = { IsAOETargeting = no }
    p.replica = { inventory = { GetActiveItem = no } }
    local picker = {
        GetRightClickActions = function() return { ACTIONS.YUNA_ENTER_DEN } end,
        SortActionList = function(_, actions) return actions end,
    }
    require("yuna_burrow").AttachGuestPicker(picker, p)
    shift=true
    assert(picker:GetRightClickActions(nil,h)[1] == ACTIONS.YUNA_OPEN_DEN)
    shift=false
    assert(picker:GetRightClickActions(nil,h)[1] == ACTIONS.YUNA_ENTER_DEN)
    ThePlayer, TheNet.IsDedicated = owner, dedicated
    local exit = entity("yuna_burrow_exit")
    p._yuna_den_exit = net()
    assert(first(exit, p, true)==nil)
    p._yuna_den_exit:set(entity("yuna_burrow_exit"))
    assert(first(exit, p, true)==nil)
    p._yuna_den_exit:set(exit)
    assert(first(exit, p, true)==ACTIONS.YUNA_EXIT_DEN)
    guest._yuna_den_exit:set(exit)
    assert(first(exit, guest, true)==ACTIONS.YUNA_EXIT_DEN)
    assert(ACTIONS.YUNA_ENTER_DEN.str == pick("Enter", "Entrar", "进入"))
    p:AddTag("playerghost")
    assert(first(h, p, true) == nil)
    p:RemoveTag("playerghost")
    h.iscollapsed:set(true)
    assert(first(h, p, true) == nil)
    local themes = {}
    for i = 1, 500 do
        local seed = layout.Seed(i * 2.5, -i)
        assert(seed == layout.Seed(i * 2.5 + .0001, -i))
        local a, b = layout.Make(seed), layout.Make(seed)
        assert(a.grid[0] and #a.cells >= 11 and #a.cells <= 15)
        assert(a.nx == b.nx and a.nz == b.nz and #a.cells == #b.cells)
        local seen = {}
        for j, cell in ipairs(a.cells) do
            local key = cell.x * 10 + cell.z
            assert(a.grid[key] and not seen[key] and math.abs(cell.x) <= 2 and math.abs(cell.z) <= 2)
            assert(cell.x == b.cells[j].x and cell.z == b.cells[j].z and cell.kind == b.cells[j].kind)
            seen[key] = true
        end
        assert(seen[math.floor(a.nx / 3.6 + .5) * 10 + math.floor(a.nz / 3.6 + .5)])
        themes[a.theme] = true
    end
    assert(themes[1] and themes[2] and themes[3])
end
do
    -- A regular surface spawn still works. Block normal searches, searches
    -- ending on the private floor and direct landings e.g. baited bird traps.
    local oldmap, tiles = TheWorld.Map, WORLD_TILES
    WORLD_TILES={YUNA_BURROW=275}
    TheWorld.Map={
        GetTileAtPoint=function(_,x,y,z) return x==5 and 275 or (x<0 and 4 or 1) end,
        GetVirtualRoomSetNameAtPoint=function(_,x,y,z)
            return x==7 and "YUNA_RABBIT_DEN_1" or x==9 and "VAULT" or nil
        end,
    }
    local outside, inside, rim = {x=0,z=0}, {x=5,z=0}, {x=7,z=0}
    local guest = {_yuna_den_exit={value=yes}, GetPosition=function() return inside end}
    local surface = {GetPosition=function() return outside end}
    local old_recipe = GetValidRecipe
    GetValidRecipe = function(name) return {placer=name=="structure" and "structure_placer" or nil} end
    local builder = {inst=guest, DoBuild=yes}
    local deployable = {CanDeploy=yes}
    require("yuna_burrow").BlockDeploying(deployable)
    require("yuna_burrow").BlockBuilding(builder)
    assert(not Map:CanDeployRecipeAtPoint(inside,nil,nil,surface))
    assert(not Map:CanDeployRecipeAtPoint(rim,nil,nil,surface))
    assert(not Map:CanDeployRecipeAtPoint(outside,nil,nil,guest))
    assert(Map:CanDeployRecipeAtPoint(outside,nil,nil,surface))
    assert(not deployable:CanDeploy(inside,nil,surface))
    assert(not deployable:CanDeploy(outside,nil,guest))
    assert(deployable:CanDeploy(outside,nil,surface))
    assert(not builder:DoBuild("structure",nil))
    assert(builder:DoBuild("tool",inside))
    builder.inst=surface
    assert(builder:DoBuild("structure",outside))
    GetValidRecipe=old_recipe

    local inside, outside = {x=5,z=3}, {x=-1,z=2}
    local rim, vault = {x=7,z=3}, {x=9,z=3}
    local calls=0
    local function land(_, pt, flag)
        calls=calls+1
        return pt, flag
    end
    local spawner={GetSpawnPoint=function(_,pt,forced)return forced or pt end,SpawnBird=land,SpawnBirdCorpse=land}
    component_hooks.birdspawner(spawner)
    assert(spawner:GetSpawnPoint(inside)==nil and spawner:GetSpawnPoint(outside, inside)==nil)
    assert(spawner:GetSpawnPoint(outside)==outside)
    assert(spawner:GetSpawnPoint(rim)==nil and spawner:GetSpawnPoint(outside,rim)==nil)
    assert(spawner:GetSpawnPoint(vault)==vault)
    assert(spawner:SpawnBird(rim,true)==nil and spawner:SpawnBirdCorpse(rim)==nil)
    assert(spawner:SpawnBird(inside,true)==nil and spawner:SpawnBirdCorpse(inside)==nil and calls==0)
    local bird, skipbait=spawner:SpawnBird(outside,true)
    assert(bird==outside and skipbait and spawner:SpawnBirdCorpse(outside)==outside and calls==2)
    local rain={StartTracking=function(_,f) return f end}
    component_hooks.frograin(rain)
    local function frog(x,y)
        local f=entity("frog")
        f.Transform.GetWorldPosition=function()return x,y,2 end
        f.sg.currentstate.name="fall"
        local tracked=rain:StartTracking(f)
        return tracked==f and not f.removed
    end
    assert(not frog(5,35) and frog(-1,35) and frog(9,35) and frog(5,0))
    local graph={name="bird",states={flyaway={onenter=noop},glide={ontimeout=function(_,v)return v end}}}
    graph_hooks.bird(graph)
    local function retry(pt, protect)
        local b=entity("crow")
        b:AddTag("bird")
        b.persists=false
        b.sg.sg=graph
        b.sg.currentstate.name="glide"
        b.Transform.GetWorldPosition=function() return pt.x,1.95,pt.z end
        b.components.inventoryitem={IsHeld=no}
        b.components.health.IsDead=no
        if protect then protect(b) end
        local val=graph.states.glide.ontimeout(b,42)
        assert(b.removed and val==nil or not b.removed and val==42)
        return not b.removed
    end
    assert(not retry(rim) and not retry(inside))
    assert(retry(vault) and retry(outside))
    assert(retry(rim,function(b)b.persists=true end))
    assert(retry(rim,function(b)b._yuna_pilot=ThePlayer end))
    assert(retry(rim,function(b)b.components.inventoryitem.IsHeld=yes end))
    assert(retry(rim,function(b)b.sg.HasStateTag=yes end))
    assert(retry(rim,function(b)b.sg.currentstate.name="trapped" end))
    assert(retry(rim,function(b)b.components.follower={leader=ThePlayer} end))
    assert(retry(rim,function(b)b.components.health.IsDead=yes end))
    TheWorld.Map, WORLD_TILES=oldmap, tiles
end
do
    -- A remote client may receive the seed after the exit itself. Redraws
    -- must not duplicate the nest or leave clickable drops behind.
    local oldprefab, oldcreate, olduint = Prefab, CreateEntity, net_uint
    local backdrop, foreground = LAYER_BACKGROUND, LAYER_WORLD_BACKGROUND
    LAYER_BACKGROUND, LAYER_WORLD_BACKGROUND = 4, 5
    local oldevents, orientation, scale, owner = TheWorld.events, ANIM_ORIENTATION, TILE_SCALE, ThePlayer
    TheWorld.events, ANIM_ORIENTATION, TILE_SCALE, ThePlayer = {}, {OnGround=1,OnGroundFixed=2}, 4, entity(pt and "wilson" or "yuna")
    local oldcamera, oldpush = TheCamera, TheWorld.PushEvent
    TheWorld.PushEvent = function(self, event)
        for fn in pairs(self.events[event] or {}) do fn(self) end
    end
    local cam = { dist=42, ctrl=true, gain=1, listeners={} }
    function cam:SetDistance(d) self.dist=d end
    function cam:GetDistance() return self.dist end
    function cam:IsControllable() return self.ctrl end
    function cam:SetControllable(b) self.ctrl=b end
    function cam:GetGains() return 4,20,self.gain end
    function cam:SetGains(_,_,g) self.gain=g end
    function cam:AddListener(k,fn) assert(not self.listeners[k]) self.listeners[k]=fn end
    function cam:RemoveListener(k) self.listeners[k]=nil end
    TheCamera=cam
    local isdedicated, master = TheNet.IsDedicated, TheWorld.ismastersim
    TheNet.IsDedicated, TheWorld.ismastersim = no, false
    if pt then
        player_postinit(ThePlayer)
    else
        ThePlayer._yuna_den_exit=net()
        require("yuna_burrow").AttachView(ThePlayer)
    end
    net_uint = function() local n=net() n:set(0) return n end
    Prefab = function(name, fn) assert(name=="yuna_burrow_exit") return fn end
    CreateEntity = function()
        local prop=create_inventory_item()
        prop.entity.AddLight=noop
        prop.Light={SetColour=noop,SetRadius=noop,SetIntensity=noop,SetFalloff=noop,EnableClientModulation=noop,
            Enable=function(self,on) self.lit=on end}
        prop.AnimState.OverrideMultColour=function(self,r,g,b,a)self.alpha=a end
        prop.AnimState.SetOrientation=function(self,n) self.orientation=n end
        prop.AnimState.SetLayer=function(self,n) self.layer=n end
        prop.AnimState.SetSortOrder=function(self,n) self.order=n end
        prop.AnimState.SetOceanBlendParams=noop
        prop.AnimState.SetBank=function(self,n) self.bank=n end
        prop.AnimState.SetBuild=function(self,n) self.build=n end
        prop.AnimState.SetMultColour=function(self,r,g,b,a) self.black=r==0 and g==0 and b==0 and a==1 end
        prop.Transform.SetScale=function(self,x,y,z) self.scale=x end
        return prop
    end
    local newexit = dofile("yuna_nekomimi/scripts/prefabs/yuna_burrow_exit.lua")
    local exit, other = newexit(), newexit()
    assert(not exit._scenery and not other._scenery and not next(cam.listeners))
    other._layoutseed:set(19825)
    other:PushEvent("yunaburrowdirty")
    exit._layoutseed:set(19825)
    exit:PushEvent("yunaburrowdirty")
    assert(not exit._scenery and not exit.Light.lit and exit.AnimState.alpha==0)
    -- An observer receives the icon state even before the exit entity.
    local tracked=entity("yuna")
    local burrow=require("yuna_burrow")
    burrow.AttachMapIcon(tracked)
    assert(tracked.MiniMapEntity.enabled)
    local function map_hidden(hidden)
        tracked._yuna_den_map_hidden:set(hidden)
        tracked:PushEvent("yunadenmapdirty")
    end
    local proxies={}
    local revealable={
        RefreshRevealSources=function() proxies.public,proxies.private=true,true end,
        StopRevealing=function() proxies.public=nil end,
        StopPrivateRevealing=function() proxies.private=nil end,
    }
    tracked.components.maprevealable=revealable
    burrow.AttachPlayer(tracked)
    revealable:RefreshRevealSources()
    assert(proxies.public and proxies.private)
    map_hidden(true)
    revealable:RefreshRevealSources()
    assert(not tracked.MiniMapEntity.enabled and not proxies.public and not proxies.private)
    revealable:RefreshRevealSources()
    assert(not proxies.public and not proxies.private)
    map_hidden(false)
    revealable:RefreshRevealSources()
    assert(tracked.MiniMapEntity.enabled and proxies.public and proxies.private)

    -- Run the local environment on this one camera only. Leave unrelated
    -- particles, vision sources and other players' view events untouched.
    local savedworld, savedemitter = TheWorld.components, TheWorld.SoundEmitter
    local savedmanager, savedmixer, savedfocal, savedsim = EmitterManager, TheMixer, TheFocalPoint, TheSim
    local awake, paused, audio, stack = {}, {}, { waves=1, rain=1 }, {}
    local function particles(name)
        local fx=entity(name)
        fx.VFXEffect={ClearAllParticles=function(_,n) assert(n==0) fx.cleared=true end}
        awake[fx]=true
        return fx
    end
    local weather={particles("rain"),particles("snow"),particles("lunarhail"),particles("pollen")}
    local trail=particles("yuna_blink_fx")
    EmitterManager={
        awakeEmitters={infiniteLifetimes=awake},
        Hibernate=function(_,fx) assert(awake[fx]) paused[fx],awake[fx]=true,nil end,
        Wake=function(_,fx) assert(paused[fx]) paused[fx],awake[fx]=nil,true end,
    }
    TheMixer={mixes={normal={levels={["set_ambience/ambience"]=.8,["set_sfx/movement"]=1}}},
        AddNewMix=function(self,k,_,_,levels) self.mixes[k]={levels=levels} end,
        PushMix=function(self,k) assert(#stack==0) table.insert(stack,k) end,
        PopMix=function(self,k) assert(table.remove(stack)==k) end}
    local emitter={
        PlaySound=function(_,_,k,v) audio[k]=v end,
        PlayingSound=function(_,k) return audio[k]~=nil end,
        KillSound=function(_,k) audio[k]=nil end,
        SetVolume=function(_,k,v) assert(audio[k]) audio[k]=v end,
    }
    local waves, light, tint, filter, nativecc = true,1
    local post_lights = {}
    TheFocalPoint={SoundEmitter=emitter,components={}}
    function TheFocalPoint:AddComponent(name)
        assert(name=="updatelooper")
        local looper={
            AddPostUpdateFn=function(_,fn) assert(not next(post_lights)) post_lights[fn]=true end,
            RemovePostUpdateFn=function(_,fn) assert(post_lights[fn]) post_lights[fn]=nil end,
        }
        self.components[name]=looper
        return looper
    end
    TheWorld.SoundEmitter=emitter
    TheSim={SetVisualAmbientColour=function(_,r,g,b)assert(r>g and g>b) light=r end}
    TheWorld.components={
        ambientsound={SetWavesEnabled=function(_,on) waves=on end},
        ambientlighting={OnUpdate=function(_,dt) assert(dt==0) light=.33 end},
    }
    local watcher={underdome=true,IsUnderRainDome=function(self)return self.underdome end}
    ThePlayer.components.raindomewatcher=watcher
    ThePlayer.StopUpdatingComponent=function(_,c) assert(c==watcher) c.paused=true end
    ThePlayer.StartUpdatingComponent=function(_,c) assert(c==watcher) c.paused=false end
    ThePlayer.components.playervision={GetCCTable=function() return nativecc end}
    ThePlayer:ListenForEvent("ccoverrides",function(_,cc)tint=cc end)
    ThePlayer:ListenForEvent("pushdsp",function(_,f)assert(not filter) filter=f end)
    ThePlayer:ListenForEvent("popdsp",function(_,f)assert(filter==f) filter=nil end)
    local function sheltered()
        assert(not waves and audio.waves==0 and audio.yuna_burrow and #stack==1)
        assert(watcher.paused and not watcher.underdome and filter.lowdsp.set_ambience==950)
        assert(TheMixer.mixes.normal.levels["set_ambience/ambience"]==.8)
        assert(TheMixer.mixes[stack[1]].levels["set_sfx/movement"]==1)
        assert(light==.28 and tint.day==tint.night and tint.dusk==tint.full_moon)
        -- The stock night light can be published after the camera update.
        light=0
        assert(next(post_lights))
        for fn in pairs(post_lights) do fn(TheFocalPoint) end
        assert(light==.28)
        assert(awake[trail] and not trail.cleared)
        for _,fx in ipairs(weather) do assert(paused[fx] and fx.cleared) end
    end
    local function restored()
        assert(waves and audio.waves==1 and audio.rain==1 and not audio.yuna_burrow and #stack==0)
        assert(not watcher.paused and not filter and light==.33 and not next(paused) and not next(post_lights))
        assert(tint==nativecc)
    end
    local remote=entity("yuna")
    remote._yuna_den_exit=net()
    require("yuna_burrow").AttachView(remote)
    remote._yuna_den_exit:set(exit)
    remote:PushEvent("yunadenviewdirty")
    assert(waves and light==1 and #stack==0 and not next(paused) and not next(post_lights))
    local function visit(target)
        ThePlayer._yuna_den_exit:set(target)
        ThePlayer:PushEvent("yunadenviewdirty")
    end
    visit(exit)
    sheltered()
    assert(audio.rain==.5 and exit._scenery[#exit._scenery].Light.lit)
    audio.rain=nil
    visit(exit)
    assert(not audio.rain)
    nativecc={night="equipment"}
    ThePlayer:PushEvent("ccoverrides",nativecc)
    visit(exit)
    assert(tint==nativecc)
    nativecc=nil
    ThePlayer:PushEvent("ccoverrides")
    audio.rain=1
    assert(exit.AnimState.alpha==1 and exit.Light.lit)
    assert(not other._scenery and not other.Light.lit and other.AnimState.alpha==0)
    assert(cam.dist==18 and cam.ctrl and cam.gain==3)
    -- Native FocalPoint:StopFocusSource resets defaults after X or losing a vessel.
    for i=1,3 do
        cam.dist,cam.ctrl,cam.gain=30,true,1
        for _,fn in pairs(cam.listeners) do fn(0) end
        assert(cam.dist==18 and cam.ctrl)
        sheltered()
        assert(audio.rain==.5)
    end
    local props = exit._scenery
    assert(props[1].AnimState.clip=="dark" and props[1].AnimState.black)
    local ground=props[2].AnimState
    local plan=require("yuna_burrow_layout").Make(19825)
    assert(ground.clip==plan.flooranim and ground.bank==plan.floorbank and ground.build==ground.bank)
    assert(ground.orientation==ANIM_ORIENTATION.OnGround and ground.layer==LAYER_BACKGROUND)
    assert(props[1].AnimState.order<ground.order)
    assert(exit.AnimState.clip=="idle" and exit.AnimState.layer>ground.layer)
    assert(exit.AnimState.bank=="rabbithole" and exit.AnimState.build=="rabbit_hole" and exit.Transform.scale==1.65)
    assert(#props>10 and #props<90)
    for i=3,#props do assert(props[i].AnimState.layer~=LAYER_BACKGROUND) end
    exit:PushEvent("yunaburrowdirty")
    assert(exit._scenery==props)
    other._molehill:set(true)
    visit(other)
    assert(other.AnimState.bank=="mole" and other.AnimState.build=="mole_build" and other.AnimState.clip=="mound_idle")
    assert(exit._scenery==nil and exit.AnimState.alpha==0 and not exit.Light.lit)
    assert(other._scenery and other.Light.lit)
    visit(nil)
    restored()
    assert(not other._scenery and cam.dist==42 and cam.ctrl and cam.gain==1 and not next(cam.listeners))
    cam.dist=16
    visit(exit)
    assert(exit._scenery and exit._scenery~=props and cam.dist==16 and cam.ctrl)
    ThePlayer:PushEvent("playerdeactivated")
    restored()
    assert(not exit._scenery and cam.dist==16 and cam.ctrl and not next(cam.listeners))
    ThePlayer:PushEvent("playeractivated")
    assert(exit._scenery)
    exit:PushEvent("onremove")
    exit:Remove()
    assert(exit._scenery==nil)
    -- A lost exit on a remote client must not leave the camera locked.
    for _,fn in pairs(cam.listeners) do fn(0) end
    restored()
    assert(not next(cam.listeners) and cam.ctrl and not ThePlayer._yuna_den_view)
    visit(other)
    ThePlayer:PushEvent("onremove")
    assert(not next(cam.listeners) and cam.ctrl and not other._scenery)
    restored()
    TheWorld.components, TheWorld.SoundEmitter = savedworld, savedemitter
    EmitterManager, TheMixer, TheFocalPoint, TheSim = savedmanager, savedmixer, savedfocal, savedsim
    TheCamera, TheWorld.PushEvent = oldcamera, oldpush
    TheWorld.events, ANIM_ORIENTATION, TILE_SCALE, ThePlayer = oldevents,orientation,scale,owner
    LAYER_BACKGROUND, LAYER_WORLD_BACKGROUND = backdrop, foreground
    for _,prop in ipairs(props) do
        assert(prop.removed and not prop.persists and prop:HasTag("NOCLICK"))
    end
    Prefab, CreateEntity, net_uint = oldprefab, oldcreate, olduint
    TheNet.IsDedicated, TheWorld.ismastersim = isdedicated, master
end
local lang=require("yuna_strings")
assert(lang.language==pick("en","pt_BR","zh"))
assert(STRINGS.CHARACTER_TITLES.yuna==pick("Yuna - The Nekomimi","Yuna - Gata Espiritual","Yuna - 猫娘"))
assert(STRINGS.CHARACTER_NAMES.yuna=="Yuna" and STRINGS.NAMES.YUNA=="Yuna")
assert(STRINGS.CHARACTER_ABOUTME.yuna==lang.about)
do
    local honey, drink, carrot, decoration = entity("honey"), entity("sweettea"), entity("carrot"), entity("decoration")
    honey:AddTag("honeyed")
    drink:AddTag("honeyed")
    decoration:AddTag("honeyed")
    honey.components.edible={foodtype="VEGGIE"}
    drink.components.edible={foodtype="VEGGIE"}
    carrot.components.edible={foodtype="VEGGIE"}
    for _,food in ipairs({honey,drink,carrot,decoration}) do hooks.any(food) end
    assert(honey:HasTag("edible_YUNA_HONEY") and drink:HasTag("edible_YUNA_HONEY"))
    assert(not carrot:HasTag("edible_YUNA_HONEY") and not decoration:HasTag("edible_YUNA_HONEY"))
    assert(honey.components.edible.foodtype=="VEGGIE")
end
print("OK: honey-tagged foods are the only non-meat diet exception")
do
    local preview = TUNING.STARTING_ITEM_IMAGE_OVERRIDE.yuna_spirit_bell
    assert(preview.atlas == "images/inventoryimages/yuna_spirit_bell.xml" and preview.image == "yuna_spirit_bell_charged.tex")
    assert(table.concat(TUNING.GAMEMODE_STARTING_ITEMS.DEFAULT.YUNA,",") ==
        "pondfish,pondfish,twigs,flint,yuna_spirit_bell")
    local player=create(nil,nil,0)
    local inv=player.components.inventory
    local equipped=inv:GetEquippedItem(EQUIPSLOTS.YUNA_SPIRIT_BELL)
    assert(equipped and equipped.components.finiteuses:GetUses()==1 and next(inv.itemslots)==nil)

    local text_widget, atlas_colors = package.loaded["widgets/text"], UICOLOURS
    local label={ SetPosition=noop,
        SetString=function(self,s) self.text=s end,
        Show=function(self) self.shown=true end,
        Hide=function(self) self.shown=false end }
    UICOLOURS={GOLD_UNIMPORTANT={}}
    package.loaded["widgets/text"]=function() return label end
    local portrait={
        currentcharacter="wilson",
        survivability_title={AddChild=function(_,child) return child end},
        SetPortrait=function(self,name) self.currentcharacter=name end,
    }
    widget_hooks["widgets/redux/characterselect"]({selectedportrait=portrait})
    assert(not label.shown)
    portrait:SetPortrait("yuna")
    assert(label.shown and label.text==pick("Mana 100  •  Stamina 100","Mana 100  •  Estamina 100","魔力 100  •  体力 100"))
    portrait:SetPortrait("wilson")
    assert(not label.shown)
    package.loaded["widgets/text"], UICOLOURS=text_widget, atlas_colors
end
print("OK: Yuna lobby resources and one charged starting Bell")
assert(STRINGS.CHARACTER_DESCRIPTIONS.yuna:find(lang.trait_catcoon,1,true))
assert(STRINGS.CHARACTER_DESCRIPTIONS.yuna:match("^[^\n]+") ==
    pick("*Starts with her Spirit Bell", "*Começa com Guizo Espiritual", "*开局自带灵铃"))
assert(STRINGS.CHARACTER_ABOUTME.yuna:find(
    pick("charged Spirit Bell", "Guizo Espiritual carregado", "已充能的灵铃"), 1, true))
assert(select(2,STRINGS.CHARACTER_DESCRIPTIONS.yuna:gsub("\n",""))==5)
assert(env.description:find(pick("tame one companion", "Domestique um companheiro", "驯服一只伙伴"),1,true))
assert(STRINGS.CHARACTERS.YUNA.DESCRIBE.FISH==lang.inspect_fish)
assert(STRINGS.CHARACTERS.YUNA.DESCRIBE.AXE==pick("generic axe","machado","一把斧头。"))
assert(STRINGS.CHARACTERS.YUNA.DESCRIBE.BAT.GENERIC==pick("generic bat","Ai! Que susto!","generic bat"))
assert(STRINGS.CHARACTERS.YUNA.DESCRIBE.BAT.ACID=="acid bat")
assert(STRINGS.CHARACTERS.GENERIC.DESCRIBE.BAT.GENERIC=="generic bat")
assert(STRINGS.CHARACTERS.YUNA.ANNOUNCE_EAT.INVALID=="generic refusal")
assert(STRINGS.CHARACTERS.GENERIC.DESCRIBE.FISH=="generic fish")
assert(STRINGS.CHARACTERS.YUNA.ANNOUNCE_EAT~=STRINGS.CHARACTERS.GENERIC.ANNOUNCE_EAT)
assert(STRINGS.CHARACTERS.YUNA.DESCRIBE.YUNA_SPIRIT_BELL==lang.bell_yuna)
assert(lang.actions.howl==pick("Howl","Uivo","嚎叫"))
assert(lang.float_hint:format("X"):find("X",1,true))
assert(hooks.skeleton_player==Bell.HookSkeleton and hooks.shallow_grave_player==Bell.HookSkeleton)
assert(rpc.meditate==Skills.ToggleMeditate and rpc.possess==Spirit.Possess)
local bell_slot=EQUIPSLOTS.YUNA_SPIRIT_BELL
assert(ThePlayer.components.inventory:GetEquippedItem(bell_slot)==inv_bell(ThePlayer))
assert(inv_bell(ThePlayer).components.equippable.restrictedtag=="yuna")
local function add_slot(self,slot,atlas,image)
    self.added, self.atlas, self.image = slot, atlas, image
end
local y_bar={owner=ThePlayer,AddEquipSlot=add_slot}
local w_bar={owner=entity("wilson"),AddEquipSlot=add_slot}
widget_hooks["widgets/inventorybar"](y_bar)
widget_hooks["widgets/inventorybar"](w_bar)
assert(y_bar.added==bell_slot and w_bar.added==nil)
assert(y_bar.atlas=="images/yuna_bell_slot.xml" and y_bar.image=="yuna_bell_slot.tex")
do
    local y=create()
    local hat=entity("strawhat")
    local slots=y.components.inventory.equipslots
    local sg=y.sg
    local torso, bent
    y.AnimState.OverrideSymbol=function(_,symbol,build,value)
        if symbol=="torso" then torso=value end
        if symbol=="yuna_feral_torso" then bent=value end
    end
    y.AnimState.ClearOverrideSymbol=function(_,symbol)
        if symbol=="torso" then torso=nil end
        if symbol=="yuna_feral_torso" then bent=nil end
    end
    slots[EQUIPSLOTS.HEAD]=hat
    y:PushEvent("equip",{eslot=EQUIPSLOTS.HEAD,item=hat})
    Skills.ToggleHood(y)
    assert(not y._yuna_hood_up and sg.currentstate.name=="idle" and torso==nil)

    slots[EQUIPSLOTS.HEAD]=nil
    y:PushEvent("unequip",{eslot=EQUIPSLOTS.HEAD,item=hat})
    Skills.ToggleHood(y)
    assert(sg.currentstate.name=="yuna_adjust_hood")
    sg.HasStateTag=function(self,tag)
        return tag=="yuna_adjusting_hood" and self.currentstate.name=="yuna_adjust_hood"
    end
    slots[EQUIPSLOTS.HEAD]=hat
    y:PushEvent("equip",{eslot=EQUIPSLOTS.HEAD,item=hat})
    assert(sg.currentstate.name=="idle" and not y._yuna_hood_up and torso==nil)

    y:SetYunaHood(true,true)
    Skills.ToggleHood(y)
    assert(y._yuna_hood_up and torso==nil and y.components.moisture.waterproofnessmodifiers.v==nil)
    slots[EQUIPSLOTS.HEAD]=nil
    y:PushEvent("unequip",{eslot=EQUIPSLOTS.HEAD,item=hat})
    assert(torso=="yuna_hood_torso" and y.components.moisture.waterproofnessmodifiers.v==0.70)
    assert(bent=="yuna_hood_feral_torso")
    y:SetYunaHood(false,true)
    assert(bent==nil and torso==nil)
end
spend_charge(ThePlayer)
inputs[KEY_V]()
assert(sent==1 and ThePlayer._yuna_meditating and not ThePlayer._yuna_ritual)
now=now+0.3
shift=true
inputs[KEY_V]()
assert(sent==2 and ThePlayer._yuna_ritual)
ThePlayer._yuna_ritual.fn(ThePlayer)
assert(charged(ThePlayer))
print("OK: default options, server hooks, normal V, Shift+V")
local function widget()
    return {SetString=function(self,str)self.str=str end, SetPosition=noop,SetColour=noop,SetClickable=noop,
        SetScale=noop,MoveToBack=noop,SetMultColour=noop,
        Show=function(w)w.visible=true end,Hide=function(w)w.visible=false end,
        SetPercent=function(w,anim,fraction)w.fraction=fraction end,
        GetAnimState=function(self)return self end, SetBank=noop, SetBuild=noop, PlayAnimation=noop,AnimateWhilePaused=noop,
        AddChild=function(self,child) return child end}
end
package.loaded["widgets/badge"]={SetPercent=noop,_ctor=function(self,_,owner)
    self.owner=owner
    self.num=widget()
    self.underNumber=widget()
    self.inst=owner
end}
package.loaded["widgets/uianim"]=widget
package.loaded["widgets/image"]=widget
package.loaded["widgets/text"]=widget
function Class(base,ctor)
    local t={ctor=ctor}
    return t
end
TheNet.IsServerPaused=no
do
    local original_vector=Vector3
    local methods={}
    local meta={__index=methods,__add=function(a,b) return Vector3(a.x+b.x,a.y+b.y,a.z+b.z) end}
    function methods:Get() return self.x,self.y,self.z end
    Vector3=function(x,y,z) return setmetatable({x=x,y=y,z=z},meta) end

    local names={"widgets/yuna_mana_badge","widgets/yuna_stamina_badge","widgets/yuna_animal_health_badge","widgets/yuna_catcoon_health_badge"}
    local originals={}
    local function badge(x,y)
        local visual=widget()
        visual.pos=Vector3(x or 0,y or 0,0)
        visual.AttachFrozenMeters=noop
        visual.SetHUDHidden=noop
        function visual:GetPosition() return self.pos end
        function visual:SetPosition(px,py,pz)
            self.pos=type(px)=="table" and px or Vector3(px,py,pz)
        end
        return visual
    end
    for _,name in ipairs(names) do
        originals[name]=package.loaded[name]
        package.loaded[name]=function() return badge() end
    end

    local function check(stomach_x,stomach_y,brain_y,heart_x,expected_x,num_y,spacing)
        local p=entity("yuna")
        p:AddTag("yuna")
        p._yuna_catcoon_hp = net()
        p._yuna_catcoon_maxhp = net()
        local delayed
        p.DoTaskInTime=function(_,seconds,fn)
            assert(seconds==0 or seconds==.5)
            if seconds==.5 then delayed=fn else fn() end
        end
        local displays=widget()
        displays.inst,displays.owner=p,p
        displays.stomach=badge(stomach_x,stomach_y)
        displays.brain=badge(0,brain_y)
        displays.heart=badge(heart_x,stomach_y)
        displays.boatmeter=badge(-80,-40)
        widget_hooks["widgets/statusdisplays"](displays)
        displays.yuna_mana.num=badge(2,num_y)
        displays.yuna_catcoon_health.SetHUDHidden=function(self,h) self.hidden=h end
        displays.yuna_catcoon_orders=badge(0,0)
        delayed()
        assert(displays.yuna_mana.pos.x==expected_x and displays.yuna_mana.pos.y==stomach_y)
        assert(displays.yuna_stamina.pos.x==expected_x and displays.yuna_stamina.pos.y==stomach_y-spacing)
        assert(displays.yuna_catcoon_health.pos.x==expected_x and displays.yuna_catcoon_health.pos.y==stomach_y-spacing*2)
        assert(displays.yuna_catcoon_orders.pos.x==expected_x+26 and displays.yuna_catcoon_orders.pos.y==displays.yuna_catcoon_health.pos.y-(num_y < -20 and 74 or 58))
        -- Combined Status 1.9.8 scales badges to .9 and puts numbers at -40.5.
        -- Keep the number plate clear of the next badge, including its rim.
        if stomach_x == -40 then
            p:PushEvent("got_on_platform",{components={healthsyncer={}}})
            assert(displays.yuna_stamina.pos.x==-154)
            assert(displays.yuna_catcoon_health.pos.x==expected_x)
            p:PushEvent("got_off_platform")
            assert(displays.yuna_stamina.pos.x==expected_x)
        end
        if num_y == -40.5 then
            local plate_bottom = displays.yuna_mana.pos.y - (40.5 + 14) * .9
            local stamina_top = displays.yuna_stamina.pos.y + 32 * .9
            assert(plate_bottom - stamina_top >= 8, "mana number overlaps stamina")
            local stamina_plate_bottom = displays.yuna_stamina.pos.y - (40.5 + 14) * .9
            local cat_top = displays.yuna_catcoon_health.pos.y + 32 * .9
            assert(stamina_plate_bottom - cat_top >= 8, "stamina number overlaps catcoon health")
        end
    end
    check(-62,35,35,62,-124,-40.5,96)
    check(-62,35,10,62,-186,-40.5,96)
    check(-62,35,35,62,-124,0,74)
    check(-40,20,-40,40,-120,0,74)
    check(40,20,-40,-40,120,0,74)
    for _,name in ipairs(names) do package.loaded[name]=originals[name] end
    Vector3=original_vector
end
print("OK: Yuna status badges clear the native and Combined Status rows")
local Badge=require "widgets/yuna_mana_badge"
local hud=setmetatable(widget(),{__index=Badge})
hud.StartUpdating=noop
hud:ctor(ThePlayer)
do
    local stat={Max=function()return 150 end}
    ThePlayer.replica={health=stat,hunger=stat,sanity=stat}
    hud:AttachFrozenMeters({underNumber=widget()},{underNumber=widget()},{underNumber=widget()})
end
assert(hud.exhaustion.str=="")
spend_charge(ThePlayer)
ThePlayer._yuna_exhaustion:set(300)
hud:OnUpdate(.03)
assert(hud.exhaustion.str==pick("Exhaustion\n5:00","Exaustão\n5:00","虚弱\n5:00"))
near(hud.frozen_health.fraction,.1)
near(hud.frozen_hunger.fraction,.3)
near(hud.frozen_sanity.fraction,.2)
assert(hud.frozen_hunger.visible)
ThePlayer._yuna_exhaustion:set(0)
hud:OnUpdate(.03)
assert(hud.exhaustion.str=="")
assert(not hud.frozen_health.visible and not hud.frozen_sanity.visible and not hud.frozen_hunger.visible)
print("OK: local HUD refresh and three exhaustion overlays without a net dirty event")

do
    local strings = require("yuna_strings")
    assert(strings.fetch_trust == pick("You brought it back! Another throw?", "Você trouxe de volta! Quer mais uma?", "你叼回来啦！还要再扔一次吗？"))
    assert(strings.bond_sorry == pick("Oh, whiskers! I'm sorry, little one.", "Ai, miau Deus! Desculpa, pequenino.", "哎呀喵！对不起，小家伙。"))
    assert(strings.spirit_rehoused == pick("Your spirit has a home again. I'll wait for you.",
        "Seu espírito agora tem um lar. Vou esperar por você.", "你的灵魂又有家了，我会在这里等你。"))

    local old_image = package.loaded["widgets/image"]
    package.loaded["widgets/image"] = function(atlas, image)
        local icon = widget()
        icon.atlas, icon.image = atlas, image
        return icon
    end
    local stamina_badge = require("widgets/yuna_stamina_badge")
    local stamina = setmetatable(widget(), { __index = stamina_badge })
    stamina.StartUpdating = noop
    local owner = create()
    owner._yuna_stamina:set(910)
    owner._yuna_stamina_rate:set(4)
    stamina:ctor(owner)

    assert(stamina.stamina_icon.atlas == "images/yuna_stamina_icon.xml")
    assert(stamina.stamina_icon.image == "yuna_stamina_icon.tex")
    assert(stamina.num.str == "91" and stamina.arrowdir == "arrow_loop_decrease_most")
    owner._yuna_stamina_rate:set(1)
    stamina:RefreshStamina()
    assert(stamina.arrowdir == "arrow_loop_increase")

    package.loaded["widgets/image"] = old_image
    package.loaded["widgets/yuna_stamina_badge"] = nil
end
print("OK: stamina lightning icon, rate arrows and reviewed Catcoon dialogue")


-- Validate the recipe and the inventory requirements through the normal controls.
local recipe=assert(bell_recipe)
assert(STRINGS.NAMES.YUNA_SPIRIT_BELL==pick("Spirit Bell","Guizo Espiritual","灵铃"))
local cost={}
for _,ingredient in ipairs(recipe.ingredients) do cost[ingredient.type]=ingredient.amount end
assert(#recipe.ingredients==3 and cost.goldnugget==2 and cost.silk==1 and cost.nightmarefuel==1)

local missing=create({yuna_bell_item=true,yuna_exhaustion=137,yuna_mana=75})
ThePlayer=missing
local speech
missing.components.talker={Say=function(_,txt)
    speech=txt
    local state=missing.sg.currentstate
    if state.name~="yuna_meditate" then return end
    for _,event in ipairs(state.events) do
        if event.name=="ontalk" and event.fn(missing,{noanim=false}) then return end
    end
    -- SGwilson falls back to its talk animation for idle states.
    missing.sg:GoToState("talk")
end}
assert(recipe:getlimitedrecipecount(missing)==1 and recipe:canbuild(missing))
Skills.ToggleMeditate(missing,true)
assert(speech==pick("I need my Spirit Bell equipped.","Preciso estar com o Guizo Espiritual equipado.","我得先装备灵铃。"))
assert(not missing._yuna_meditating and not missing._yuna_ritual and missing:GetYunaMana()==75)

local ground=make_bell()
assert(ground.components.finiteuses:GetUses()==0)
assert(ground.components.inventoryitem.keepondeath and ground.components.inventoryitem.canonlygoinpocket)
assert(ground.AnimState.clip=="idle")
assert(ground.components.inventoryitem.imagename=="yuna_spirit_bell")
missing.components.inventory:GiveItem(ground)
assert(not recipe:canbuild(missing) and recipe:getlimitedrecipecount(missing)==0)
Bell.Tick(missing)
TheWorld.ismastersim=false
assert(recipe:getlimitedrecipecount(missing)==0 and not recipe:canbuild(missing))
TheWorld.ismastersim=true
-- A bell sitting only in pockets cannot be charged until equipped in its dedicated slot.
Skills.ToggleMeditate(missing,true)
assert(speech==pick("I need my Spirit Bell equipped.","Preciso estar com o Guizo Espiritual equipado.","我得先装备灵铃。"))
assert(not missing._yuna_meditating and not missing._yuna_ritual and missing:GetYunaMana()==75)
missing.components.inventory.itemslots[1]=nil
missing.components.inventory.equipslots[EQUIPSLOTS.YUNA_SPIRIT_BELL]=ground
Bell.Tick(missing)
Skills.ToggleMeditate(missing,true)
assert(missing._yuna_ritual and speech==pick("Charging my bell...","Carregando o guizo...","正在给灵铃充能……"))
-- Unequipping the bell before the ritual ends spends neither mana nor ingredients.
missing.components.inventory.equipslots[EQUIPSLOTS.YUNA_SPIRIT_BELL]=nil
missing._yuna_ritual.fn(missing)
assert(ground.components.finiteuses:GetUses()==0 and missing:GetYunaMana()==75)
assert(missing.components.inventory.fuel==1)

missing.components.inventory.equipslots[EQUIPSLOTS.YUNA_SPIRIT_BELL]=ground
Skills.ToggleMeditate(missing,true)
missing._yuna_ritual.fn(missing)
assert(charged(missing) and ground.AnimState.clip=="charged")
assert(ground.components.inventoryitem.imagename=="yuna_spirit_bell_charged")
assert(missing:GetYunaMana()==25 and missing.components.inventory.fuel==0)
assert(missing._yuna_exhaustion:value()==137 and Bell.Status(missing)=="charged")
local stranger=entity("wilson")
stranger:AddTag("yuna")
assert(recipe:getlimitedrecipecount(stranger)==0 and not recipe:canbuild(stranger) and not Bell.CanCharge(stranger))

local saved={}
missing:OnSave(saved)
assert(saved.yuna_bell_item and saved.yuna_bell==nil)
local loaded=create(saved,false,1)
local loaded_bell=loaded.components.inventory.itemslots[1]
loaded.components.inventory.itemslots[1]=nil
loaded.components.inventory.equipslots[EQUIPSLOTS.YUNA_SPIRIT_BELL]=loaded_bell
Bell.Tick(loaded)
local b=die(loaded)
assert(Bell.TryReturn(loaded,b))
confirm(loaded)
assert(not charged(loaded) and inv_bell(loaded)~=nil and inv_bell(loaded):IsValid())
assert(loaded.components.health.currenthealth==1 and loaded._yuna_exhaustion:value()==137)

-- A real dropped bell cannot pass a resurrection check even before the HUD refresh.
local dropped=create({yuna_bell=true})
local bones=die(dropped)
local dropped_product=inv_bell(dropped)
dropped.components.inventory.equipslots[bell_slot]=nil
assert(Bell.TryReturn(dropped,bones) and dropped._yuna_return.emergency)
confirm(dropped)
assert(dropped._yuna_exhaustion:value()==300 and dropped_product.components.finiteuses:GetUses()==1)
local empty_save={}
dropped:OnSave(empty_save)
local reload_missing=create(empty_save)
assert(inv_bell(reload_missing)==nil and reload_missing._yuna_exhaustion:value()==300)
assert(ground.components.equippable.equipslot==bell_slot)
print("OK: equipped and pocket bells, speech preserves meditation, exclusive HUD, migration and retention")

-- Night vision is decided by the server and follows the feral stance.
local function make_vision_player()
    local p=create()
    local effect={on=false,pushes=0,pops=0,ghost=false}
    function effect:HasGhostVision() return self.ghost end
    function effect:PushForcedNightVision(source)
        assert(source=="yuna_feline_vision")
        self.on=true
        self.pushes=self.pushes+1
    end
    function effect:PopForcedNightVision(source)
        assert(source=="yuna_feline_vision")
        self.on=false
        self.pops=self.pops+1
    end
    p.components.playervision=effect
    return p,effect
end

local function night_run_state(p,name)
    p.sg.currentstate={name=name}
    p:PushEvent("newstate",{statename=name})
end

local function vision_world_change(p,key,value)
    TheWorld.state[key]=value
    assert(p.watched[key],key.." watcher missing")
    for _,fn in ipairs(p.watched[key]) do fn(p,value) end
end

local original=TheWorld
TheWorld={ismastersim=true,state={phase="day",moonphase="new"},HasTag=no}
local p,v=make_vision_player()
p:SetYunaQuadruped(true,false)
night_run_state(p,"yuna_feral_run")
assert(not v.on)
vision_world_change(p,"phase","dusk")
assert(not v.on)
vision_world_change(p,"phase","night")
assert(v.on and p._yuna_night_vision:value() and v.pushes==1)
do
    local guest,effect=make_vision_player()
    guest._yuna_den_exit:set({})
    guest:PushEvent("yunadenviewdirty")
    guest:SetYunaQuadruped(true,false)
    assert(not effect.on and not guest._yuna_night_vision:value())
    guest:SetYunaQuadruped(false,false)
    assert(not effect.on and effect.pushes==0)
    guest:SetYunaQuadruped(true,false)
    guest._yuna_den_exit:set(nil)
    guest:PushEvent("yunadenviewdirty")
    assert(effect.on and guest._yuna_night_vision:value())
end
night_run_state(p,"yuna_feral_run")
assert(v.pushes==1)
night_run_state(p,"run_stop")
assert(v.on and p._yuna_night_vision:value())
night_run_state(p,"idle")
assert(v.on and v.pushes==1)
night_run_state(p,"attack")
assert(v.on and v.pushes==1)
night_run_state(p,"yuna_feral_run")
vision_world_change(p,"moonphase","full")
assert(not v.on)
vision_world_change(p,"moonphase","new")
assert(v.on)
vision_world_change(p,"phase","day")
assert(not v.on)
vision_world_change(p,"phase","night")
assert(v.on)
p:SetYunaQuadruped(false,false)
night_run_state(p,"run")
assert(not v.on)
p:SetYunaQuadruped(true,false)
night_run_state(p,"yuna_feral_run")
assert(v.on)
v.ghost=true
p:PushEvent("ghostvision")
assert(not v.on)
v.ghost=false
p:PushEvent("ghostvision")
assert(v.on)
TUNING.YUNA_NIGHT_VISION_MODE="off"
p:PushEvent("playeractivated")
assert(not v.on)
TUNING.YUNA_NIGHT_VISION_MODE="quad"

-- The client can render the server decision without a local stategraph.
TheWorld.ismastersim=false
p.sg=nil
p._yuna_night_vision:set(true)
p:PushEvent("yuna_nightvisiondirty")
assert(v.on)
p._yuna_night_vision:set(false)
p:PushEvent("yuna_nightvisiondirty")
assert(not v.on)

TheWorld={ismastersim=true,state={phase="night",cavephase="day",moonphase="full"},
    HasTag=function(_,tag) return tag=="cave" end}
local c,cv=make_vision_player()
c:SetYunaQuadruped(true,false)
night_run_state(c,"yuna_feral_run")
assert(not cv.on)
vision_world_change(c,"cavephase","dusk")
assert(not cv.on)
vision_world_change(c,"cavephase","night")
assert(cv.on)
vision_world_change(c,"cavephase","day")
assert(not cv.on)
TheWorld=original
print("OK: vision in feral stance at night, idle and combat, dawn, ghost, full moon, cave clock, disabled setting and client state")

TheWorld={ismastersim=true,state={phase="night",moonphase="new"},HasTag=no}
local y,eyes=make_vision_player()
local damage_taken=y.components.combat.externaldamagetakenmultipliers
assert(damage_taken.v==nil)
y:SetYunaQuadruped(true,false)
near(damage_taken.v,1.15)
assert(eyes.on)
tick(y,5)
near(y:GetYunaStamina(),98)
assert(y._yuna_stamina_rate:value()==2)
near(y.components.hunger.burnratemodifiers.v,1.15)
y.sg.HasStateTag=function(_,tag)return tag=="attack" end
tick(y,5)
near(y:GetYunaStamina(),94.5)
assert(y._yuna_stamina_rate:value()==3)
near(y.components.hunger.burnratemodifiers.v,1.15)
y.sg.HasStateTag=function(_,tag)return tag=="moving" end
tick(y,5)
near(y:GetYunaStamina(),89)
assert(y._yuna_stamina_rate:value()==4)
near(y.components.hunger.burnratemodifiers.v,2)
y.sg.HasStateTag=no
y.sg.currentstate.name="idle"
tick(y,1)
near(y.components.hunger.burnratemodifiers.v,1.15)
y.sg.currentstate.name="yuna_feral_run"
tick(y,1)
near(y.components.hunger.burnratemodifiers.v,2)
y:SetYunaStamina(.1)
tick(y,1)
assert(y:GetYunaStamina()==0 and not eyes.on and not y:HasTag("yuna_quadruped"))
assert(damage_taken.v==nil and y.components.combat.externaldamagemultipliers.v==nil)
assert(y.components.hunger.burnratemodifiers.v==nil)
y.sg.currentstate.name="idle"
tick(y,1)
near(y:GetYunaStamina(),1.5)
TheWorld=original
print("OK: +15% combat damage taken only in feral stance, stamina drain while stationary and complete undo when depleted")

do
    local yuna = create()
    local combat, inventory = yuna.components.combat, yuna.components.inventory
    near(combat.attackrange, 2)
    near(combat.hitrange, 2)
    yuna:SetYunaQuadruped(true)
    near(combat.attackrange, 3)
    near(combat.hitrange, 3)
    local spear = entity("spear")
    inventory.equipslots[EQUIPSLOTS.HANDS] = spear
    yuna:PushEvent("equip", { eslot = EQUIPSLOTS.HANDS })
    assert(yuna:HasTag("yuna_quadruped"))
    assert(inventory.equipslots[EQUIPSLOTS.HANDS] == spear)
    near(combat.attackrange, 2)
    near(combat.hitrange, 2)
    assert(combat.damage ~= 27.2)
    inventory.equipslots[EQUIPSLOTS.HANDS] = nil
    yuna:PushEvent("unequip", { eslot = EQUIPSLOTS.HANDS })
    assert(yuna:HasTag("yuna_quadruped"))
    near(combat.attackrange, 3)
    near(combat.damage, 27.2)
    yuna:SetYunaQuadruped(false)
    near(combat.attackrange, 2)
    near(combat.hitrange, 2)
    inventory.equipslots[EQUIPSLOTS.HANDS] = spear
    yuna:SetYunaQuadruped(true)
    assert(yuna:HasTag("yuna_quadruped") and inventory.equipslots[EQUIPSLOTS.HANDS] == spear)
    near(combat.attackrange, 2)
    assert(combat.damage ~= 27.2)
    local prey = entity("hound")
    prey.components.health = { currenthealth = 100, IsDead = function(h) return h.currenthealth <= 0 end,
        DoDelta = function(h, d) h.currenthealth = h.currenthealth + d end }
    for _ = 1, 3 do
        yuna:PushEvent("onhitother", { target = prey, damage = 34, from_doattack = true })
    end
    assert(prey.components.health.currenthealth == 100 and not prey._yuna_bleed_task)
end
print("OK: feral stance keeps held items, skips claws and bleed with a weapon, and restores claw reach when empty-handed")

do
    local yuna = create()
    assert(not yuna:HasTag("monster"))
    yuna:SetYunaStamina(0)
    yuna:SetYunaQuadruped(true)
    assert(not yuna:HasTag("monster") and not yuna:HasTag("yuna_quadruped"))
    yuna:SetYunaStamina(TUNING.YUNA_MAX_STAMINA)
    yuna:SetYunaQuadruped(true)
    assert(not yuna:HasTag("monster") and yuna:HasTag("yuna_quadruped"))
    yuna:PushEvent("mounted")
    assert(not yuna:HasTag("monster") and not yuna:HasTag("yuna_quadruped"))

    yuna:AddTag("monster")
    yuna:SetYunaQuadruped(true)
    yuna:SetYunaQuadruped(false)
    assert(yuna:HasTag("monster"), "leaving feral stance preserves an existing monster tag")

    local loaded = create({yuna_quad_up=true, yuna_stamina=100})
    assert(not loaded:HasTag("monster") and loaded:HasTag("yuna_quadruped"))
    loaded:PushEvent("death")
    assert(not loaded:HasTag("monster") and not loaded:HasTag("yuna_quadruped"))
end
print("OK: feral stance does not grant the monster tag, including when loading a save")

-- Drive the same possession and attack RPCs with entities that change positions.
local function place(ent,x,z)
    ent.worldx,ent.worldz=x,z
    ent.Transform.GetWorldPosition=function() return ent.worldx,0,ent.worldz end
    ent.Transform.SetRotation=function(_,angle) ent.rotation=angle end
    ent.GetDistanceSqToInst=function(self,other)
        local ox,_,oz=other.Transform:GetWorldPosition()
        return (self.worldx-ox)^2+(self.worldz-oz)^2
    end
    ent.GetAngleToPoint=function(self,tx,_,tz)
        return math.deg(math.atan2(self.worldz-tz,tx-self.worldx))%360
    end
    ent.Physics.SetMotorVel=function(self,vx)self.motor=vx end
end

local function mover(ent)
    local l=ent.components.locomotor
    l.Stop=function(self)self.dest=nil end
    l.GoToEntity=function(self,target)self.dest=target end
    l.RunInDirection=function(self,angle)self.angle=angle end
    return l
end

local function fighting_animal(x,z)
    local a=animal(100,100)
    place(a,x,z)
    mover(a)
    a.sg.IsListeningForEvent=function(_,name)return name=="doattack" end
    a.FacePoint=noop
    a.components.combat={
        hits=0,next_hit=0,targetfn=nil,
        GetCooldown=function(self)return math.max(0,self.next_hit-now) end, GetAttackRange=function()return 2 end,
        CalcAttackRangeSq=function()return 4 end,
        CanTarget=yes,
        SetTarget=function(self,target)self.target=target end,
        CanAttack=function(self,target)return now>=self.next_hit end,
        TryAttack=function(self,target)
            self.hits=self.hits+1
            self.last=target
            self.next_hit=now+.25
            return true
        end,
        DropTarget=function(self)self.target=nil end,
    }
    return a
end

local found={}
TheSim={FindEntities=function(_,x,_,z,r,tags)
    local hits={}
    for _,ent in ipairs(found) do
        if ent:IsValid() and (tags==nil or ent:HasAnyTag(tags)) and (ent.worldx-x)^2+(ent.worldz-z)^2<=r*r then
            table.insert(hits,ent)
        end
    end
    return hits
end}
do
    local pilot=create()
    place(pilot,0,0)
    local host=fighting_animal(1,0)
    local shadow=fighting_animal(2,0)
    shadow:AddTag("shadowcreature")
    local combat, enemy=host.components.combat,shadow.components.combat
    enemy.inst=shadow
    enemy.ShouldAggro,enemy.CanHitTarget=yes,yes
    enemy.SetLastTarget=function(self,target) self.lasttargetGUID=target and target.GUID end
    combat.ShouldAggro,combat.CanHitTarget=yes,yes
    combat.SetLastTarget=enemy.SetLastTarget
    component_hooks.combat(enemy)
    pilot.sg:GoToState("yuna_projection")
    local trip=pilot._projection
    place(trip.vessel,0,0)
    Spirit.Possess(pilot,trip.seq,host)
    assert(trip.animal==host and enemy:ShouldAggro(host))
    combat.target,enemy.target=shadow,host
    combat.lasttargetGUID,enemy.lasttargetGUID=shadow.GUID,host.GUID
    shadow.brain={mytarget=host,_harasstarget=host,SetTarget=function(self,target)self.mytarget=target end}
    shadow.sg.statemem={target=host}
    shadow.sg.currentstate.name="attack"
    shadow.sg.HasStateTag=function(_,tag)return tag=="attack" end
    shadow.sg.GoToState=function(self,name) self.currentstate.name=name end
    Spirit.Return(pilot,false)
    assert(not combat.target and not enemy.target and not combat.lasttargetGUID and not enemy.lasttargetGUID)
    assert(not shadow.brain.mytarget and not shadow.brain._harasstarget and shadow.sg.currentstate.name=="idle")
    assert(not enemy:ShouldAggro(host) and not enemy:CanHitTarget(host))
    assert(not combat:ShouldAggro(shadow) and not combat:CanHitTarget(shadow))
    assert(enemy:ShouldAggro(pilot) and combat:ShouldAggro(fighting_animal(2,0)))
    pilot.sg:GoToState("yuna_projection")
    trip=pilot._projection
    place(trip.vessel,0,0)
    now=now+.2
    Spirit.Possess(pilot,trip.seq,host)
    assert(trip.animal==host and enemy:ShouldAggro(host) and combat:CanHitTarget(shadow))
    Spirit.Return(pilot,false)
end

local yuna_click=create()
place(yuna_click,0,0)
yuna_click.sg:GoToState("yuna_projection")
local session=yuna_click._projection
local projection=session.vessel
place(projection,0,0)
local runner=fighting_animal(18,0)
local nearer=fighting_animal(3,0)
found={nearer,runner}
Spirit.Possess(yuna_click,session.seq,runner,3,0)
assert(session.approach_target==runner and session.animal==nil)
session.task.fn(yuna_click)
assert(projection.Physics.motor==7 and projection.rotation==0)
-- The selected animal can move and remain selected.
place(runner,18,7)
place(projection,10,0)
now=now+.2
Spirit.Drive(yuna_click,session.seq,-1)
session.task.fn(yuna_click)
assert(projection.rotation~=0 and session.approach_target==runner)
Spirit.Drive(yuna_click,session.seq,90)
assert(session.approach_target==nil and yuna_click._yuna_spirit_target:value()==nil)
local boss=fighting_animal(2,0)
boss:AddTag("epic")
Spirit.Possess(yuna_click,session.seq,boss,3,0)
assert(session.animal==nil and session.approach_target==nil)
now=now+.2
Spirit.Possess(yuna_click,session.seq,nil,nil,nil,true)
assert(session.approach_target==nearer)
place(projection,0,0)
session.task.fn(yuna_click)
assert(session.animal==nearer and projection.removed)
assert(yuna_click._yuna_spirit_target:value()==nil)

-- A click follows the same target and attacks again once the native cooldown ends.
local target=fighting_animal(17,0)
local distraction=fighting_animal(5,0)
found={target,distraction}
Spirit.Drive(yuna_click,session.seq,-1,false,target,false)
session.task.fn(yuna_click)
assert(nearer.components.locomotor.dest==target and session.clicked_attack==target)
place(nearer,16,0)
now=now+.2
Spirit.Drive(yuna_click,session.seq,-1)
session.task.fn(yuna_click)
local combat=nearer.components.combat
assert(combat.hits==1 and combat.last==target and nearer.components.locomotor.dest==nil)
now=now+.2
Spirit.Drive(yuna_click,session.seq,-1)
session.task.fn(yuna_click)
assert(combat.hits==1)
now=now+.2
Spirit.Drive(yuna_click,session.seq,-1)
session.task.fn(yuna_click)
assert(combat.hits==2 and combat.last==target)
hurt(target,0)
session.task.fn(yuna_click)
assert(combat.hits==2 and session.clicked_attack==nil and session.target==nil)
place(distraction,17,0)
Spirit.Drive(yuna_click,session.seq,-1,false,distraction)
Spirit.Drive(yuna_click,session.seq,180)
session.task.fn(yuna_click)
assert(combat.hits==2 and nearer.components.locomotor.angle==180)
Spirit.Return(yuna_click,false)

local ghost_click=create({yuna_bell_item=true},true)
place(ghost_click,0,0)
local ghost_loco=mover(ghost_click)
local nearby=fighting_animal(15,0)
Spirit.Possess(ghost_click,0,nearby)
assert(ghost_loco.dest==nearby and ghost_click._projection==nil)
Spirit.Drive(ghost_click,0,90)
assert(ghost_loco.dest==nil and ghost_click._yuna_ghost_approach==nil)
now=now+0.2
Spirit.Possess(ghost_click,0,nearby)
place(ghost_click,12,0)
ghost_click._yuna_ghost_approach.fn(ghost_click)
assert(ghost_click._projection.animal==nearby and ghost_click._projection.ghost_mode)
assert(ghost_click._yuna_spirit_target:value()==nil)
print("OK: selected animal moves, Space chooses nearest, WASD cancels, ghost approaches, explicit attack chases and keeps its target through cooldown")

-- The native mole restarts walk_pre each time it receives a moving locomote event.
local burrower=animal(35,35)
burrower.prefab="mole"
burrower:AddTag("mole")
place(burrower,2,0)
burrower.isunder=true
local state,starts,turns,stops="idle",0,0,0
local locomotor=burrower.components.locomotor
burrower.sg.sg.name="mole"
function burrower.sg:HasStateTag(tag)
    return tag=="idle" and state=="idle"
        or tag=="moving" and (state=="walk_pre" or state=="walk")
        or tag=="canrotate"
        or tag=="busy" and (state=="enter" or state=="exit")
end
function burrower.sg:GoToState(name)
    state=name
    self.currentstate.name=name
end
function locomotor:WantsToMoveForward()return self.wants end
function locomotor:WalkInDirection(angle,run)
    assert(run==false)
    starts=starts+1
    self.wants=true
    self.direction=angle
    burrower.sg:GoToState("walk_pre")
end
function locomotor:SetMoveDir(angle)
    turns=turns+1
    self.direction=angle
end
function locomotor:RunInDirection()
    error("Mole must use the native walk, not repeated run commands")
end
function locomotor:Stop()
    stops=stops+1
    self.wants=false
    if state=="walk" or state=="walk_pre" then burrower.sg:GoToState("walk_pst") end
end
function locomotor:SetExternalSpeedMultiplier(_,key,value)
    if key=="yuna_sprint" then self.sprint=value end
end
function locomotor:RemoveExternalSpeedMultiplier(_,key)
    if key=="yuna_sprint" then self.sprint=nil end
end
burrower.AnimState.SetDeltaTimeMultiplier=function()
    error("Mole dig animation must keep the native playback rate")
end
local molepilot=create()
place(molepilot,0,0)
found={}
molepilot.sg:GoToState("yuna_projection")
local underground=molepilot._projection
place(underground.vessel,0,0)
Spirit.Possess(molepilot,underground.seq,burrower)
assert(underground.animal==burrower and burrower.isunder and state=="idle")
Spirit.Drive(molepilot,underground.seq,0)
underground.task.fn(molepilot)
assert(starts==1 and state=="walk_pre")
for i=1,5 do underground.task.fn(molepilot) end
assert(starts==1 and state=="walk_pre")
burrower.sg:GoToState("walk")
Spirit.Drive(molepilot,underground.seq,90)
underground.task.fn(molepilot)
assert(starts==1 and turns>0 and locomotor.direction==90 and state=="walk")
Spirit.Drive(molepilot,underground.seq,90,nil,nil,true)
underground.task.fn(molepilot)
assert(locomotor.sprint==1.55 and starts==1 and state=="walk")
Spirit.Drive(molepilot,underground.seq,90,nil,nil,false)
underground.task.fn(molepilot)
assert(locomotor.sprint==nil and starts==1)
local stops_before=stops
Spirit.Drive(molepilot,underground.seq,-1)
underground.task.fn(molepilot)
underground.task.fn(molepilot)
assert(stops==stops_before+1 and state=="walk_pst")
burrower.sg:GoToState("idle")
Spirit.Special(molepilot,underground.seq)
assert(state=="enter")
burrower.isunder=false
burrower.sg:GoToState("idle")
Spirit.Special(molepilot,underground.seq)
assert(state=="exit")
Spirit.Return(molepilot,false)
print("OK: mole stays underground on possession, starts walking once, turns and sprints without changing playback, stops and toggles burrow")

-- A piloted Catcoon skips automatic play, while the native hairball can drop a gift.
local original_hisses, natural_play, natural_hairballs, natural_finish = 0, 0, 0, 0
local cat_graph = { states = {
    hiss = { onenter = function() original_hisses = original_hisses + 1 end },
    pawgroundaction = { onenter = function() natural_play = natural_play + 1 end },
    pounceplayaction = { onenter = function() natural_play = natural_play + 1 end },
    hairball = {
        onenter = function(cat) natural_hairballs = natural_hairballs + 1 cat.hairballfollowup = true end,
        events = { animqueueover = { fn = function() natural_finish = natural_finish + 1 end } },
    },
} }
graph_hooks.catcoon(cat_graph)
local cat=fighting_animal(2,0)
cat.prefab="catcoon"
cat.sg.sg.name="catcoon"
function cat.sg:GoToState(name)
    self.currentstate.name=name
    local st=cat_graph.states[name]
    if st and st.onenter then st.onenter(cat) end
end
cat.sg:GoToState("hiss")
assert(original_hisses==1 and cat.sg.currentstate.name=="hiss")
local pilot_cat=create()
place(pilot_cat,0,0)
pilot_cat.sg:GoToState("yuna_projection")
local cs=pilot_cat._projection
place(cs.vessel,0,0)
Spirit.Possess(pilot_cat,cs.seq,cat)
assert(cs.animal==cat and cat.sg.currentstate.name=="idle")
cat.hiss=true
cat.sg:GoToState("hiss")
assert(original_hisses==1 and cat.sg.currentstate.name=="idle" and not cat.hiss)
for _, state in ipairs({"pawgroundaction", "pounceplayaction"}) do
    cat.sg:GoToState(state)
    assert(cat.sg.currentstate.name=="idle" and natural_play==0)
end
local furball
cat.AnimState.PushAnimation = function(_, name) furball = name end
cat.hairballfollowup = true
cat.sg:GoToState("hairball")
assert(furball=="furball" and not cat.hairballfollowup and natural_hairballs==0)
cat_graph.states.hairball.events.animqueueover.fn(cat)
assert(cat.sg.currentstate.name=="idle" and natural_finish==0)
local old_found = found
found = {}
cat.sg.sg.states = { hairball_hack = {} }
TUNING.MIN_HAIRBALL_NEUTRAL_INTERVAL = 240
TUNING.MAX_HAIRBALL_NEUTRAL_INTERVAL = 480
Spirit.Special(pilot_cat, cs.seq)
assert(cat.sg.currentstate.name=="hairball_hack" and pilot_cat._yuna_hairball_ready_at==GetTime()+360)
cat.sg:GoToState("idle")
cs.special_cd = 0
Spirit.Special(pilot_cat, cs.seq)
assert(cat.sg.currentstate.name=="idle")
found = old_found
cat.sg:GoToState("hit")
assert(cat.sg.currentstate.name=="hit")
Spirit.Drive(pilot_cat,cs.seq,0)
cs.task.fn(pilot_cat)
assert(cat.components.locomotor.angle==0)
Spirit.Return(pilot_cat,false)
assert(cat._yuna_pilot==nil)
cat.sg:GoToState("hiss")
assert(original_hisses==2 and cat.sg.currentstate.name=="hiss")
cat.sg.statemem = {}
cat.sg:GoToState("pawgroundaction")
cat.sg:GoToState("hairball")
cat_graph.states.hairball.events.animqueueover.fn(cat)
assert(natural_play==1 and natural_hairballs==1 and natural_finish==1 and cat.hairballfollowup)
print("OK: catcoon skips hiss only while possessed, preserves hit, moves again and recovers native hiss on release")

-- Ground movement is independent of flight. Scare events must not despawn a pilot's bird.
do
    local bird=animal(25,25)
    bird.prefab="crow"
    bird:RemoveTag("yuna_can_attack")
    bird:AddTag("bird")
    place(bird,2,0)
    local flyaways=0
    local graph={name="bird",states={hop={},flyaway={onenter=function()flyaways=flyaways+1 end}}}
    graph_hooks.bird(graph)
    bird.sg.sg=graph
    function bird.sg:HasStateTag(tag)return self.currentstate.name==tag end
    function bird.sg:GoToState(name)
        self.currentstate.name=name
        if name=="flyaway" then graph.states.flyaway.onenter(bird) end
    end
    local pilot=create()
    place(pilot,0,0)
    pilot.sg:GoToState("yuna_projection")
    local trip=pilot._projection
    place(trip.vessel,0,0)
    Spirit.Possess(pilot,trip.seq,bird)
    assert(pilot._yuna_special_icon:value()=="takeoff")
    Spirit.Drive(pilot,trip.seq,90,false,nil,true)
    trip.task.fn(pilot)
    assert(bird.sg.currentstate.name=="hop")
    bird.sg:GoToState("flyaway")
    assert(flyaways==0 and bird.sg.currentstate.name=="idle")
    Spirit.Special(pilot,trip.seq)
    trip.task.fn(pilot)
    assert(bird.sg.currentstate.name=="yuna_bird_fly" and pilot._yuna_special_icon:value()=="land")
    Spirit.Special(pilot,trip.seq)
    assert(bird.sg.currentstate.name=="glide")
    bird.sg:GoToState("idle")
    trip.task.fn(pilot)
    assert(bird.sg.currentstate.name=="hop" and pilot._yuna_special_icon:value()=="takeoff")
    Spirit.Return(pilot,false)
    bird.sg:GoToState("flyaway")
    assert(flyaways==1 and pilot._yuna_special_icon:value()=="")
    -- Stability regressions: restore collision mask on exit and never glide a dead bird.
    local orig_mask,cur_mask=224,224
    bird.Physics.GetCollisionMask=function() return cur_mask end
    bird.Physics.SetCollisionMask=function(_,m) cur_mask=m end
    bird.AnimState.GetBankHash=function() return hash("crow") end
    local old_coll=COLLISION
    COLLISION={GROUND=32,WORLD=224}
    bird.sg.statemem={}
    Spirit.bird_fly_state.onenter(bird)
    assert(cur_mask==32)
    Spirit.bird_fly_state.onexit(bird,"glide")
    assert(cur_mask==orig_mask)
    COLLISION=old_coll
    pilot:SetYunaMana(100)
    pilot.sg:GoToState("yuna_projection")
    trip=pilot._projection
    place(trip.vessel,0,0)
    Spirit.Possess(pilot,trip.seq,bird)
    bird.components.health.currenthealth=0
    bird.sg.currentstate.name="death"
    Spirit.Return(pilot,false)
    assert(bird.sg.currentstate.name=="death")
    -- OnDespawn passes migrationdata as 2nd arg; projection must close without return state.
    pilot:SetYunaMana(100)
    pilot.sg:GoToState("yuna_projection")
    pilot:OnDespawn({worldid="2"})
    assert(pilot._projection==nil and pilot.sg.currentstate.name=="idle")
end
print("OK: grounded bird, manual flight, landing, fright and release")

-- Direct possession specials must respect the same clock as the creature AI.
do
    local function host_for(prefab, states)
        local pilot, host = create(), fighting_animal(2, 0)
        place(pilot, 0, 0)
        pilot.sg:GoToState("yuna_projection")
        local session = pilot._projection
        place(session.vessel, 0, 0)
        host.prefab = prefab
        host.sg.sg.name, host.sg.sg.states = prefab, states
        host.sg.GoToState = function(self, name) self.currentstate.name = name end
        Spirit.Possess(pilot, session.seq, host)
        session.target = fighting_animal(3, 0)
        assert(session.animal == host)
        return pilot, session, host
    end

    for _, test_case in ipairs({
        { "squid", "ink_cooldown", "doink", 11.5, "ink" },
        { "buzzard", "flamethrower_cd", nil, 8, "flame" },
        { "molebat", "resetallysummon", "summon", 1200, "summon" },
    }) do
        local prefab, timer, event, delay, icon = unpack(test_case)
        local pilot, session, host = host_for(prefab, { summon_ally = {}, flamethrower_pre = {} })
        local left, fired, can_summon = delay, 0, false
        host.canflamethrower = true
        host.ShouldSummonAllies = function() return can_summon end
        host.components.timer = { GetTimeLeft = function(_, name)
            assert(name == timer)
            return left
        end }
        host.PushEvent = function(_, name)
            if name == event then fired = fired + 1 end
        end
        host.components.combat.target = session.target
        session.next_action_check = nil
        session.task.fn(pilot)
        assert(pilot._yuna_special_icon:value() == icon, prefab)
        assert(pilot._yuna_special_time:value() == math.ceil(delay * 10))
        Spirit.Special(pilot, session.seq)
        assert(fired == 0 and host.sg.currentstate.name == "idle", prefab)
        left = nil
        if prefab == "molebat" then
            Spirit.Special(pilot, session.seq)
            assert(fired == 0, "an existing ally prevents summoning")
            can_summon = true
        elseif prefab == "buzzard" then
            local another = fighting_animal(4, 0)
            another.sg.currentstate.name = "flamethrower_pre"
            another.components.combat.target = host.components.combat.target
            local find_entities = TheSim.FindEntities
            TheSim.FindEntities = function(sim, x, y, z, range, tags, exclude)
                if tags and tags[1] == "buzzard" then return { another } end
                return find_entities(sim, x, y, z, range, tags, exclude)
            end
            Spirit.Special(pilot, session.seq)
            TheSim.FindEntities = find_entities
            assert(host.sg.currentstate.name == "idle", "one flamethrower windup per target")
        end
        Spirit.Special(pilot, session.seq)
        if prefab == "buzzard" then
            assert(host.sg.currentstate.name == "flamethrower_pre")
        else
            assert(fired == 1, prefab)
        end
        assert(session.special_cd == 0, prefab)
        Spirit.Return(pilot, false)
    end

    TUNING.SPIDER_HEALING_COOLDOWN = 8
    TUNING.CAVE_MITE_BLOW_COOLDOWN = 8
    for _, test_case in ipairs({
        { "spider_healer", "healtime", "heal" },
        { "cave_vent_mite", "blowtime", "blow_attack" },
    }) do
        local prefab, timestamp, state = unpack(test_case)
        local pilot, session, host = host_for(prefab, { [state] = {} })
        host.DoHeal = noop
        host[timestamp] = GetTime() - 3
        Spirit.Special(pilot, session.seq)
        assert(host.sg.currentstate.name == "idle")
        host[timestamp] = GetTime() - 8
        Spirit.Special(pilot, session.seq)
        assert(host.sg.currentstate.name == state and session.special_cd == 0)
        Spirit.Return(pilot, false)
    end

    local pilot, session, host = host_for("mermguard", { tri_attack = {} })
    local buff, roll = false, false
    host.components.debuffable = { HasDebuff = function(_, name)
        assert(name == "mermkingtridentbuff")
        return buff
    end }
    host.CanTripleAttack = function() return buff and roll end
    Spirit.Special(pilot, session.seq)
    assert(host.sg.currentstate.name == "idle" and session.special_cd == 0)
    buff = true
    Spirit.Special(pilot, session.seq)
    assert(host.sg.currentstate.name == "idle" and session.special_cd > GetTime())
    session.special_cd, roll = 0, true
    Spirit.Special(pilot, session.seq)
    assert(host.sg.currentstate.name == "tri_attack")
    Spirit.Return(pilot, false)
end
print("OK: native special cooldowns, ally limit and Merm trident requirement")


do
    local pilot=create()
    place(pilot,0,0)
    pilot.sg:GoToState("yuna_projection")
    local trip=pilot._projection
    place(trip.vessel,0,0)
    local dog=fighting_animal(2,0)
    dog.sg.sg.states={howl={}}
    dog.sg.GoToState=function(self,name)self.currentstate.name=name end
    Spirit.Possess(pilot,trip.seq,dog)
    assert(pilot._yuna_special_icon:value()=="howl")
    dog.sg.sg.states.howl=nil
    Spirit.Special(pilot,trip.seq)
    assert(trip.special_cd==0)
    dog.sg.sg.states.howl={}
    Spirit.Special(pilot,trip.seq)
    assert(dog.sg.currentstate.name=="howl")
    pilot._yuna_dodge_cd=now+4
    dog.components.combat.next_hit=now+2
    trip.task.fn(pilot)
    assert(pilot._yuna_attack_time:value()==20 and pilot._yuna_blink_time:value()==40)
    assert(pilot._yuna_special_time:value()==40)

    local function node()
        local item=widget()
        item.SetSize,item.SetTint=noop,noop
        item.Show=function(self)self.hidden=false end
        item.Hide=function(self)self.hidden=true end
        item.SetTexture=function(self,atlas,tex)self.texture=tex end
        return item
    end
    package.loaded["widgets/widget"]=node
    package.loaded["widgets/image"]=node
    local ActionBar=require("widgets/yuna_action_bar")
    local bar=ActionBar(pilot,{can_attack=true,ghost=false})
    assert(#bar.slots==8 and bar.special.icon.texture=="yuna_howl.tex")
    assert(bar.special.number.str=="4.0" and bar.blink.number.str=="4.0")
    pilot._yuna_mana:set(190)
    bar:Refresh()
    assert(bar.low_mana==true)
    pilot._yuna_mana:set(200)
    bar:Refresh()
    assert(bar.low_mana==false)
    now=now+2
    trip.task.fn(pilot)
    bar:Refresh()
    assert(bar.special.shade.texture=="yuna_shade8.tex" and bar.blink.shade.texture=="yuna_shade8.tex")
    now=now+2
    trip.task.fn(pilot)
    bar:Refresh()
    assert(bar.special.shade.hidden and bar.blink.shade.hidden and bar.special.number.str=="" and bar.blink.number.str=="")
    Spirit.Return(pilot,false)
    local peaceful=ActionBar(pilot,{can_attack=false,ghost=true})
    assert(#peaceful.slots==5 and peaceful.special.hidden)
end
print("OK: cooldowns, failed special, radial timer, ghost and passive bar layout")

-- External creatures without DST animal tags. Exercise the same deferred hook as the game.
do
    local mod={Prefabs={visitor={},scout={},sentinel={}}}
    ModManager={GetEnabledModNames=function()return {"sample"} end,GetMod=function()return mod end}
    local function visitor(prefab)
        local npc=fighting_animal(2,0)
        npc:RemoveTag("animal")
        npc:RemoveTag("yuna_can_attack")
        npc.prefab=prefab
        npc.Network={}
        npc.brainfn=noop
        npc.sg.sg={name="othermod_graph",states={}}
        return npc
    end
    local pilot=create()
    place(pilot,0,0)
    pilot.sg:GoToState("yuna_projection")
    local trip=pilot._projection
    place(trip.vessel,0,0)
    local function try(npc)
        component_hooks.locomotor(npc.components.locomotor,npc)
        now=now+0.2
        Spirit.Possess(pilot,trip.seq,npc)
    end

    local boss=visitor("sentinel")
    boss:AddTag("epic")
    try(boss)
    assert(not boss:HasTag("yuna_mod_npc") and trip.animal==nil)
    try(visitor("unrelated_native_prefab"))
    assert(trip.animal==nil)
    local protected=visitor("scout")
    protected.components.follower={cached_player_leader_userid="another_player"}
    try(protected)
    assert(trip.animal==nil)

    local guest=visitor("visitor")
    guest.sg.IsListeningForEvent=no
    guest.event_listeners={doattack={[guest]={noop}}}
    try(guest)
    assert(guest:HasTag("yuna_mod_npc") and guest:HasTag("yuna_can_attack"))
    assert(trip.animal==guest and pilot._yuna_special_icon:value()=="")
    Spirit.Special(pilot,trip.seq)
    assert(trip.special_cd==0)
    Spirit.Drive(pilot,trip.seq,45)
    trip.task.fn(pilot)
    assert(guest.components.locomotor.angle==45)
    local enemy=fighting_animal(3,0)
    Spirit.Drive(pilot,trip.seq,-1,false,enemy)
    trip.task.fn(pilot)
    assert(guest.components.combat.last==enemy)
    Spirit.Possess(pilot,trip.seq)
    assert(guest._yuna_pilot==nil and not guest:HasTag("character"))
    place(trip.vessel,0,0)

    local peaceful=visitor("scout")
    peaceful.components.combat=nil
    try(peaceful)
    assert(trip.animal==peaceful and not peaceful:HasTag("yuna_can_attack"))
    local bar=require("widgets/yuna_action_bar")(pilot,{can_attack=false,ghost=false})
    assert(bar.special.hidden)
    pilot._yuna_special_icon:set("unlisted_icon")
    bar:Refresh()
    assert(bar.special.icon.texture=="yuna_generic.tex" and bar.special.label.str==pick("Special","Especial","特殊"))
    Spirit.Return(pilot,false)

    local ghost=create(nil,true)
    place(ghost,0,0)
    ghost.Transform.SetPosition=noop
    local variant=visitor("visitor")
    variant.sg.sg.name="hound"
    component_hooks.locomotor(variant.components.locomotor,variant)
    Spirit.Possess(ghost,0,variant)
    assert(ghost._projection.animal==variant and ghost._yuna_special_icon:value()=="")
    variant.sg.sg.states.howl={}
    now=now+.25
    ghost._projection.task.fn(ghost)
    assert(ghost._yuna_special_icon:value()=="howl")
    Spirit.Return(ghost,false)
end
print("OK: external NPCs, movement, event combat, passive host, ghost, generic icon and protected targets")

do
    local pig=animal(100,100)
    pig.prefab="gingerbreadpig"
    pig:RemoveTag("animal")
    pig:RemoveTag("yuna_can_attack")
    pig:AddTag("character")
    place(pig,1,0)
    mover(pig)
    pig.sg.sg.name=pig.prefab
    pig.sg.currentstate.name="scared"
    pig.sg.GoToState=function(self,name)self.currentstate.name=name end
    local scares=0
    local function scare()scares=scares+1 end
    local graph={events={onplayernear={fn=scare}}}
    graph_hooks.gingerbreadpig(graph)
    local proximity={task=true,targetmode=scare}
    function proximity:Stop()self.task=nil end
    function proximity:Schedule()self.task=true end
    pig.components.playerprox=proximity
    local ghost=create(nil,true)
    place(ghost,0,0)
    ghost.Transform.SetPosition=noop
    Spirit.Possess(ghost,0,pig)
    local session=ghost._projection
    assert(session.animal==pig and proximity.task==nil and pig.sg.currentstate.name=="idle")
    graph.events.onplayernear.fn(pig)
    proximity.targetmode(pig,proximity)
    assert(scares==0)
    Spirit.Drive(ghost,session.seq,90)
    session.task.fn(ghost)
    assert(pig.components.locomotor.angle==90)
    Spirit.Return(ghost,false)
    graph.events.onplayernear.fn(pig)
    assert(scares==1 and proximity.targetmode==scare)
    assert(proximity.task and pig:HasTag("character") and not pig:HasTag("yuna_possessed"))
    local other=animal(100,100)
    other:RemoveTag("animal")
    other:RemoveTag("hound")
    other.prefab="other_character"
    other:AddTag("character")
    place(other,1,0)
    Spirit.Possess(ghost,0,other)
    assert(ghost._projection==nil)
end
print("OK: ghost can possess the gingerbread pig, pause and resume proximity, preserve other exclusions")

-- An armed trap closes once, then the native capture event releases the pilot.
do
    local function device(prefab,tag)
        local item=entity(prefab)
        item:AddTag("trap")
        place(item,2,0)
        item.components.trap={isset=true,task={},targettag=tag,range=1.5,count=0}
        function item.components.trap:DoTriggerOn(prey)
            self.count=self.count+1
            self.target=prey
            self.task=nil
            prey:PushEvent("trapped",{trap=item})
        end
        return item
    end
    local cage=device("birdtrap","bird")
    local trap=device("trap","canbetrapped")
    local catch=trap.components.trap
    found={cage,trap}
    local pilot=create()
    place(pilot,0,0)
    pilot.sg:GoToState("yuna_projection")
    local session=pilot._projection
    place(session.vessel,0,0)
    local rabbit=animal(25,25)
    rabbit.prefab="rabbit"
    rabbit:AddTag("canbetrapped")
    rabbit.components.inventoryitem={trappable=true}
    mover(rabbit)
    place(rabbit,0,0)
    Spirit.Possess(pilot,session.seq,rabbit)
    session.task.fn(pilot)
    assert(catch.count==0)
    place(rabbit,1,0)
    catch.isset=false
    session.task.fn(pilot)
    catch.isset=true
    rabbit:AddTag("untrappable")
    session.task.fn(pilot)
    rabbit:RemoveTag("untrappable")
    rabbit.components.inventoryitem.trappable=false
    session.task.fn(pilot)
    assert(catch.count==0 and cage.components.trap.count==0)
    rabbit.components.inventoryitem.trappable=true
    local hp=pilot.components.health.currenthealth
    session.task.fn(pilot)
    session.task.fn(pilot)
    assert(catch.count==1 and catch.target==rabbit and session.animal==rabbit)
    assert(not Spirit.BlinkAnimal(pilot,0))
    rabbit:PushEvent("ontrapped",{trapper=trap})
    local free=session.vessel
    assert(free.prefab=="yuna_spirit" and rabbit._yuna_pilot==nil)
    rabbit:PushEvent("onremove")
    assert(session.vessel==free and pilot.components.health.currenthealth==hp)
    Spirit.Return(pilot,false)

    local ghost=create(nil,true)
    ghost.Transform.SetPosition=noop
    place(ghost,0,0)
    local prey=animal(50,50)
    prey.prefab="spider"
    prey.components.lootdropper={trappable=true}
    prey:AddTag("canbetrapped")
    place(prey,1,0)
    catch.target=nil
    catch.task={}
    Spirit.Possess(ghost,0,prey)
    ghost._projection.task.fn(ghost)
    assert(catch.target==prey and catch.count==2)
    prey:PushEvent("ontrapped",{trapper=trap})
    assert(ghost._projection==nil and ghost:HasTag("playerghost") and prey._yuna_pilot==nil)
end
print("OK: traps respect species, range, armed state and immunity, single capture, spirit and ghost exit")

-- Yuna ignores light-based sanity drain during dusk on either world clock.
do
    local old_world = TheWorld
    for _, in_caves in ipairs({false, true}) do
        TheWorld = {
            ismastersim = true,
            HasTag = function(_, tag) return in_caves and tag == "cave" end,
            state = { phase = in_caves and "night" or "dusk", cavephase = in_caves and "dusk" or "night" },
        }
        local yuna = create()
        local sanity = yuna.components.sanity
        local phase = in_caves and "cavephase" or "phase"
        assert(sanity.light_immunity.yuna_dusk)
        sanity:SetLightDrainImmune(true, "other")
        for _, time in ipairs({"night", "day", "dusk"}) do
            TheWorld.state[phase] = time
            for _, callback in ipairs(yuna.watched[phase]) do callback(yuna, time) end
            assert((sanity.light_immunity.yuna_dusk == true) == (time == "dusk"))
            assert(sanity.light_immunity.other)
        end
    end
    TheWorld = old_world
end
print("OK: Yuna ignores only the light drain at dusk, following the surface or cave clock")

-- The wetness penalty starts at 35 and only adds to the body's own drain.
do
    local base_rate = .02
    local yuna = create(nil, false, nil, function(player, dt)
        assert(player.prefab == "yuna" and dt == 1)
        return base_rate
    end)
    local moisture, sanity = yuna.components.moisture, yuna.components.sanity
    local wetness = 0
    moisture.GetMoisture = function() return wetness end
    moisture.GetMaxMoisture = function() return 100 end
    local function rate() return sanity.custom_rate_fn(yuna, 1) end
    near(rate(), base_rate)
    wetness = 34.99
    near(rate(), base_rate)
    wetness = 35
    near(rate(), base_rate - .5 * (1 - math.cos(35 * math.pi / 200)) / 18)
    wetness = 100
    near(rate(), base_rate - .5 / 18)
    sanity.no_moisture_penalty = true
    near(rate(), base_rate)
    sanity.no_moisture_penalty = nil
    yuna.components.moisture = nil
    near(rate(), base_rate)
end
print("OK: Yuna's wetness penalty starts at 35 and respects other sanity effects")

do
    local oldscreen, oldtemplates, colors = package.loaded["widgets/screen"], package.loaded["widgets/redux/templates"], UICOLOURS
    UICOLOURS={WHITE={}}
    local box,buttons
    package.loaded["widgets/screen"]={_ctor=noop}
    package.loaded["widgets/redux/templates"]={
        BackgroundTint=widget, ScreenRoot=widget, CurlyWindow=widget,
        StandardButton=function()
            buttons=buttons+1
            local b=widget()
            function b:Disable() error("hungry Catcoon must still accept orders") end
            return b
        end,
        StandardSingleLineTextEntry=function(initial,_,_,_,_,hint)
            assert(hint and #hint>0)
            local field=widget()
            box={value=initial,prompt=true, SetTextLengthLimit=function(_,n) assert(n==32) end}
            function box:SetString(value) self.value=value self.prompt=value=="" end
            field.textbox=box
            return field
        end,
    }
    local panel=require("widgets/yuna_catcoon_panel")
    for _,name in ipairs({"Teste",""}) do
        buttons=0
        local inst=widget()
        panel.ctor(inst,1,85,0,true,"none",name,"follow",false,6,9,3,2,56,138,160,true)
        assert(box.value==name and box.prompt==(name=="") and buttons==6)
        local oldrpc,oldsend,oldfront=GetModRPC,SendModRPCToServer,TheFrontEnd
        local calls=0
        GetModRPC=function(_,action) return action end
        SendModRPCToServer=function(action,id,cmd,value)
            assert(action=="command" and id==1 and cmd=="name" and value=="Lua")
            calls=calls+1
        end
        TheFrontEnd={PopScreen=noop}
        box.OnTextEntered("Lua")
        box.OnTextEntered("Lua")
        panel.OnDestroy(inst)
        assert(calls==1)
        GetModRPC,SendModRPCToServer,TheFrontEnd=oldrpc,oldsend,oldfront
    end
    buttons=0
    local inst_no_pet=widget()
    panel.ctor(inst_no_pet,1,85,0,true,"none","Teste","follow",false,6,9,3,2,56,138,160,false)
    assert(buttons==6)
    do
        local oldrpc,oldsend=GetModRPC,SendModRPCToServer
        local close_calls=0
        GetModRPC=function(_,action) return action end
        SendModRPCToServer=function(action,id,cmd,value)
            assert(action=="command" and id==1 and cmd=="close" and value==nil)
            close_calls=close_calls+1
        end
        panel.OnDestroy(inst_no_pet)
        panel.OnDestroy(inst_no_pet)
        assert(close_calls==1)
        -- Disconnect / shard transition: OnDestroy must not error or send RPCs.
        local prev_player, prev_world = ThePlayer, TheWorld
        local inst_dc = widget()
        panel.ctor(inst_dc,1,85,0,true,"none","Teste","follow",false,6,9,3,2,56,138,160,false)
        ThePlayer = nil
        panel.OnDestroy(inst_dc)
        local inst_nw = widget()
        panel.ctor(inst_nw,1,85,0,true,"none","Teste","follow",false,6,9,3,2,56,138,160,false)
        ThePlayer, TheWorld = prev_player, nil
        panel.OnDestroy(inst_nw)
        ThePlayer, TheWorld = prev_player, prev_world
        assert(close_calls==1)
        GetModRPC,SendModRPCToServer=oldrpc,oldsend
    end
    package.loaded["widgets/screen"],package.loaded["widgets/redux/templates"],UICOLOURS=oldscreen,oldtemplates,colors
    package.loaded["widgets/yuna_catcoon_panel"]=nil
end
print("OK: Catcoon name prompt, Enter submits once and hungry command buttons")

do
    local old_widget, old_templates = package.loaded["widgets/widget"], package.loaded["widgets/redux/templates"]
    local old_rpc, old_send, old_time = GetModRPC, SendModRPCToServer, GetTime
    local buttons, commands, now = {}, {}, 10
    GetTime = function() return now end
    package.loaded["widgets/widget"] = { _ctor = noop }
    package.loaded["widgets/redux/templates"] = { StandardButton = function(click, label)
        buttons[label] = click
        return widget()
    end }
    GetModRPC = function(namespace, command)
        assert(namespace == "yuna_catcoon" and command == "surface_order")
        return command
    end
    SendModRPCToServer = function(rpc_id, command)
        assert(rpc_id == "surface_order")
        commands[#commands + 1] = command
    end
    local orders = require("widgets/yuna_catcoon_orders")
    local owner, controls = entity("yuna"), widget()
    owner._yuna_den_exit, owner._yuna_vessel = net(), net()
    controls.StartUpdating = noop
    controls.Show = function(self) self.shown = true end
    controls.Hide = function(self) self.shown = false end
    orders.ctor(controls, owner)
    orders.OnUpdate(controls)
    assert(not controls.shown)
    owner:AddTag("yuna_catcoon_commands")
    orders.OnUpdate(controls)
    assert(controls.shown)
    assert(buttons[pick("Follow", "Seguir", "跟随")])
    assert(buttons[pick("Free", "Livre", "自由")])
    assert(buttons[pick("Retreat", "Recuar", "撤退")])
    buttons[lang.collar_follow]()
    buttons[lang.collar_retreat]()
    assert(table.concat(commands, ",") == "follow", "client debounce must block rapid clicks")
    now = now + 0.5
    buttons[lang.collar_retreat]()
    assert(table.concat(commands, ",") == "follow,retreat")
    now = now + 0.5
    buttons[lang.collar_free]()
    assert(table.concat(commands, ",") == "follow,retreat,free")
    owner._yuna_den_exit:set(entity("yuna_burrow_exit"))
    orders.OnUpdate(controls)
    assert(not controls.shown)
    owner._yuna_den_exit:set(nil)
    owner:AddTag("playerghost")
    orders.OnUpdate(controls)
    assert(not controls.shown)
    GetModRPC, SendModRPCToServer, GetTime = old_rpc, old_send, old_time
    package.loaded["widgets/widget"], package.loaded["widgets/redux/templates"] = old_widget, old_templates
    package.loaded["widgets/yuna_catcoon_orders"] = nil
end
print("OK: Catcoon surface buttons send respective orders and hide underground and as a ghost")

do
    local rt=require("yuna_catcoon_routine")
    local r={fed=0,trust=74}
    assert(rt.Care(r)==74)
    rt.Add(r,50)
    assert(rt.Care(r)==74)
    for i,tier in ipairs({"resentful","wary","comfortable","attached","loyal","spiritual"}) do
        assert(rt.Tier((i-1)*20)==tier)
    end
    for i,d in ipairs({{150,240},{90,150},{60,90},{30,60},{15,30}}) do
        for _,trust in ipairs({(i-1)*20,i*20-1}) do
            r.trust=trust
            local wait=rt.RestSeconds(r)
            assert(wait>=d[1] and wait<=d[2])
        end
    end
end
print("OK: Catcoon unified Trust care check, bounded rest and trust tiers")

do
    local Progress=require("yuna_catcoon_progress")
    local cat=entity("catcoon")
    local health=cat.components.health
    health:SetMaxHealth(150)
    health:SetCurrentHealth(138)
    cat.components.combat={defaultdamage=25,SetDefaultDamage=function(self,amount) self.defaultdamage=amount end}
    local bond={owner="Yuna"}
    cat._yuna_bond=bond
    Progress.Apply(cat)
    assert(health.maxhealth==200 and health.currenthealth==138)
    cat._yuna_pilot=true
    Progress.Award(cat,8)
    assert(bond.xp==nil)
    cat._yuna_pilot=nil
    for i=1,4 do Progress.Award(cat,8) end
    assert(bond.level==2 and bond.xp==0)
    assert(health.maxhealth==205 and health.currenthealth==138 and cat.components.combat.defaultdamage==26)
    Progress.Award(cat,22)
    Progress.OnDeath(bond)
    assert(bond.level==1 and bond.xp==16)
    Progress.OnDeath(bond)
    assert(bond.level==1 and bond.xp==16)
    Progress.Award(cat,704)
    local level,xp,needed=Progress.Status(bond)
    assert(level==10 and xp==0 and needed==160)
    assert(health.maxhealth==245 and health.currenthealth==138 and cat.components.combat.defaultdamage==34)
    Progress.Award(cat,159)
    assert(bond.level==10 and bond.xp==159)
    Progress.OnDeath(bond)
    assert(bond.level==10 and bond.xp==0)
    Progress.Award(cat,159)
    Progress.Award(cat,1)
    assert(bond.level==11 and bond.xp==0 and health.maxhealth==257)
    Progress.OnDeath(bond)
    assert(bond.level==10 and bond.xp==0)
    Progress.Award(cat,160)
    assert(bond.level==11 and bond.xp==0)
    Progress.Award(cat,2144)
    level,xp,needed=Progress.Status(bond)
    assert(level==19 and xp==0 and needed==376)
    assert(health.maxhealth==425 and health.currenthealth==138 and cat.components.combat.defaultdamage==43)
    Progress.Award(cat,376)
    level,xp,needed=Progress.Status(bond)
    assert(level==20 and xp==0 and needed==0)
    assert(health.maxhealth==455 and health.currenthealth==138 and cat.components.combat.defaultdamage==44)
    assert(Progress.Award(cat,150)==true)
    level,xp,needed=Progress.Status(bond)
    assert(level==20 and xp==150 and needed==0)
    assert(health.maxhealth==455 and cat.components.combat.defaultdamage==44)
    assert(Progress.Award(cat,75)==true)
    level,xp,needed=Progress.Status(bond)
    assert(level==20 and xp==225 and needed==0)
    Progress.OnDeath(bond)
    assert(bond.level==19 and bond.xp==0)
    assert(Progress.Award(cat,400)==true)
    level,xp,needed=Progress.Status(bond)
    assert(level==20 and xp==24 and needed==0)
end
print("OK: Catcoon XP on autonomous kills, stat curve, cap and death penalty")

-- Only a completed return counts, and the resident keeps its progress at home.
local function TestCompanionProgress()
    local Fetch = require("yuna_fetch")
    local function neutral_catcoon()
        local cat = entity("catcoon")
        cat:AddTag("catcoon")
        cat.components.health.currenthealth = 150
        cat.sg.HasAnyStateTag = no
        cat.components.follower = {
            GetLeader = function(self) return self.leader end,
            AddLoyaltyTime = function(self, time) self.loyalty = time end,
        }
        cat.components.combat = { targetfn = function(_, prey) return prey end }
        cat.components.inspectable = {}
        cat.components.trader = { test=no, onaccept=noop, SetAcceptTest=function(self, fn) self.test=fn end }
        Fetch.AttachCatcoon(cat)
        return cat
    end
    local p, other = create(), create()
    p.components.leader = { AddFollower = function(_, cat) cat.components.follower.leader = p end }
    other.components.leader = { AddFollower = function(_, cat) cat.components.follower.leader = other end }
    local ball = entity("yuna_strawball")
    ball.components.inventoryitem = {}
    ball.IsNear = yes
    local cat = neutral_catcoon()
    local function land(actor)
        ball._yuna_landing = {x = 0, z = 0}
        ball._yuna_fetch_return = actor ~= nil and { owner = actor, cat = cat } or nil
        Fetch.Land(ball)
        assert(ball.components.inventoryitem.canbepickedup and ball._yuna_fetch_return == nil)
    end

    -- Keep inviting as long as the ball is equipped, including a late arrival.
    local old_find, old_near, old_show = TheSim.FindEntities, p.IsNear, p.AnimState.Show
    local available, friend, taken = {}, neutral_catcoon(), neutral_catcoon()
    friend.components.follower.leader = p
    taken.components.follower.leader = other
    TheSim.FindEntities = function(_, x, y, z, range)
        assert(range == 10)
        return available
    end
    p.IsNear, p.AnimState.Show = yes, noop
    Fetch.Equip(ball, p)
    local invite = ball._yuna_fetch
    assert(invite and invite.phase == "show" and not invite.expires and not invite.cat)
    available = { taken, cat, friend }
    invite.task.fn(ball)
    assert(invite.cat == friend and not taken._yuna_fetch_ball and not cat._yuna_fetch_ball)
    p.IsNear = no
    invite.task.fn(ball)
    assert(not friend._yuna_fetch_ball and not invite.cat)
    p.IsNear, available = yes, { taken, cat }
    invite.task.fn(ball)
    assert(invite.cat == cat and cat._yuna_fetch_ball == ball)
    local bird = entity("robin")
    bird:AddTag("bird")
    invite.ready = true
    assert(cat.components.combat.targetfn(cat, bird) == nil)
    assert(taken.components.combat.targetfn(taken, bird) == bird)
    Fetch.Unequip(ball, p)
    assert(cat.components.combat.targetfn(cat, bird) == bird)
    assert(invite.task.stopped and not cat._yuna_fetch_ball and not p._yuna_fetch_ball)
    TheSim.FindEntities, p.IsNear, p.AnimState.Show = old_find, old_near, old_show

    -- An interrupted carry leaves exactly the original toy on the ground.
    local old_map, old_spawn = TheWorld.Map, SpawnPrefab
    TheWorld.Map = { IsPassableAtPoint = yes, IsOceanAtPoint = no, IsGroundTargetBlocked = no }
    local visual = entity("yuna_strawball_carry")
    visual.entity.SetParent = noop
    visual.Follower = { FollowSymbol = noop }
    SpawnPrefab = function(name) assert(name == visual.prefab) return visual end
    cat.IsNear = yes
    cat.GetPosition = function() return { x=1, z=1 } end
    ball.AnimState.HideSymbol = function(self, name) self.hidden = name end
    ball.AnimState.ShowSymbol = function(self, name) assert(name == self.hidden) self.hidden = nil end
    local play = { owner=p, cat=cat, phase="paw", task={ Cancel=noop } }
    ball._yuna_fetch, cat._yuna_fetch_ball, p._yuna_fetch_ball = play, ball, ball
    assert(Fetch.THROW_RANGE == 9 and Fetch.OnPlay(ball, cat, false))
    assert(play.phase=="carry" and ball.AnimState.hidden=="ball" and not ball.components.inventoryitem.canbepickedup)
    assert(not Fetch.OnPlay(ball, cat, false))
    cat:PushEvent("attacked")
    assert(ball._yuna_fetch==nil and cat._yuna_fetch_ball==nil and p._yuna_fetch_ball==nil)
    assert(ball.components.inventoryitem.canbepickedup and not ball:HasTag("NOCLICK"))
    assert(not visual:IsValid() and not ball.AnimState.hidden and cat._yuna_fetch_trust==nil)
    TheWorld.Map, SpawnPrefab = old_map, old_spawn

    local min, max = TUNING.MIN_HAIRBALL_FRIEND_INTERVAL, TUNING.MAX_HAIRBALL_FRIEND_INTERVAL
    TUNING.MIN_HAIRBALL_FRIEND_INTERVAL, TUNING.MAX_HAIRBALL_FRIEND_INTERVAL = 30, 90
    land(nil)
    assert(cat._yuna_fetch_trust == nil)
    land(p)
    land(other)
    assert(cat._yuna_fetch_trust[p.userid] == 1 and cat._yuna_fetch_trust[other.userid] == 1)
    local den = entity("catcoonden")
    local spawner = { SetSpawnedFn = function(self, fn) self.onspawned = fn end }
    den.components.childspawner = spawner
    Fetch.AttachStump(den)
    den:PushEvent("childgoinghome", { child = cat })
    local saved = {}
    den:OnSave(saved)
    den._yuna_fetch_trust = nil
    den:OnLoad(saved)
    cat = neutral_catcoon()
    spawner.onspawned(den, cat)
    assert(den._yuna_fetch_trust == nil and cat._yuna_fetch_trust[p.userid] == 1)
    land(p)
    assert(cat.components.follower:GetLeader() == nil and cat._yuna_fetch_trust[p.userid] == 2)
    land(p)
    assert(cat.components.follower:GetLeader() == p and cat.components.follower.loyalty == 120)
    assert(cat._yuna_fetch_trust[p.userid] == nil and cat._yuna_fetch_trust[other.userid] == 1)
    cat.components.follower.loyalty = 100
    land(p)
    land(other)
    assert(cat.components.follower:GetLeader() == p and cat.components.follower.loyalty == 100)
    -- Five distinct days can reach 100 with widened daily limits (DAILY_LIMIT = 20).
    local Bond = require("yuna_catcoon_bond")
    local cycles, time = TheWorld.state.cycles, TheWorld.state.time
    local age = 0
    p.components.age = { GetAge=function() return age end }
    TheWorld.state.time = 0
    local buddy = neutral_catcoon()
    buddy.IsNear, buddy.IsAsleep, buddy.ForceFacePoint = yes, no, noop
    buddy.sg.GoToState, buddy.components.locomotor.Clear = noop, noop
    buddy.components.combat.DropTarget = function(self) self.target = nil end
    local function feed(animal, player, food)
        local item = entity(food)
        item.components.inventoryitem = {}
        item.components.edible = {foodtype = FOODTYPE.MEAT}
        local trader = animal.components.trader
        if not trader.test(animal, item, player) then return false end
        trader.onaccept(animal, player, item)
        return true
    end
    local function give_gift(animal, player, prefab)
        local item = entity(prefab)
        item.components.inventoryitem = {}
        local trader = animal.components.trader
        if not trader.test(animal, item, player) then return false end
        trader.onaccept(animal, player, item)
        return true
    end
    for day=1,5 do
        TheWorld.state.cycles = day
        for _, fn in ipairs(buddy.watched.cycles or {}) do fn(buddy, day) end
        if buddy._yuna_bond then
            assert(buddy:HasTag("yuna_pettable")== (day>=3))
        end
        if day==1 then
            for i=1,5 do Bond.Returned(buddy, p) end
            local record = buddy._yuna_bond.players[p.userid]
            local desc = buddy.components.inspectable.getspecialdescription(buddy, p)
            assert(desc and desc:find("/20", 1, true), "examine text must show /20")
            assert(record.trust==6 and record.today.points==6)
            assert(feed(buddy,p,"meat") and feed(buddy,p,"meat") and feed(buddy,p,"meat"))
            assert(record.trust==10 and record.today.points==10)
            assert(feed(buddy,p,"fishmeat") and feed(buddy,p,"fishmeat") and feed(buddy,p,"fishmeat"))
            assert(record.trust==18 and record.today.points==18)
            assert(give_gift(buddy,p,"petals") and give_gift(buddy,p,"rocks") and give_gift(buddy,p,"acorn"))
            assert(record.trust==20 and record.today.points==20)
            assert(not buddy:HasTag("yuna_pettable") and not buddy._yuna_bond.owner)
        elseif day==2 then
            local record = buddy._yuna_bond.players[p.userid]
            assert(give_gift(buddy,p,"petals") and give_gift(buddy,p,"pinecone")
                and give_gift(buddy,p,"twiggy_nut") and give_gift(buddy,p,"rocks"))
            assert(record.trust==23 and record.today.points==23-20)
            assert(feed(buddy,p,"meat") and feed(buddy,p,"meat") and feed(buddy,p,"meat"))
            assert(record.trust==27 and record.today.points==7)
            assert(feed(buddy,p,"fishmeat") and feed(buddy,p,"fishmeat") and feed(buddy,p,"fishmeat"))
            assert(record.trust==35 and record.today.points==15)
            local follower = buddy.components.follower
            follower.leader = p
            local tick = buddy._yuna_care_task.fn
            for i=1,36 do tick(buddy) end
            follower.leader = nil
            assert(record.trust==39 and record.today.points==19)
            Bond.Returned(buddy, p)
            assert(record.trust==40 and record.today.points==20 and not buddy._yuna_bond.owner)
        elseif day==3 then
            local record = buddy._yuna_bond.players[p.userid]
            assert(buddy:HasTag("yuna_pettable"))
            assert(Bond.Pet({doer=p,target=buddy}) and Bond.Pet({doer=p,target=buddy}) and Bond.Pet({doer=p,target=buddy}))
            assert(record.trust==46 and record.today.points==6 and not buddy:HasTag("yuna_pettable"))
            assert(feed(buddy,p,"fishmeat") and feed(buddy,p,"fishmeat"))
            assert(feed(buddy,p,"meat") and feed(buddy,p,"meat"))
            assert(give_gift(buddy,p,"petals") and give_gift(buddy,p,"rocks") and give_gift(buddy,p,"acorn"))
            assert(record.trust==60 and record.today.points==20 and not buddy._yuna_bond.owner)
        elseif day==4 then
            local record = buddy._yuna_bond.players[p.userid]
            for i=1,5 do Bond.Returned(buddy, p) end
            assert(feed(buddy,p,"fishmeat") and feed(buddy,p,"fishmeat"))
            assert(feed(buddy,p,"meat") and feed(buddy,p,"meat"))
            local follower = buddy.components.follower
            follower.leader = p
            local tick = buddy._yuna_care_task.fn
            for i=1,12 do tick(buddy) end
            follower.leader = nil
            assert(record.trust==80 and record.today.points==20 and not buddy._yuna_bond.owner)
        else
            local record = buddy._yuna_bond.players[p.userid]
            for i=1,5 do Bond.Returned(buddy, p) end
            assert(feed(buddy,p,"fishmeat") and feed(buddy,p,"fishmeat"))
            assert(feed(buddy,p,"meat") and feed(buddy,p,"meat"))
            assert(Bond.Pet({doer=p,target=buddy}))
            assert(record.trust==100 and record.today.points==20)
            assert(buddy._yuna_bond.owner==p.userid)
            assert(buddy:HasTag("yuna_pettable"))
        end
        assert(buddy:HasTag("yuna_catcoon_bonding"))
        assert(p:TargetForceAttackOnly(buddy))
    end
    local stranger=neutral_catcoon()
    assert(not stranger:HasTag("yuna_catcoon_bonding") and not p:TargetForceAttackOnly(stranger))
    do
        local Companion=require("yuna_catcoon_companion")
        local wild=neutral_catcoon()
        Bond.Returned(wild,p)
        local collar=entity("yuna_catcoon_collar")
        collar.components.inventoryitem={GetGrandOwner=function() return p end}
        local said
        p.components.talker={Say=function(_,msg) said=msg end}
        wild.IsNear, wild._yuna_den_home = yes, nil
        local old_actions=ACTIONS
        ACTIONS={YUNA_FIT_COLLAR={}}
        local acts={}
        Companion.CollectFit(collar,p,wild,acts,true)
        assert(#acts==1 and acts[1]==ACTIONS.YUNA_FIT_COLLAR)
        local old_companions=TheWorld._yuna_companions
        TheWorld._yuna_companions={}
        assert(Companion.Fit({target=wild,doer=p,invobject=collar}))
        assert(not collar.removed and said and said:find("2/100",1,true))
        TheWorld._yuna_companions=old_companions
        ACTIONS=old_actions
    end
    assert(buddy.components.follower.leader==p and buddy.hairball_friend_interval==480)
    assert(not feed(buddy,other,"meat"))
    local data = {}
    buddy:OnSave(data)
    buddy:PushEvent("onremove")
    buddy=neutral_catcoon()
    buddy:OnLoad(data)
    local record=buddy._yuna_bond.players[p.userid]
    assert(record.trust==100 and buddy._yuna_bond.owner==p.userid)
    den:PushEvent("childgoinghome",{child=buddy})
    assert(TheWorld._yuna_companions[p.userid]==den and not buddy._yuna_bond)
    local rival=neutral_catcoon()
    Bond.Returned(rival,p)
    rival._yuna_bond.players[p.userid].trust=98
    Bond.Returned(rival,p)
    assert(not rival._yuna_bond.owner and rival._yuna_bond.players[p.userid].trust==99)
    buddy=neutral_catcoon()
    spawner.onspawned(den,buddy)
    assert(TheWorld._yuna_companions[p.userid]==buddy and not den._yuna_bond)
    buddy.IsNear, buddy.IsAsleep, buddy.ForceFacePoint = yes, no, noop
    buddy.sg.GoToState=noop
    buddy.components.locomotor.Clear=noop
    buddy.components.combat.DropTarget=function(self) self.target=nil end
    buddy:PushEvent("attacked",{attacker=p})
    assert(record.trust==85)
    TheWorld.state.cycles=11
    for _, fn in ipairs(buddy.watched.cycles or {}) do fn(buddy, 11) end
    assert(buddy:HasTag("yuna_pettable"))
    local hound=entity("hound")
    hound:AddTag("monster")
    buddy.components.combat.target=hound
    assert(not Bond.Pet({doer=p,target=buddy}) and buddy.components.combat.target==hound)
    local rabbit=entity("rabbit")
    rabbit:AddTag("smallcreature")
    buddy.components.combat.target=rabbit
    assert(Bond.Pet({doer=p,target=buddy}))
    assert(buddy:HasTag("yuna_pettable"))
    assert(Bond.Pet({doer=p,target=buddy}))
    assert(not buddy.components.combat.target)
    assert(record.trust==89 and buddy:HasTag("yuna_pettable"))
    assert(Bond.Pet({doer=p,target=buddy}))
    assert(record.trust==91 and record.today.pet==3 and record.today.points==6 and not buddy:HasTag("yuna_pettable"))
    assert(Bond.Pet({doer=p,target=buddy}))
    assert(record.trust==91 and record.today.pet==3 and record.today.points==6 and not buddy:HasTag("yuna_pettable"))
    local follower=buddy.components.follower
    follower.leader=p
    follower.StopFollowing=function(self) self.leader=nil end
    local tick=buddy._yuna_care_task.fn
    for i=1,24 do tick(buddy) end
    assert(record.trust==95)
    age=3*480
    tick(buddy)
    assert(record.trust==95)
    assert(follower.leader==p and not buddy._yuna_homebound)
    age=5*480
    tick(buddy)
    tick(buddy)
    assert(record.trust==91)
    do
        local Companion = require("yuna_catcoon_companion")
        local profile = {name="Teste",order="follow",hunt=false}
        buddy._yuna_bond.collar=profile
        buddy.components.named={SetName=function(_,name) buddy.name=name end}
        buddy.components.sleeper={IsAsleep=no}
        buddy.components.homeseeker={home=den}
        do
            local L=require("yuna_strings")
            local prev_get,prev_send=GetClientModRPC,SendModRPCToClient
            local called=false
            den.lives_left=6
            GetClientModRPC=function(mod,key) assert(mod=="yuna_catcoon") return key end
            SendModRPCToClient=function(key,id,guid,trust,care,hungry,personality,name,order,hunt,points,lives,level,xp,next_xp,hp,max_hp,can_pet)
                assert(key=="menu" and id==p.userid and guid==buddy.GUID)
                assert(trust==91 and care==0 and not hungry and name=="Teste" and hunt=="peace")
                assert(points==10 and lives==6 and level==1 and xp==0 and next_xp==32 and hp<=max_hp and max_hp==200)
                assert(can_pet==false)
                called=true
            end
            assert(Companion.Menu({doer=p,target=buddy}) and called)
            assert(Companion.IsWaitingForMenu(buddy))
            Companion.Command(p,buddy.GUID,"close")
            assert(not Companion.IsWaitingForMenu(buddy))
            assert(Companion.Menu({doer=p,target=buddy}) and Companion.IsWaitingForMenu(buddy))
            local saved_now=now
            now=now+30
            assert(not Companion.IsWaitingForMenu(buddy))
            now=saved_now
            assert(not Companion.Menu({doer=other,target=buddy}))
            -- Invalid/removed host while menu is open must never crash on check or stale RPC.
            do
                local dead = { valid = false, _yuna_menu_wait = { player = p, until_time = now + 30 }, IsValid = no }
                assert(not Companion.IsWaitingForMenu(dead) and dead._yuna_menu_wait == nil)
                local stale = buddy.GUID + 99999
                for _, cmd in ipairs({ "follow", "stay", "home", "free", "pet", "name", "close" }) do
                    Companion.Command(p, stale, cmd, "Ghost")
                end
            end
            -- Stability regressions: old save fields, nil aura observer, and death during duel retreat.
            assert(Bond.CheckCare(p,{trust=100})==100)
            Bond.Restore(buddy,{owner=p.userid,players={[p.userid]={trust=100}}})
            assert(buddy._yuna_bond.gift_due~=nil)
            local fake_aura={}
            buddy.components.sanityaura=fake_aura
            local prev_sleeper=buddy.components.sleeper
            local prev_combat=buddy.components.combat
            buddy.components.combat={targetfn=noop,CalcDamage=function() return 25 end,SetTarget=noop,DoAttack=noop,DropTarget=noop}
            buddy.components.sleeper={IsAsleep=no,WakeUp=noop,SetSleepTest=noop}
            buddy.AddComponent=noop
            Companion.Attach(buddy)
            buddy._yuna_menu_wait={player=p,until_time=now+30}
            assert(Companion.IsWaitingForMenu(buddy))
            buddy:PushEvent("yuna_catcoon_retreat")
            assert(not Companion.IsWaitingForMenu(buddy))
            assert(buddy.components.sanityaura.aurafn(buddy,nil)==0)
            local foe=entity("spider")
            foe:AddTag("monster")
            foe.components.health={currenthealth=100,maxhealth=100,IsDead=no}
            buddy._yuna_duel_target=foe
            local queued_flee
            local old_dotask=buddy.DoTaskInTime
            buddy.DoTaskInTime=function(_,_,fn) queued_flee=fn end
            buddy.components.health.currenthealth=10
            buddy.components.combat.keeptargetfn(buddy,foe)
            buddy._yuna_bond=nil
            if queued_flee then queued_flee(buddy) end
            buddy.DoTaskInTime=old_dotask
            buddy.components.combat,buddy.components.sleeper=prev_combat,prev_sleeper
            -- Re-attach Bond restore for remaining assertions.
            buddy._yuna_show_name=net()
            Bond.Restore(buddy,{owner=p.userid,gift_due=480,collar=profile,players={[p.userid]=record}})
            buddy._yuna_show_name=nil
            GetClientModRPC,SendModRPCToClient=prev_get,prev_send
            local look=buddy.components.inspectable.getspecialdescription
            local previous_random, previous_time=math.random,now
            local rolls={.1,.6,.1,.6,.1,.9,.1,.3,.1}
            math.random=function() return assert(table.remove(rolls,1)) end
            p._yuna_catcoon_remark_at=nil
            assert(look(buddy,p)==L.bond_loyal)
            assert(look(buddy,p)==nil)
            record.trust=15
            now=now+18
            assert(look(buddy,p)==L.bond_resentful)
            buddy.components.sleeper.IsAsleep=yes
            now=now+18
            assert(look(buddy,p)==L.bond_sleep)
            now=now+18
            assert(look(buddy,p)==nil and look(buddy,p)==nil)
            buddy.components.sleeper.IsAsleep=no
            record.trust=91
            now=now+18
            assert(look(buddy,p)==L.bond_hello)
            local said
            local old=p.components.talker
            p.components.talker={Say=function(_,value) said=value end}
            assert(Bond.Pet({doer=p,target=buddy}) and said==nil)
            now=now+18
            assert(Bond.Pet({doer=p,target=buddy}) and said==L.bond_pet_purr)
            p.components.talker,p._yuna_catcoon_remark_at=old,nil
            math.random,now=previous_random,previous_time
            print("OK: Catcoon panel gain and lives, private owner stats and contextual dialogue")
        end
        local make, dedicated, master = CreateEntity, TheNet.IsDedicated, TheWorld.ismastersim
        local count=0
        CreateEntity=function()
            count=count+1
            local item=entity("label")
            item.entity.AddTransform, item.entity.AddLabel=noop,noop
            item.entity.SetParent=function(_,e) assert(e==buddy.entity) end
            item.Label={SetFont=noop, SetFontSize=noop, SetColour=noop, SetUIOffset=noop,
                SetWorldOffset=function(_,x,y,z) assert(x==0 and y>1.5 and z==0) end,
                SetText=function(t,v) t.text=v end, Enable=function(t,v) t.enabled=v end}
            return item
        end
        function buddy:GetBasicDisplayName() return "filtered "..self.name end
        TheNet.IsDedicated,TheWorld.ismastersim=no,true
        Companion.InitNameplate(buddy)
        Companion.Refresh(buddy)
        Companion.Refresh(buddy)
        local label=buddy._yuna_nameplate.Label
        assert(count==1 and label.enabled and label.text=="filtered Teste")
        buddy._yuna_pilot=p
        buddy:PushEvent("yuna_pilot_changed")
        assert(not label.enabled)
        buddy._yuna_pilot=nil
        buddy:PushEvent("yuna_pilot_changed")
        assert(label.enabled)
        profile.name=nil
        Companion.Refresh(buddy)
        assert(not label.enabled)
        profile.name="Teste"
        Companion.Refresh(buddy)
        assert(count==1 and label.enabled)
        -- Remote clients get the replicated visibility, name and author separately.
        TheWorld.ismastersim=false
        local client=entity("catcoon")
        client.entity=buddy.entity
        client.GetBasicDisplayName=buddy.GetBasicDisplayName
        Companion.InitNameplate(client)
        assert(not client._yuna_nameplate)
        client.name="Teste"
        client._yuna_show_name:set(true)
        client:PushEvent("yuna_showname_dirty")
        local remote=client._yuna_nameplate.Label
        assert(remote.text=="filtered Teste" and remote.enabled)
        client.name="Luna"
        client:PushEvent("namedirty")
        assert(remote.text=="filtered Luna" and count==2)
        client._yuna_show_name:set(false)
        client:PushEvent("yuna_showname_dirty")
        assert(not remote.enabled)
        CreateEntity,TheNet.IsDedicated,TheWorld.ismastersim=make,dedicated,master
        local oldnear=buddy.IsNear
        buddy.IsNear=function(_,_,range) return range>=12 end
        local chosen=string.rep("á",32)
        rpc.command(p,buddy.GUID,"name","  "..chosen.."  ")
        assert(profile.name==chosen)
        rpc.command(p,buddy.GUID,"name",chosen.."X")
        rpc.command(other,buddy.GUID,"name","No")
        assert(profile.name==chosen)
        rpc.command(p,buddy.GUID,"name","Teste")
        rpc.command(p,buddy.GUID,"stay")
        assert(profile.order=="follow" and profile.name=="Teste")
        buddy.IsNear=oldnear
        rpc.command(other,buddy.GUID,"stay")
        assert(profile.order=="follow")
        rpc.command(p,buddy.GUID,"stay")
        tick(buddy)
        assert(profile.order=="stay" and not buddy._yuna_homebound)
        rpc.command(p,buddy.GUID,"hunt")
        assert(profile.hunt)
        p._yuna_stance_at=nil
        rpc.command(p,buddy.GUID,"peace")
        assert(not profile.hunt)
        rpc.command(p,buddy.GUID,"home")
        tick(buddy)
        assert(profile.order=="home" and buddy._yuna_homebound and not follower.leader)
        -- The visited stump transfers the live animal without childgoinghome.
        local room=require("yuna_catcoon_burrow")
        local exit=entity("yuna_burrow_exit")
        exit.hole,exit.cx,exit.cz=den,0,0
        local oldspawner=den.components.childspawner
        den.lives_left=5
        den.CacheItemsAtHome=noop
        local sp={inst=den,childrenoutside={[buddy]=true},childreninside=0,spawning=true,
            SetOccupiedFn=function(self,fn) self.onoccupied=fn end,GoHome=noop}
        den.components.childspawner=sp
        room.Open(exit,function(e,c) e.resident=c c._yuna_den_home=e end)
        buddy.components.health.currenthealth=buddy.components.health.maxhealth
        assert(sp:GoHome(buddy))
        assert(not buddy._yuna_homebound and profile.order=="free" and exit.resident==buddy)
        local rt=require("yuna_catcoon_routine")
        local left=rt.Wait(buddy._yuna_bond)
        assert(left>=15 and left<=30)
        rt.Arrive(buddy._yuna_bond)
        assert(rt.Wait(buddy._yuna_bond)==left)
        rpc.command(p,buddy.GUID,"name","Through wall")
        assert(profile.name=="Teste")
        -- IsNear returns true here. A delayed menu still cannot cross rooms.
        rpc.command(p,buddy.GUID,"stay")
        assert(profile.order=="free")
        p._yuna_burrow=exit
        rpc.command(p,buddy.GUID,"home")
        assert(not buddy._yuna_homebound and profile.order=="free")
        rpc.command(p,buddy.GUID,"stay")
        assert(profile.order=="stay" and not room.CanLeave(exit,buddy))
        rpc.command(p,buddy.GUID,"follow")
        assert(room.CanLeave(exit,buddy))
        buddy._yuna_den_home=nil
        assert(profile.hunt)
        rpc.command(p,buddy.GUID,"peace")
        assert(profile.hunt)
        p._yuna_burrow=nil
        Ents[buddy.GUID]=nil
        rpc.command(p,buddy.GUID,"home")
        Ents[buddy.GUID]=buddy
        assert(profile.order=="follow")
        room.Close(exit,sp)
        den.components.childspawner=oldspawner
        rpc.command(p,buddy.GUID,"follow")
        print("OK: Catcoon home order, indoor stay and late panel commands in both directions")
        tick(buddy)
        assert(profile.order=="follow" and not buddy._yuna_homebound and follower.leader==p)
        assert(record.fed==0 and record.trust==91)
        rpc.command(p,buddy.GUID,"free")
        assert(not follower.leader and profile.order=="free")
        assert(feed(buddy,p,"monstermeat") and not follower.leader)
        assert(feed(buddy,p,"smallmeat_dried"))
        assert(feed(buddy,p,"meat"))
        assert(feed(buddy,p,"fishmeat"))
        assert(not follower.leader)
        rpc.command(p,buddy.GUID,"follow")
        buddy.components.homeseeker=nil
        buddy._yuna_bond.collar=nil
        Companion.Refresh(buddy)
        assert(not buddy._yuna_show_name:value() and not buddy:HasTag("yuna_collared"))
    end
    assert(feed(buddy,p,"fishmeat") and follower.leader==p and record.fed==age)
    -- Tamed Catcoon at 100 trust keeps petting available up to the daily pet cap (3).
    do
        local prev_cycle = TheWorld.state.cycles
        local fresh = neutral_catcoon()
        fresh.IsNear, fresh.IsAsleep, fresh.ForceFacePoint = yes, no, noop
        local pet_state
        fresh.sg.GoToState = function(_, st) pet_state = st end
        fresh.components.locomotor.Clear = noop
        fresh.components.combat.DropTarget = noop
        TheWorld.state.cycles = prev_cycle + 10
        local rec = { trust = 100, fed = age }
        Bond.Restore(fresh, { owner = p.userid, players = { [p.userid] = rec }, gift_due = 100000 })
        assert(fresh:HasTag("yuna_pettable") and Bond.CanPetGain(fresh, rec))
        assert(Bond.Pet({ doer = p, target = fresh }) and pet_state == "pawground")
        assert(fresh:HasTag("yuna_pettable") and Bond.CanPetGain(fresh, rec))
        assert(Bond.Pet({ doer = p, target = fresh }) and pet_state == "pawground")
        assert(fresh:HasTag("yuna_pettable") and Bond.CanPetGain(fresh, rec))
        assert(Bond.Pet({ doer = p, target = fresh }) and pet_state == "pawground")
        assert(not fresh:HasTag("yuna_pettable") and not Bond.CanPetGain(fresh, rec))
        -- Below 40 Trust, petting triggers hiss instead of pawground.
        TheWorld.state.cycles = prev_cycle + 11
        rec.trust = 39
        assert(Bond.Pet({ doer = p, target = fresh }) and pet_state == "hiss")
        rec.trust = 40
        assert(Bond.Pet({ doer = p, target = fresh }) and pet_state == "pawground")
        TheWorld.state.cycles = prev_cycle
    end
    local fade
    local soul = entity("yuna_catcoon_lost_soul")
    soul.Transform.SetPosition = noop
    local spawn = SpawnPrefab
    SpawnPrefab = function(name)
        if name == soul.prefab then return soul end
        assert(name == "yuna_catcoon_spirit_fx")
        return {
            Transform = { SetPosition = noop },
            FadeOut = function(_, seconds) fade = seconds end,
        }
    end
    assert(feed(buddy,p,"monstermeat") and feed(buddy,p,"smallmeat_dried"))
    buddy._yuna_bond.collar={name="Teste",order="free"}
    rpc.command(p,buddy.GUID,"name","  Lua de São João  ")
    assert(buddy._yuna_bond.collar.name=="Lua de São João")
    buddy:PushEvent("death")
    rpc.command(p,buddy.GUID,"name","Late")
    assert(soul._yuna_bond.collar.name=="Lua de São João" and not soul._yuna_bond.rest_until)
    print("OK: Catcoon rename before death and stale request after death")
    SpawnPrefab = spawn
    assert(fade == 1.6 and TheWorld._yuna_companions[p.userid] == soul and not buddy._yuna_bond)
    assert(soul._yuna_house.lives == 0 and soul._yuna_bond.players[p.userid].trust == record.trust)
    -- A homeless spirit still occupies this Yuna's only companion slot.
    TheWorld.state.cycles=TheWorld.state.cycles+1
    rival._yuna_bond.players[p.userid].trust=99
    Bond.Returned(rival,p)
    assert(rival._yuna_bond.players[p.userid].trust==99 and not rival._yuna_bond.owner)
    assert(TheWorld._yuna_companions[p.userid]==soul)
    TheWorld.state.cycles, TheWorld.state.time = cycles, time
    print("OK: Catcoon trust caps, care, petting, loss, persistence and exclusive ownership")
    TUNING.MIN_HAIRBALL_FRIEND_INTERVAL, TUNING.MAX_HAIRBALL_FRIEND_INTERVAL = min, max
end
TestCompanionProgress()
print("OK: three returns create temporary friendship, with individual trust preserved inside the stump")

-- A moved stump only releases its saved Catcoon. The natural refill and
-- wake-up paths must stay off even if a timer or another mod requests them.
do
    local Home = require("yuna_catcoon_home")
    local old_remove = RemoveFromRegrowthManager
    RemoveFromRegrowthManager = function(inst) inst.tracked = false end
    local function make_stump()
        local den = entity("catcoonden")
        den.OnLoad, den.OnSave = noop, noop
        den.lives_left, den.tracked = 5, true
        local spawner = {
            childreninside=1, childrenoutside={}, regening=true, spawning=true,
            StopRegen=function(self) self.regening=false end,
            StopSpawning=function(self) self.spawning=false end,
            StartSpawning=function(self) self.spawning=true end,
            SetMaxChildren=function(self,n) self.childreninside=n end,
            SetSpawnedFn=function(self,fn) self.onspawned=fn end,
            CanSpawn=yes,
        }
        den.components.childspawner=spawner
        Home.AttachStump(den)
        return den,spawner
    end
    local function restored(state)
        local den, spawner = make_stump()
        den:OnLoad({yuna_house=state})
        return den, spawner
    end
    local den,s = restored({owner="Yuna1", seed=123})
    assert(not den.tracked and not s:CanSpawn())
    den._yuna_bond = {owner="Yuna2"}
    assert(not s:CanSpawn())
    den._yuna_bond.owner="Yuna1"
    assert(s:CanSpawn())
    s.childrenoutside[1]=true
    assert(not s:CanSpawn())
    s.childrenoutside[1]=nil
    den._yuna_bond=nil
    s.onchildkilledfn(den)
    assert(not s:CanSpawn() and den.lives_left==4 and not s.spawning)
    local data={}
    den:OnSave(data)
    assert(data.yuna_house.seed==123 and data.yuna_house.empty)
    den,s=restored(data.yuna_house)
    s:StartRegen()
    s:DoRegen()
    assert(not s.regening and not s:CanSpawn() and s.childreninside==0)
    -- The native spawner may receive the death before the bond listener.
    local old_cycles, old_time, spawn = TheWorld.state.cycles, TheWorld.state.time, SpawnPrefab
    TheWorld.state.cycles, TheWorld.state.time = 12, .25
    SpawnPrefab = function(name) assert(name=="yuna_catcoon_spirit_fx") end
    den,s=restored({owner="Yuna1", seed=123})
    local cat=entity("catcoon")
    cat._yuna_bond={owner="Yuna1",gift_due=0,players={Yuna1={trust=85}},
        collar={name="Luna",order="stay"}}
    s.childreninside=0
    s.onchildkilledfn(den,cat)
    assert(den.lives_left==4 and den._yuna_house.spirit and den._yuna_house.return_at==13.25*480)
    assert(den._yuna_bond.collar.name=="Luna" and den._yuna_bond.players.Yuna1.trust==75)
    Home.CatDied(cat)
    assert(den.lives_left==4 and not s:CanSpawn())
    local Bond = require("yuna_catcoon_bond")
    local Progress = require("yuna_catcoon_progress")
    den.components.activatable = {}
    den._yuna_bond.level = 5
    local return_task = assert(den._yuna_soul_task)
    return_task.fn(den)
    assert(den._yuna_house.spirit and den._yuna_bond.stored_hp == nil)
    TheWorld.state.cycles = 13
    return_task.fn(den)
    assert(not den._yuna_house.spirit and return_task.stopped and s:CanSpawn())
    near(den._yuna_bond.stored_hp, 220)
    local returned = entity("catcoon")
    returned._yuna_bond = den._yuna_bond
    returned.components.health:SetMaxHealth(150)
    Progress.Apply(returned)
    near(returned.components.health.currenthealth, 220)
    assert(returned._yuna_bond.stored_hp == nil)
    local strings = require("yuna_strings")
    local old_map, old_sim = TheWorld.Map, TheSim
    local dens_enabled = TUNING.CATCOONDEN_ENABLED
    TheWorld.Map = { GetPlatformAtPoint = noop, IsPassableAtPoint = yes, IsOceanAtPoint = no }
    TUNING.CATCOONDEN_ENABLED = true
    local owner = entity("yuna")
    owner.IsNear = yes
    local spoken
    owner.components.talker = { Say = function(_, text) spoken = text end }
    local function kit(builder)
        local item = entity("yuna_catcoon_kit")
        item._builderid = builder.userid
        item.GetPosition = function() return { x = 17, z = 8 } end
        return item
    end
    local shell
    TheSim = { FindEntities = function()
        return shell and { shell } or {}
    end }
    SpawnPrefab = function(name)
        if name == "catcoonden" then
            local stump = make_stump()
            stump.components.activatable = {}
            return stump
        elseif name == "yuna_catcoon_lost_soul" then
            local soul = entity(name)
            soul.Transform.SetPosition = noop
            return soul
        end
        assert(name == "yuna_catcoon_spirit_fx")
    end
    local function dead_companion(origin)
        local resident = entity("catcoon")
        resident._yuna_bond = {
            owner = owner.userid, gift_due = 0, origin_stump = origin,
            players = { [owner.userid] = { trust = 100 } },
            collar = { name = "Teste", order = "stay" },
        }
        TheWorld._yuna_companions[owner.userid] = resident
        Home.CatDied(resident)
        assert(not resident._yuna_bond)
        return assert(TheWorld._yuna_companions[owner.userid])
    end

    local previous_players, old_sanity = AllPlayers, owner.components.sanity
    local sanity_cost=0
    owner.components.sanity={ DoDelta=function(_,delta) sanity_cost=sanity_cost+delta end }
    AllPlayers={owner}
    local soul = dead_companion(nil)
    assert(sanity_cost==-5)
    owner.components.sanity, AllPlayers=old_sanity,previous_players
    assert(soul.prefab == "yuna_catcoon_lost_soul" and soul._yuna_house.lives == 0)
    assert(soul._yuna_bond.collar.name == "Teste" and soul._yuna_bond.players[owner.userid].trust == 90)
    TheWorld.state.cycles = TheWorld.state.cycles + 2
    local foreign = kit(entity("yuna"))
    assert(Home.Start({ doer = owner, target = foreign }))
    assert(spoken == strings.move_invalid and foreign:IsValid() and soul:IsValid())

    local placed = kit(owner)
    assert(Home.Start({ doer = owner, target = placed }))
    local rebuilt = assert(TheWorld._yuna_companions[owner.userid])
    assert(rebuilt.prefab == "catcoonden" and not placed:IsValid() and not soul:IsValid())
    assert(rebuilt._yuna_bond.collar.name == "Teste" and rebuilt.lives_left == 0)
    assert(rebuilt._yuna_house.rehouse_at == (TheWorld.state.cycles + TheWorld.state.time) * 480 + 30)
    assert(not rebuilt:HasTag("yuna_catcoon_needs_rite") and rebuilt.components.childspawner.childreninside == 0)
    TheWorld.state.time = TheWorld.state.time + 29 / 480
    local timer = assert(rebuilt._yuna_soul_task)
    timer.fn(rebuilt)
    assert(not rebuilt:HasTag("yuna_catcoon_needs_rite"))
    TheWorld.state.time = TheWorld.state.time + 2 / 480
    timer.fn(rebuilt)
    assert(rebuilt:HasTag("yuna_catcoon_needs_rite") and not rebuilt._yuna_house.rehouse_at and timer.stopped)
    Bond.Forget(rebuilt)

    shell = entity("yuna_abandoned_stump")
    shell._yuna_origin_owner = owner.userid
    local original = dead_companion({ x = 2, z = 3 })
    assert(original.prefab == "catcoonden" and original._yuna_house.spirit and not shell:IsValid())
    local extra = kit(owner)
    assert(Home.Start({ doer = owner, target = extra }))
    assert(spoken == strings.move_spirit_housed and extra:IsValid())
    assert(TheWorld._yuna_companions[owner.userid] == original and original._yuna_bond.collar.name == "Teste")
    Bond.Forget(original)
    TheWorld.Map, TheSim, TUNING.CATCOONDEN_ENABLED = old_map, old_sim, dens_enabled
    SpawnPrefab = spawn
    TheWorld.state.cycles, TheWorld.state.time = old_cycles, old_time
    RemoveFromRegrowthManager=old_remove
end
print("OK: bonded stumps, homeless spirit, rebuild after two days, arrival gate and original-stump feedback")

-- A non-death removal must restore the right spirit and leave no stale control.
do
    local spawn = SpawnPrefab
    SpawnPrefab = function(name)
        if name == "yuna_possession_marker" then
            local marker = entity(name)
            marker.AttachToHost = noop
            return marker
        end
        local inst = spawn(name)
        if name == "yuna_spirit" then
            inst.Physics.Teleport = function(_, x, _, z) place(inst, x, z) end
        end
        return inst
    end

    for _, kind in ipairs({ "onremove", "missing_event", "enterlimbo" }) do
        local pilot = create()
        place(pilot, 0, 0)
        pilot.sg:GoToState("yuna_projection")
        local session = pilot._projection
        local host = fighting_animal(1, 1)
        Spirit.Possess(pilot, session.seq, host)
        assert(session.animal == host)
        local hp, marker, seq = pilot.components.health.currenthealth, session.possession_marker, session.seq
        hurt(host, 20)
        place(host, 7, 3)
        session.task.fn(pilot)
        if kind == "onremove" then
            place(host, 8, 3)
            host.RestartBrain = function() error("restarted brain during removal") end
            host:PushEvent("onremove")
            host:Remove()
        elseif kind == "missing_event" then
            host:Remove()
            session.task.fn(pilot)
        else
            host.IsInLimbo = yes
            place(host, 0, 0)
            host:PushEvent("enterlimbo")
        end
        local spirit = session.vessel
        assert(pilot._projection == session and spirit.prefab == "yuna_spirit")
        near(spirit.worldx, kind == "onremove" and 8 or 7)
        near(spirit.worldz, 3)
        assert(session.seq ~= seq and session.animal == nil and host._yuna_pilot == nil)
        assert(not marker:IsValid() and pilot.components.health.currenthealth == hp)
        Spirit.Drive(pilot, session.seq, 90, false)
        session.task.fn(pilot)
        assert(spirit.Physics.motor == 7)
        Spirit.Return(pilot, false)
    end

    local ghost = create(nil, true)
    place(ghost, 0, 0)
    ghost.Transform.SetPosition = function(_, x, _, z) place(ghost, x, z) end
    local host = fighting_animal(1, 0)
    Spirit.Possess(ghost, 0, host)
    local session = ghost._projection
    assert(session.animal == host)
    place(host, 9, 3)
    host:PushEvent("onremove")
    host:Remove()
    assert(ghost._projection == nil and ghost:HasTag("playerghost") and not ghost:HasTag("NOCLICK"))
    assert(ghost.sg.currentstate.name == "appear" and host._yuna_pilot == nil)
    near(ghost.worldx, 9)
    near(ghost.worldz, 3)
    SpawnPrefab = spawn
end
print("OK: host removal restores spirit control at the last position without spirit shock")

-- A blink must not send a locomote/stop event or restart the host's clip.
do
    local old_map,old_spawn,old_degrees=TheWorld.Map,SpawnPrefab,DEGREES
    DEGREES=math.pi/180
    local pilot=create()
    place(pilot,0,0)
    pilot.sg:GoToState("yuna_projection")
    local trip=pilot._projection
    place(trip.vessel,0,0)
    local host=fighting_animal(1,0)
    Spirit.Possess(pilot,trip.seq,host)
    assert(trip.animal==host)
    local hp,l=host.components.health,host.components.locomotor
    hp.IsInvincible=function(self)return self.invincible end
    hp.SetInvincible=function(self,value)self.invincible=value end
    host.Physics.Teleport=function(_,x,y,z)host.worldx,host.worldz=x,z end
    local stop=l.Stop
    l.Stop=function()error("blink interrupted movement")end
    local trails=0
    SpawnPrefab=function(name)
        assert(name=="yuna_blink_fx")
        return {DoBlink=function(_,x,y,z,dx,dz)
            near(x,1) near(z,0) near(dx,0) near(dz,-3.5)
            trails=trails+1
        end}
    end
    local mana=pilot:GetYunaMana()
    TheWorld.Map={IsPassableAtPoint=no}
    Skills.Dodge(pilot,90)
    assert(trails==0 and pilot:GetYunaMana()==mana)
    TheWorld.Map.IsPassableAtPoint=function(_,x,y,z)return z>=-4 end
    Spirit.Drive(pilot,trip.seq,90,false,nil,true)
    Skills.Dodge(pilot,90)
    Skills.Dodge(pilot,90)
    near(host.worldz,-3.5)
    near(pilot:GetYunaMana(),mana-20)
    near(pilot._yuna_dodge_cd,now+4)
    assert(trails==1 and trip.sprinting and trip.direction==90 and hp.invincible)
    near(trip.blink_iframe_task.delay,.4)
    trip.blink_iframe_task.fn(host)
    assert(not hp.invincible)
    l.Stop=stop
    TheWorld.Map,SpawnPrefab,DEGREES=old_map,old_spawn,old_degrees
    Spirit.Return(pilot,false)
end
print("OK: blink preserves movement, checks terrain, matches trail to landing and respects mana, cooldown and immunity")

-- The player's Blink uses the same trail and range as the host while
-- obeying DST's ground obstruction and room boundary checks.
do
    local old_map,old_spawn,old_degrees=TheWorld.Map,SpawnPrefab,DEGREES
    local old_teleport,old_vector=IsTeleportingPermittedFromPointToPoint,Vector3
    DEGREES=math.pi/180
    Vector3=function(x,y,z)return {x=x,y=y,z=z} end
    local yuna=create()
    place(yuna,2,2)
    yuna.Physics.Teleport=function(_,x,y,z)yuna.worldx,yuna.worldz=x,z end
    local health=yuna.components.health
    health.invincible=true
    health.SetInvincible=function(self,enabled) self.invincible=enabled end
    local locomotor=yuna.components.locomotor
    locomotor.HasDestination=no
    locomotor.Stop=function()error("blink interrupted direct movement")end
    local prediction_updates=0
    local old_remote_point=true
    yuna.components.playercontroller={
        OnRemoteStopWalking=function()
            near(yuna.worldx,2)
            old_remote_point=false
        end,
        OnRemotePredictWalking=function(self,x,z) self.predicted_x,self.predicted_z=x,z end,
        OnRemoteDragWalking=function(self,x,z) self.drag_x,self.drag_z=x,z end,
        RemotePausePrediction=function(_,frames)
            assert(frames==2 and not old_remote_point)
            near(yuna.worldx,5.5)
            prediction_updates=prediction_updates+1
        end,
    }
    local blocked=true
    TheWorld.Map={
        IsPassableAtPoint=yes,
        IsGroundTargetBlocked=function(_,pt)return blocked or pt.x>7 end,
    }
    IsTeleportingPermittedFromPointToPoint=function(x,y,z,tx,ty,tz)return tx<=6 end
    local trails=0
    SpawnPrefab=function(name)
        assert(name=="yuna_blink_fx")
        return {DoBlink=function(_,x,y,z,dx,dz)
            near(x,2) near(z,2) near(dx,3.5) near(dz,0)
            trails=trails+1
        end}
    end
    local mana=yuna:GetYunaMana()
    Skills.Dodge(yuna,0)
    assert(yuna._yuna_dodge_cd==nil and yuna:GetYunaMana()==mana and trails==0 and old_remote_point)
    blocked=false
    yuna:AddTag("yuna_quadruped")
    yuna.sg.currentstate.name="yuna_feral_run"
    Skills.Dodge(yuna,0)
    near(yuna.worldx,5.5)
    assert(yuna.sg.currentstate.name=="yuna_feral_run" and yuna:HasTag("yuna_quadruped"))
    assert(health.invincible and trails==1 and prediction_updates==1)
    local controller=yuna.components.playercontroller
    controller:OnRemotePredictWalking(2,2,false,false,nil)
    controller:OnRemoteDragWalking(3,2)
    assert(controller.predicted_x==nil and controller.drag_x==nil)
    controller:OnRemotePredictWalking(5,2,false,false,{IsValid=yes,
        entity={LocalToWorldSpace=function(_,x,y,z)return x+1,y,z end}})
    near(controller.predicted_x,5)
    controller:OnRemoteDragWalking(7,2)
    near(controller.drag_x,7)
    near(yuna:GetYunaMana(),mana-20)
    near(yuna._yuna_dodge_cd,now+4)
    now=now+.21
    controller:OnRemotePredictWalking(2,2,false,false,nil)
    near(controller.predicted_x,2)
    local protection=yuna._yuna_blink_protection
    near(protection.blink_iframe_task.delay,.4)
    protection.blink_iframe_task.fn(yuna)
    assert(health.invincible and protection.blink_iframe_task==nil)
    local ready_task=yuna._yuna_blink_ready_task
    assert(ready_task)
    near(ready_task.delay,4)
    local ready_fx,ready_parent=0,nil
    SpawnPrefab=function(name)
        assert(name=="yuna_blink_ready_fx")
        ready_fx=ready_fx+1
        return {entity={SetParent=function(_,parent) ready_parent=parent end},Transform={SetPosition=noop}}
    end
    yuna._projection={}
    ready_task.fn(yuna)
    assert(ready_fx==0 and yuna._yuna_blink_ready_task==nil)
    yuna._projection=nil
    ready_task.fn(yuna)
    assert(ready_fx==1 and ready_parent==yuna.entity)
    TheWorld.Map,SpawnPrefab,DEGREES=old_map,old_spawn,old_degrees
    IsTeleportingPermittedFromPointToPoint,Vector3=old_teleport,old_vector
end
print("OK: the player's blink keeps the feral run, checks obstructions and teleport limits, and retains existing invincibility")

do
    local original_player, dedicated, master = ThePlayer, TheNet.IsDedicated, TheWorld.ismastersim
    local blink=require("yuna_blink")
    local client=entity("yuna")
    place(client,4,0)
    local loop={AddPostUpdateFn=function(self,fn)self.update=fn end,
        RemovePostUpdateFn=function(self,fn)assert(self.update==fn) self.update=nil end}
    local path_stops, walk_stops = 0, 0
    client.components.updatelooper=loop
    client.components.locomotor={HasDestination=yes,
        Stop=function() path_stops=path_stops+1 end,Clear=noop}
    client.components.playercontroller={RemoteStopWalking=function()walk_stops=walk_stops+1 end}
    ThePlayer,TheNet.IsDedicated,TheWorld.ismastersim=client,no,false
    blink.AttachFacing(client)
    client._yuna_blink_angle:set(900)
    client:PushEvent("yunablinkangledirty")
    assert(client.rotation==90 and path_stops==1 and walk_stops==1)
    client.rotation=270
    loop.update(client)
    assert(client.rotation==90 and client.worldx==4)
    now=now+.21
    loop.update(client)
    assert(loop.update==nil)
    client:PushEvent("yunablinkangledirty")
    client:PushEvent("playerdeactivated")
    assert(loop.update==nil)
    ThePlayer,TheNet.IsDedicated,TheWorld.ismastersim=original_player,dedicated,master
end

do
    local skin_changes = 0
    local sleeve, underarm, cuff
    local visible = {}
    local anim = {
        Show = function(_, layer) visible[layer] = true end,
        Hide = function(_, layer) visible[layer] = false end,
        ShowSymbol = function(_, symbol) if symbol == "arm_lower_cuff" then cuff = "base" end end,
        HideSymbol = function(_, symbol) if symbol == "arm_lower_cuff" then cuff = nil end end,
        OverrideSymbol = function(_, symbol, build, source)
            assert(build == "yuna")
            if symbol == "arm_lower" then sleeve = source end
            if symbol == "arm_upper" or symbol == "arm_upper_skin" then underarm = source end
        end,
    }
    local env = setmetatable({
        require = function(name) assert(name == "components/skinner") end,
        table = { contains = function(values, item) return values[1] == item end },
        SKIN_TYPES_THAT_RECEIVE_CLOTHING = { "normal_skin" },
        ModManager = { IsModCharacterClothingSymbolExcluded = no },
        CLOTHING = {
            short_sleeves = { symbol_overrides = { "arm_upper", "torso" } },
            long_sleeves = { symbol_overrides = { "arm_upper", "arm_lower", "torso" } },
            sleeveless = { symbol_overrides = { "torso" } },
            bracelets = { symbol_overrides = { "arm_lower_cuff" } },
        },
        SetSkinsOnAnim = function(_, _, _, clothes)
            skin_changes = skin_changes + 1
            sleeve = clothes.body == "long_sleeves" and "long_sleeves" or nil
            underarm = nil
            if clothes.hand == "bracelets" then cuff = "bracelets" end
        end,
    }, { __index = _G })
    setfenv(assert(loadfile("yuna_nekomimi/scripts/yuna_clothing.lua")), env)()()
    env.SetSkinsOnAnim(anim, "yuna", "", { body = "short_sleeves", hand = "bracelets" })
    assert(sleeve == "yuna_bare_arm_lower" and underarm == "yuna_bare_arm_upper_skin" and cuff == "bracelets")
    assert(visible.yuna_feral_shirt == true and visible.yuna_feral_torso == false)
    env.SetSkinsOnAnim(anim, "yuna", "", { body = "long_sleeves" })
    assert(sleeve == "long_sleeves" and cuff == nil)
    env.SetSkinsOnAnim(anim, "yuna", "", { body = "sleeveless" })
    assert(sleeve == "yuna_bare_arm_lower" and underarm == "yuna_bare_arm_upper" and cuff == nil)
    env.SetSkinsOnAnim(anim, "yuna", "", {})
    assert(not sleeve and not underarm and cuff == "base")
    assert(visible.yuna_feral_shirt == false and visible.yuna_feral_torso == true)
    visible = {}
    env.SetSkinsOnAnim(anim, "yuna", "", { body = "short_sleeves" }, nil, "ghost_skin")
    assert(not sleeve and not underarm)
    env.SetSkinsOnAnim(anim, "wendy", "", { body = "short_sleeves" })
    assert(not sleeve and not underarm and skin_changes == 6 and next(visible) == nil)
end
print("OK: clothing arm layers follow the garment and wrist accessories")

-- Run the real stance hooks on both stategraphs. Keep the native idle state
-- so the next movement or attack remains responsive.
do
    local graphs = {}
    local rise
    local env = {
        GLOBAL = _G,
        AddStategraphState = function(name, state)
            assert(name == "wilson")
            rise = state
        end,
        AddStategraphPostInit = function(name, init)
            local graph = graphs[name] or { name = name, states = { run_monkey = {}, attack = {} } }
            graphs[name] = graph
            init(graph)
        end,
    }
    setfenv(assert(loadfile("yuna_nekomimi/scripts/yuna_feral.lua")), env)()
    local master = TheWorld.ismastersim
    for _, name in ipairs({"wilson", "wilson_client"}) do
        local player = create()
        local sg, anim = player.sg, player.AnimState
        TheWorld.ismastersim = name == "wilson"
        function anim:IsCurrentAnimation(clip) return self.clip == clip end
        function anim:PlayAnimation(clip, loop) self.clip, self.loop = clip, loop end
        function anim:PushAnimation(clip) self.queued = clip end
        function anim:GetCurrentAnimationLength() return .4 end
        function sg:SetTimeout(seconds) self.timeout = seconds end
        player.Transform.SetPredictedSixFaced = noop
        player.Transform.ClearPredictedFacingModel = noop
        player.components.locomotor.RunForward = noop
        player._yuna_quad:set(true)
        sg.statemem.ignoresandstorm = false
        sg.laststate = { name = "powerup" }
        anim.clip = "idle_loop"
        night_run_state(player, "idle")
        assert(anim.clip == "yuna_feral_idle" and anim.loop and not anim.queued)
        sg.laststate = { name = "run_stop" }
        anim.clip = "run_pst"
        night_run_state(player, "run_stop")
        assert(anim.clip == "yuna_feral_land")
        anim.clip = "idle_loop"
        night_run_state(player, "idle")
        assert(anim.clip == "yuna_feral_idle" and anim.loop and sg.timeout == nil)
        anim.clip = "sand_idle_loop"
        sg.statemem.sandstorm = true
        night_run_state(player, "idle")
        assert(anim.clip == "sand_idle_loop")
        sg.statemem = { normal = true }
        night_run_state(player, "run_start")
        assert(sg.currentstate.name == "yuna_feral_run")
        graphs[name].states.yuna_feral_run.onenter(player)
        assert(anim.clip == "yuna_feral_run" and anim.loop and sg.timeout == .4)
        TheWorld.ismastersim = master
    end
    local player = create()
    local sg, anim = player.sg, player.AnimState
    sg.currentstate.name = "idle"
    sg.statemem.ignoresandstorm = false
    function sg:SetTimeout(seconds) self.timeout = seconds end
    function anim:PlayAnimation(clip, loop) self.clip, self.loop = clip, loop end
    function anim:PushAnimation() error("queued a stance entry animation") end
    player._yuna_stamina_val = 14
    player:SetYunaQuadruped(true, true)
    assert(not player:HasTag("yuna_quadruped") and sg.currentstate.name == "idle")
    player._yuna_stamina_val = 15
    player:SetYunaQuadruped(true, true)
    assert(player:HasTag("yuna_quadruped") and sg.currentstate.name == "idle")
    assert(anim.clip == "yuna_feral_idle" and anim.loop)
    player:SetYunaQuadruped(false, true)
    assert(player.sg.currentstate.name == rise.name and not player:HasTag("yuna_quadruped"))
    player.sg:GoToState("run")
    player.sg.statemem.normal = true
    player:SetYunaQuadruped(true, true)
    assert(sg.currentstate.name == "yuna_feral_run")
    player.sg:GoToState("attack")
    player.sg.HasStateTag = function(_, tag) return tag == "attack" end
    player:SetYunaQuadruped(false, true)
    assert(player.sg.currentstate.name == "attack" and not player:HasTag("yuna_quadruped"))
end

-- A paused client can enter idle without replacing the last network frame.
-- The real stategraph synchronously broadcasts newstate on every transition.
do
    local player = create({ yuna_quad_up = true, yuna_stamina = 85 })
    assert(player._yuna_quad:value())
    local master = TheWorld.ismastersim
    TheWorld.ismastersim = false
    local sg, anim = player.sg, player.AnimState
    local entries = 0
    function anim:IsCurrentAnimation(name) return self.clip == name end
    function anim:PlayAnimation(name) self.clip = name end
    function sg:GoToState(name)
        entries = entries + 1
        assert(entries == 1, "recursive client state transition")
        night_run_state(player, name)
    end
    for _, tag in ipairs({"pausepredict", "nopredict"}) do
        player:AddTag(tag)
        for _, clip in ipairs({"yuna_feral_idle", "yuna_feral_land"}) do
            anim.clip = clip
            entries = 0
            player._yuna_quad:set(false)
            player:PushEvent("yuna_quaddirty")
            sg:GoToState("idle")
            assert(entries == 1 and anim.clip == clip)
            player._yuna_quad:set(true)
            player:PushEvent("yuna_quaddirty")
        end
        player:RemoveTag(tag)
    end
    player._yuna_quad:set(false)
    player:PushEvent("yuna_quaddirty")
    anim.clip = "idle_loop"
    player._yuna_quad:set(true)
    player:PushEvent("yuna_quaddirty")
    assert(anim.clip == "yuna_feral_idle")
    TheWorld.ismastersim = master
end

-- Catcoon edge cases from the dedicated-server sessions. No game assets needed.
do
    local Fragment=require("yuna_catcoon_fragment")
    local random, spawn, clock=math.random, SpawnPrefab, now
    local owner, other, host=entity("yuna"), entity("wilson"), entity("hound")
    owner._projection={animal=host}
    host._yuna_pilot=owner
    local function check(roll,hit,seconds,damage,killer,expected,skip,spent)
        local count,rolls=0,0
        math.random=function() rolls=rolls+1 return roll end
        SpawnPrefab=function(prefab)
            assert(prefab==Fragment.PREFAB)
            count=count+1
            return {Transform={SetPosition=noop}}
        end
        local den,cat=entity("catcoonden"),entity("catcoon")
        den.lives_left=spent==false and 5 or 4
        cat._yuna_companion_death=skip
        Fragment.Attach(cat)
        if hit then
            cat:PushEvent("attacked",{attacker=hit,damage=10,damageresolved=damage})
            now=now+seconds
        end
        cat.components.health.currenthealth=0
        cat.components.health.causeofdeath=killer
        Fragment.AfterWildDeath(den,cat,5)
        Fragment.AfterWildDeath(den,cat,5)
        assert(count==expected and rolls<=1 and den.lives_left==(spent==false and 5 or 4))
    end
    check(.19999,nil,0,0,owner,1)
    check(.20,nil,0,0,owner,0)
    check(.01,owner,20,1,other,1)
    check(.01,owner,20.01,1,other,0)
    check(.01,owner,1,0,other,0)
    check(.01,host,2,1,other,1)
    check(.01,nil,0,0,host,1)
    owner._projection=nil
    check(.01,nil,0,0,host,0)
    check(.01,nil,0,0,owner,0,true)
    check(.01,nil,0,0,owner,0,false,false)
    math.random, SpawnPrefab, now=random,spawn,clock
end
print("OK: Catcoon fragment participation, one roll per death, 20 s and 20% boundaries")

do
    local Companion=require("yuna_catcoon_companion")
    local owner,other,cat,den=entity("yuna"),entity("yuna"),entity("catcoon"),entity("catcoonden")
    local old,spawn=TheWorld._yuna_companions,SpawnPrefab
    local index={[owner.userid]=cat}
    TheWorld._yuna_companions=index
    cat._yuna_bond={owner=owner.userid,collar={name="Teste"}}
    cat.components.health:SetMaxHealth(150)
    local icons={}
    SpawnPrefab=function(prefab)
        assert(prefab=="globalmapicon")
        local icon=entity(prefab)
        icon.Network={SetClassifiedTarget=function(_,target) assert(target==owner) icon.owner=target end}
        function icon:TrackEntity(target,_,texture)
            assert(self.owner==owner and texture=="yuna_catcoon_collar.tex")
            self._target=target
        end
        table.insert(icons,icon)
        return icon
    end
    for _,p in ipairs({owner,other}) do
        function p:DoPeriodicTask(seconds,fn) assert(seconds==1) self.tick=fn end
        Companion.Track(p)
        p:tick()
    end
    assert(#icons==1 and icons[1]._target==cat)
    cat._yuna_den_home={hole=den}
    owner:tick()
    other:tick()
    assert(#icons==2 and icons[1].removed and icons[2]._target==den)
    den._yuna_bond=cat._yuna_bond
    index[owner.userid]=den
    owner:tick()
    assert(#icons==2 and not icons[2].removed)
    index[owner.userid]=entity("yuna_catcoon_lost_soul")
    index[owner.userid]._yuna_bond=den._yuna_bond
    owner:tick()
    assert(#icons==2 and icons[2].removed)
    index[owner.userid]=cat
    cat._yuna_den_home=nil
    owner:tick()
    assert(#icons==3 and icons[3]._target==cat)
    do
        local prey,boss=entity("rabbit"),entity("deerclops")
        prey:AddTag("smallcreature")
        boss:AddTag("epic")
        prey.components.health:SetMaxHealth(25)
        cat.components.health:SetMaxHealth(150)
        boss.components.health:SetMaxHealth(100)
        prey.components.combat,boss.components.combat={},{}
        cat.components.homeseeker={home=den}
        local close=true
        cat.IsNear=function(_,target,dist)
            assert((target==owner and dist==16) or (dist==12))
            return close
        end
        cat.components.combat={target=prey,DropTarget=function(self) self.target=nil end}
        cat.components.follower={leader=owner,StopFollowing=function(self) self.leader=nil end}
        cat.components.sleeper={IsAsleep=no}
        cat._yuna_bond.collar.order="follow"
        cat._yuna_bond.collar.hunt=true

        other:PushEvent("onattackother",{target=boss})
        owner:PushEvent("onattackother",{target=prey})
        assert(not cat._yuna_bond.retreating and cat.components.combat.target==prey)
        cat._yuna_pilot=owner
        owner:PushEvent("attacked",{attacker=boss})
        assert(not cat._yuna_bond.retreating)
        cat._yuna_pilot=nil
        close=false
        owner:PushEvent("attacked",{attacker=boss})
        assert(not cat._yuna_bond.retreating)
        close=true
        owner:PushEvent("attacked",{attacker=boss})
        assert(cat._yuna_bond.retreating and cat._yuna_homebound and not Companion.MayFollow(cat))
        assert(not cat.components.follower.leader and not cat.components.combat.target)
        local previous_state=TheWorld.state
        TheWorld.state={cycles=1,time=.25}
        Companion.GoingHome(cat,cat._yuna_bond)
        assert(not cat._yuna_bond.retreating and not cat._yuna_homebound)
        assert(cat._yuna_bond.collar.order=="free" and not Companion.MayFollow(cat) and cat._yuna_bond.collar.hunt)
        near(require("yuna_catcoon_routine").Wait(cat._yuna_bond),15)
        TheWorld.state=previous_state
        print("OK: Catcoon retreats from owner combat, switches Follow to Free and waits at home")
    end
    owner:PushEvent("onremove")
    assert(icons[3].removed)
    TheWorld._yuna_companions,SpawnPrefab=old,spawn
end
print("OK: Catcoon marker classified for owner only, surface, nest, lost soul and disconnect")

do
    local Bond=require("yuna_catcoon_bond")
    local cat=entity("catcoon")
    local old, state=TheWorld._yuna_companions,TheWorld.state
    TheWorld.state={cycles=1,time=.1}
    TheWorld._yuna_companions={}
    local h=cat.components.health
    h:SetMaxHealth(200)
    h:SetCurrentHealth(190)
    h.IsHurt=function(self) return self.currenthealth<self.maxhealth end
    cat._yuna_den_home=nil
    cat.components.follower={GetLeader=noop}
    cat.components.combat={target=nil}
    local elapsed,light,deep=4.99,true,false
    cat.IsAsleep=function() return light end
    cat.IsNear=no
    cat.components.sleeper={
        IsAsleep=function() return light end,
        IsInDeepSleep=function() return deep end,
        GetTimeAsleep=function() return elapsed end,
    }
    local previous_players=AllPlayers
    local y=entity("yuna")
    y.userid="A"
    y.components.age={ GetAge=function() return 0 end }
    AllPlayers={y}
    local r={trust=90,fed=0,contentment=25}
    Bond.Restore(cat,{owner="A",players={A=r},gift_due=100000})
    local task=cat._yuna_care_task
    assert(task.delay==5)
    task.fn(cat)
    assert(h.currenthealth==190)
    elapsed=5
    task.fn(cat)
    near(h.currenthealth,190+200*5/480)
    deep=true
    task.fn(cat)
    deep=false
    cat._yuna_pilot=entity("yuna")
    task.fn(cat)
    cat._yuna_pilot=nil
    light=false
    task.fn(cat)
    near(h.currenthealth,190+200*5/480)
    cat._yuna_den_home={}
    light=true
    for i=1,12 do task.fn(cat) end
    assert(h.currenthealth==200)
    AllPlayers=previous_players
    TheWorld._yuna_companions,TheWorld.state=old,state
end
print("OK: Catcoon healing only after five seconds of light sleep, no possession or overheal")

-- 1.9.76 regression checks
do
    -- 1. grassgator dive guard & shark readytoswim reset
    local p = create()
    local gator = entity("grassgator")
    gator.Physics = { Stop = noop, SetActive = noop, Teleport = noop }
    gator.AnimState = { SetDeltaTimeMultiplier = noop, PlayAnimation = noop, PushAnimation = noop }
    local state_entered
    gator.sg = {
        sg = { name = "grassgator", states = { dive = {} } },
        currentstate = { name = "idle" },
        HasStateTag = no,
        GoToState = function(self, name) state_entered = name end,
    }
    gator.components.amphibiouscreature = { in_water = false }
    p._projection = { animal = gator, vessel = gator, seq = 1, special_cd = 0, moving = false }
    Spirit.Special(p, 1)
    assert(state_entered == nil, "grassgator must not dive on land")
    gator.components.amphibiouscreature.in_water = true
    local prev_has_tag = TheWorld.HasTag
    TheWorld.HasTag = function(_, tag) return tag == "cave" end
    Spirit.Special(p, 1)
    assert(state_entered == nil, "grassgator must not dive in caves")
    TheWorld.HasTag = prev_has_tag
    Spirit.Special(p, 1)
    assert(state_entered == "dive", "grassgator should dive on surface in water")

    local shark = entity("shark")
    shark.readytoswim = true
    shark.Physics = { Stop = noop, SetActive = noop, Teleport = noop }
    shark.AnimState = { SetDeltaTimeMultiplier = noop, PlayAnimation = noop, PushAnimation = noop }
    local shark_state
    shark.sg = {
        sg = { name = "shark", states = { leap = {}, bite = {} } },
        currentstate = { name = "idle" },
        HasStateTag = no,
        GoToState = function(self, name) shark_state = name end,
    }
    local victim = entity("spider")
    victim.components.combat = { CanTarget = yes }
    victim.components.health = { IsDead = no }
    victim.Transform = { GetWorldPosition = function() return 2, 0, 0 end }
    shark.components.combat = { CanTarget = yes, SetTarget = noop, target = victim }
    shark.FacePoint = noop
    shark.GetDistanceSqToInst = function() return 4 end
    p._projection = { animal = shark, vessel = shark, seq = 1, special_cd = 0, moving = false, target = victim }
    Spirit.Special(p, 1)
    assert(shark_state == "leap" and shark.readytoswim == nil, "shark leap must clear readytoswim")

    -- 2. EndProjection must not re-enable controller while reviving
    local ghost = create()
    die(ghost)
    local enabled = true
    ghost.components.playercontroller = {
        classified = {},
        IsEnabled = function() return enabled end,
        RemotePausePrediction = noop,
        Enable = function(_, v) enabled = v end,
    }
    local bunny = entity("rabbit")
    bunny.Physics = { Stop = noop, SetActive = noop, Teleport = noop }
    bunny.AnimState = { SetDeltaTimeMultiplier = noop, PlayAnimation = noop, PushAnimation = noop }
    bunny.sg = { sg = { name = "rabbit", states = {} }, currentstate = { name = "idle" }, HasStateTag = no, GoToState = noop }
    bunny.components.health = { currenthealth = 25, maxhealth = 25, IsDead = no }
    ghost._projection = {
        vessel = bunny,
        animal = bunny,
        ghost_mode = true,
        disabledcontroller = true,
        task = { Cancel = noop },
    }
    enabled = false
    ghost:AddTag("reviving")
    Spirit.Return(ghost, false)
    assert(ghost._projection == nil and enabled == false, "EndProjection must respect reviving tag")
    ghost:RemoveTag("reviving")

    -- 3. Repeated OnLoad must not duplicate listeners; ms_playerseamlessswaped syncs state
    local lp = create()
    local function count_events(ent, name)
        local n = 0
        for _ in pairs(ent.events[name] or {}) do n = n + 1 end
        return n
    end
    local before_ghost = count_events(lp, "ms_becameghost")
    local before_human = count_events(lp, "ms_respawnedfromghost")
    local before_rez = count_events(lp, "respawnfromghost")
    lp:OnLoad({})
    lp:OnLoad({})
    assert(count_events(lp, "ms_becameghost") == before_ghost)
    assert(count_events(lp, "ms_respawnedfromghost") == before_human)
    assert(count_events(lp, "respawnfromghost") == before_rez)
    assert(count_events(lp, "ms_playerseamlessswaped") == 1)
    lp:AddTag("playerghost")
    lp:PushEvent("ms_playerseamlessswaped")
    lp:RemoveTag("playerghost")
    lp:PushEvent("ms_playerseamlessswaped")

    -- 4. Fetch.Stop cancels flight/land task even when _yuna_fetch is nil
    local Fetch = require("yuna_fetch")
    local ball = entity("yuna_strawball")
    local cancelled_task, cancelled_proj = false, false
    ball._yuna_land_task = { Cancel = function() cancelled_task = true end }
    ball._yuna_landing = Vector3(1, 0, 1)
    ball._yuna_fetch_return = { owner = lp }
    ball:AddTag("activeprojectile")
    ball:AddTag("NOCLICK")
    ball.components.inventoryitem = { canbepickedup = false, IsHeld = no }
    ball.components.complexprojectile = { Cancel = function(self) cancelled_proj = true; self.inst:RemoveTag("activeprojectile") end, inst = ball }
    ball.Physics = { Teleport = noop }
    ball.AnimState = { PlayAnimation = noop }
    Fetch.Stop(ball)
    assert(cancelled_task and cancelled_proj)
    assert(ball._yuna_land_task == nil and ball._yuna_landing == nil and ball._yuna_fetch_return == nil)
    assert(not ball:HasTag("activeprojectile") and not ball:HasTag("NOCLICK") and ball.components.inventoryitem.canbepickedup == true)

    -- 5. Routine.Tier clamps out-of-range trust
    local Routine = require("yuna_catcoon_routine")
    assert(Routine.Tier(-10) == "resentful" and Routine.Tier(200) == "spiritual")

    -- 6. yuna_clothing handles nil clothing_names and nil symbol_overrides
    local prev_set_skins, prev_clothing, prev_skin_types, prev_mod_mgr, prev_contains = SetSkinsOnAnim, CLOTHING, SKIN_TYPES_THAT_RECEIVE_CLOTHING, ModManager, table.contains
    local hidden_shirt, shown_torso = false, false
    SetSkinsOnAnim = noop
    CLOTHING = { body_test = { symbol_overrides = nil } }
    SKIN_TYPES_THAT_RECEIVE_CLOTHING = { "normal_skin" }
    ModManager = { IsModCharacterClothingSymbolExcluded = no }
    table.contains = function(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end
    require("yuna_clothing")()
    local dummy_anim = {
        ShowSymbol = noop, HideSymbol = noop, OverrideSymbol = noop,
        Show = function(_, name) if name == "yuna_feral_torso" then shown_torso = true end end,
        Hide = function(_, name) if name == "yuna_feral_shirt" then hidden_shirt = true end end,
    }
    SetSkinsOnAnim(dummy_anim, "yuna", "yuna_none", nil, nil, "normal_skin", "yuna")
    assert(hidden_shirt and shown_torso)
    SetSkinsOnAnim(dummy_anim, "yuna", "yuna_none", { body = "body_test" }, nil, "normal_skin", "yuna")
    SetSkinsOnAnim, CLOTHING, SKIN_TYPES_THAT_RECEIVE_CLOTHING, ModManager, table.contains = prev_set_skins, prev_clothing, prev_skin_types, prev_mod_mgr, prev_contains
end
print("OK: 1.9.76 regression checks (grassgator, shark, reviving, OnLoad listeners, Fetch.Stop, Routine.Tier, clothing)")

-- 1.9.77 regression checks: ghost release must NEVER remove the host entity
do
    local function make_host(prefab, x, z)
        local host = entity(prefab)
        host:AddTag("animal")
        host.Transform = { GetWorldPosition = function() return x, 0, z end }
        host.Physics = { Stop = noop, SetActive = noop, Teleport = noop }
        host.AnimState = { SetDeltaTimeMultiplier = noop, PlayAnimation = noop, PushAnimation = noop }
        host.sg = { sg = { name = prefab, states = {} }, currentstate = { name = "idle" }, HasStateTag = no, GoToState = noop }
        host.components.health = { currenthealth = 100, maxhealth = 100, IsDead = no, SetInvincible = noop }
        host.components.locomotor = { Stop = noop, RemoveExternalSpeedMultiplier = noop, SetExternalSpeedMultiplier = noop }
        host.components.combat = { CanTarget = yes, DropTarget = noop, SetRetargetFunction = noop, ShouldAggro = no, CanHitTarget = no, GetCooldown = function() return 0 end }
        host.entity.GetParent = noop
        host.entity.IsVisible = yes
        host.removed = false
        local old_remove = host.Remove
        host.Remove = function(self, ...)
            self.removed = true
            return old_remove(self, ...)
        end
        return host
    end

    -- 1. Ghost possessing a catcoon and exiting via right-click (Spirit.Possess -> LeaveHost -> EndProjection)
    local ghost = create(nil, true)
    place(ghost, 0, 0)
    ghost.Transform.SetPosition = function(self, x, y, z) self.x, self.y, self.z = x, y, z end
    ghost.Physics = { Stop = noop, SetActive = noop, Teleport = function(self, x, y, z) ghost.Transform.x, ghost.Transform.z = x, z end }
    local cat = make_host("catcoon", 10, 5)
    ghost.sg:GoToState("yuna_projection", cat)
    assert(ghost._projection ~= nil and ghost._projection.ghost_mode and ghost._projection.animal == cat)
    local seq = ghost._projection.seq
    Spirit.Possess(ghost, seq)
    assert(cat:IsValid() and not cat.removed, "ghost RMB release MUST NOT remove catcoon")
    assert(not cat:HasTag("yuna_possessed") and cat._yuna_pilot == nil)
    assert(ghost._projection == nil and ghost._yuna_vessel:value() == nil)

    -- 2. Ghost possessing an animal and firing HOST_EVENTS (enterlimbo, riderchanged)
    for _, ev in ipairs({ "enterlimbo", "riderchanged" }) do
        local h = make_host("beefalo", 6, 4)
        ghost.sg:GoToState("yuna_projection", h)
        assert(ghost._projection ~= nil and ghost._projection.animal == h)
        h:PushEvent(ev)
        assert(h:IsValid() and not h.removed, "ghost " .. ev .. " release MUST NOT remove host")
        assert(ghost._projection == nil and ghost._yuna_vessel:value() == nil)
    end

    -- 3. Ghost possessing an animal at (10, 5) and exiting immediately via X (Spirit.Toggle)
    local cat_x = make_host("catcoon", 10, 5)
    place(ghost, 0, 0)
    ghost.sg:GoToState("yuna_projection", cat_x)
    assert(ghost._projection ~= nil and ghost._projection.animal == cat_x)
    Spirit.Toggle(ghost)
    assert(cat_x:IsValid() and not cat_x.removed, "ghost X release MUST NOT remove host")
    assert(ghost._projection == nil and ghost.Transform.x == 10 and ghost.Transform.z == 5)

    -- 4. Living Yuna possessing an animal, releasing via RMB (FloatFree -> yuna_spirit), then X
    local alive = create()
    place(alive, 0, 0)
    local pig = make_host("pigman", 4, 2)
    alive.sg:GoToState("yuna_projection")
    local s_seq = alive._projection.seq
    local first_spirit = alive._projection.vessel
    assert(first_spirit ~= nil and first_spirit.prefab == "yuna_spirit")
    Spirit.Possess(alive, s_seq, pig)
    assert(alive._projection.animal == pig and not first_spirit:IsValid())
    Spirit.Possess(alive, alive._projection.seq)
    local second_spirit = alive._projection.vessel
    assert(alive._projection.animal == nil and second_spirit ~= nil and second_spirit.prefab == "yuna_spirit")
    assert(pig:IsValid() and not pig.removed)
    Spirit.Return(alive, false)
    assert(not second_spirit:IsValid(), "yuna_spirit must be removed on Return")
    assert(pig:IsValid() and not pig.removed, "animal must stay valid when living Yuna returns")
end
print("OK: 1.9.77 regression checks (ghost RMB/HOST_EVENTS/X never delete host, living FloatFree removes only yuna_spirit)")

-- Starting fishing rod recipes and Yuna-only Character tab display
do
    local p_fish = create()
    local known = {}
    p_fish.components.builder = {
        AddRecipe = function(_, name) known[name] = true end,
        KnowsRecipe = function(_, name) return known[name] == true end,
    }
    p_fish:OnLoad(nil)
    assert(known.fishingrod and known.oceanfishingrod, "Yuna must know both fishing rods on load")
    known = {}
    p_fish:PushEvent("ms_playerseamlessswaped")
    assert(known.fishingrod and known.oceanfishingrod, "Yuna must regain fishing rods after seamless swap")

    local hook = assert(widget_hooks["widgets/redux/craftingmenu_widget"], "missing craftingmenu_widget hook")
    local function make_widget(prefab)
        local bg_tex
        local w = {
            owner = { prefab = prefab },
            current_filter_name = "CHARACTER",
            filtered_recipes = { { recipe = { name = "yuna_catcoon_collar" }, meta = { build_state = "no_ingredients" } } },
            crafting_hud = {
                valid_recipes = {
                    fishingrod = { recipe = { name = "fishingrod" }, meta = { build_state = "no_ingredients", can_build = false } },
                    oceanfishingrod = { recipe = { name = "oceanfishingrod" }, meta = { build_state = "crafted", can_build = true } },
                },
                IsCraftingOpen = yes,
            },
            filter_buttons = {
                CHARACTER = {
                    num_can_build = 0,
                    has_unlocked = false,
                    bg = { SetTexture = function(_, _, tex) bg_tex = tex end },
                },
            },
            UpdateRecipeGrid = noop,
            ApplyFilters = noop,
            UpdateFilterButtons = noop,
        }
        hook(w)
        return w, function() return bg_tex end
    end
    local prev_res, prev_atlas = GLOBAL.resolvefilepath, GLOBAL.CRAFTING_ATLAS
    GLOBAL.resolvefilepath = function(x) return x end
    GLOBAL.CRAFTING_ATLAS = "atlas"
    local yw, ybg = make_widget("yuna")
    yw:ApplyFilters()
    assert(#yw.filtered_recipes == 3, "Yuna CHARACTER tab must include both fishing rods")
    yw:ApplyFilters()
    assert(#yw.filtered_recipes == 3, "fishing rods must not duplicate on repeated filter calls")
    yw:UpdateFilterButtons()
    assert(yw.filter_buttons.CHARACTER.has_unlocked and ybg() == "filterslot_bg_highlight.tex")
    local ww, wbg = make_widget("wilson")
    ww:ApplyFilters()
    ww:UpdateFilterButtons()
    assert(#ww.filtered_recipes == 1 and wbg() == nil, "other characters must not get Yuna fishing tab entries")
    GLOBAL.resolvefilepath, GLOBAL.CRAFTING_ATLAS = prev_res, prev_atlas
end
print("OK: starting fishing rod recipes and Yuna-only Character tab")

-- Untamed Catcoon death preserves bonding progress in its home stump with a -10 trust penalty.
do
    local Bond = require("yuna_catcoon_bond")
    local Fetch = require("yuna_fetch")
    local Home = require("yuna_catcoon_home")
    local old_ondeath = Bond.OnDeath
    local old_cycles = TheWorld.state.cycles
    TheWorld.state.cycles = 1
    Bond.OnDeath = Home.CatDied

    local function make_wild_stump()
        local den = entity("catcoonden")
        den.OnSave, den.OnLoad = function() return nil end, noop
        den.lives_left = 5
        local spawner = {
            childreninside = 0,
            childrenoutside = {},
            SetSpawnedFn = function(self, fn) self.onspawned = fn end,
            onchildkilledfn = function(inst)
                inst.lives_left = inst.lives_left - 1
            end,
        }
        den.components.childspawner = spawner
        Fetch.AttachStump(den)
        Home.AttachStump(den)
        return den, spawner
    end

    local function make_wild_cat(den, spawner, players, fetch_trust)
        local cat = entity("catcoon")
        cat.OnSave, cat.OnLoad = function() return nil end, noop
        cat.components.homeseeker = { home = den }
        cat.components.health = { IsDead = no, currenthealth = 150, maxhealth = 150 }
        cat.components.trader = { test = no, onaccept = noop, SetAcceptTest = function(self, fn) self.test = fn end }
        cat.components.inspectable = {}
        cat.components.combat = {}
        cat.components.follower = { GetLeader = noop }
        cat.PickRandomGift = noop
        cat._yuna_fetch_trust = fetch_trust
        cat.DoPeriodicTask = function() return { Cancel = noop } end
        Bond.Attach(cat)
        if players then Bond.Restore(cat, { players = players }) end
        spawner.childrenoutside[cat] = true
        return cat
    end

    -- 1. Listener order 1: Bond "death" fires before spawner.onchildkilledfn
    local den1, sp1 = make_wild_stump()
    local cat1 = make_wild_cat(den1, sp1, { YunaA = { trust = 45 }, YunaB = { trust = 8 } }, { YunaA = 2 })
    cat1:PushEvent("death")
    sp1.childrenoutside[cat1] = nil
    sp1.onchildkilledfn(den1, cat1)
    assert(den1.lives_left == 4, "wild death must spend a stump life")
    assert(den1._yuna_bond ~= nil and not den1._yuna_bond.owner)
    assert(den1._yuna_bond.players.YunaA.trust == 35)
    assert(den1._yuna_bond.players.YunaB == nil)
    assert(den1._yuna_fetch_trust and den1._yuna_fetch_trust.YunaA == 2)
    assert(not cat1._yuna_bond and not cat1._yuna_companion_death)

    -- Save/load persistence while the untamed bond sits on the stump
    local saved = {}
    den1:OnSave(saved)
    local den1_loaded = make_wild_stump()
    den1_loaded:OnLoad(saved)
    assert(den1_loaded._yuna_bond and den1_loaded._yuna_bond.players.YunaA.trust == 35)
    assert(den1_loaded._yuna_fetch_trust and den1_loaded._yuna_fetch_trust.YunaA == 2)

    -- Replacement Catcoon inherits trust=35, bonding tag, and not pettable (<40)
    local next1 = make_wild_cat(den1, sp1, nil)
    sp1.onspawned(den1, next1)
    assert(next1._yuna_bond and next1._yuna_bond.players.YunaA.trust == 35)
    assert(next1:HasTag("yuna_catcoon_bonding") and not next1:HasTag("yuna_pettable"))
    assert(next1._yuna_fetch_trust and next1._yuna_fetch_trust.YunaA == 2)
    assert(not den1._yuna_bond)

    -- 2. Listener order 2: spawner.onchildkilledfn fires before Bond "death" (no double penalty)
    local den2, sp2 = make_wild_stump()
    local cat2 = make_wild_cat(den2, sp2, { YunaA = { trust = 55 } })
    sp2.childrenoutside[cat2] = nil
    sp2.onchildkilledfn(den2, cat2)
    cat2:PushEvent("death")
    assert(den2.lives_left == 4)
    assert(den2._yuna_bond and den2._yuna_bond.players.YunaA.trust == 45)
    local next2 = make_wild_cat(den2, sp2, nil)
    sp2.onspawned(den2, next2)
    assert(next2._yuna_bond and next2._yuna_bond.players.YunaA.trust == 45)
    assert(next2:HasTag("yuna_catcoon_bonding") and next2:HasTag("yuna_pettable"))

    -- 3. Trust <= 10 clears the bond instead of storing an empty bond on the stump
    local den3, sp3 = make_wild_stump()
    local cat3 = make_wild_cat(den3, sp3, { YunaA = { trust = 10 } })
    cat3:PushEvent("death")
    sp3.childrenoutside[cat3] = nil
    sp3.onchildkilledfn(den3, cat3)
    assert(den3.lives_left == 4 and den3._yuna_bond == nil)

    -- 4. Burning a stump that holds an untamed bond forgets it cleanly
    local den4, sp4 = make_wild_stump()
    local cat4 = make_wild_cat(den4, sp4, { YunaA = { trust = 30 } })
    cat4:PushEvent("death")
    assert(den4._yuna_bond and den4._yuna_bond.players.YunaA.trust == 20)
    den4:PushEvent("onburnt")
    assert(den4._yuna_bond == nil)

    Bond.OnDeath = old_ondeath
    TheWorld.state.cycles = old_cycles
end
print("OK: untamed Catcoon death preserves bond on stump with -10 trust penalty")

-- Collector gifts (+1 trust up to 3x/day without leaking into inventory/den)
-- and daily personality habit decay (-1/day on missed categories down to floor 6).
do
    local Bond = require("yuna_catcoon_bond")
    local Companion = require("yuna_catcoon_companion")
    local L = require("yuna_strings")
    local old_cycles, old_time = TheWorld.state.cycles, TheWorld.state.time
    local old_spawn = SpawnPrefab
    local old_onactivity, old_isgift, old_ongift = Bond.OnActivity, Bond.IsGift, Bond.OnGift
    local old_get_rpc, old_send_rpc = GetClientModRPC, SendModRPCToClient
    TheWorld.state.time = 0
    Bond.OnActivity = Companion.Activity
    Bond.IsGift = Companion.IsGift
    Bond.OnGift = Companion.GivenGift

    assert(L.bond_gift and L.bond_gift ~= "")

    local function make_item(prefab, count)
        local item = entity(prefab)
        item.components.inventoryitem = {}
        item.stack = count or 1
        item.IsValid = function(self) return not self.removed end
        item.Remove = function(self) self.removed = true end
        return item
    end

    SpawnPrefab = function(prefab) return make_item(prefab, 1) end
    local function make_cat()
        local cat = entity("catcoon")
        local rocks_slot = make_item("rocks", 3)
        local toy_slot = make_item("yuna_strawball", 1)
        local slots = { rocks_slot, toy_slot }
        cat.components.inventory = {
            itemslots = slots,
            IsFull = function() return #slots >= 4 end,
            GiveItem = function(self, given)
                if given.prefab == "rocks" then
                    rocks_slot.stack = rocks_slot.stack + (given.stack or 1)
                    given:Remove()
                else
                    table.insert(slots, given)
                    given.components.inventoryitem.owner = cat
                end
                return true
            end,
        }
        local trader = {
            test = function() return false end,
            onaccept = function(_, _, item)
                if item and item:IsValid() then item:Remove() end
            end,
            SetAcceptTest = function(self, fn) self.test = fn end,
            AcceptGift = function(self, giver, item, count)
                if not self.test(self.inst, item, giver, count) then return false end
                self.inst.components.inventory:GiveItem(item)
                self.onaccept(self.inst, giver, item, count)
                return true
            end,
        }
        trader.inst = cat
        cat.components.trader = trader
        cat.components.combat = {
            target = nil,
            CalcDamage = function() return 25 end,
            SetDefaultDamage = noop,
            SetTarget = noop, DoAttack = noop, DropTarget = noop,
        }
        cat.components.follower = {
            GetLeader = function(self) return self.leader end,
            AddLoyaltyTime = noop, StopFollowing = noop,
        }
        cat.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no, SetMaxHealth = noop, SetCurrentHealth = noop }
        cat.components.inspectable = {}
        cat.components.sleeper = { IsAsleep = no, WakeUp = noop, SetSleepTest = noop }
        cat.components.named = { SetName = function(_, n) cat.name = n end }
        cat.components.homeseeker = {}
        cat.components.sanityaura = {}
        cat.AddComponent = noop
        cat.IsNear = yes
        cat.WatchWorldState = function(self, key, fn)
            self.watched = self.watched or {}
            self.watched[key] = self.watched[key] or {}
            table.insert(self.watched[key], fn)
        end
        cat.PickRandomGift = function() return "twigs" end
        Bond.Attach(cat)
        Companion.Attach(cat)
        return cat, slots, rocks_slot, toy_slot
    end

    local owner = entity("yuna")
    owner.userid = "KU_GIFT_OWNER"
    owner.components.leader = { AddFollower = noop }
    owner.components.age = { GetAge = function() return 0 end }
    owner.components.sanity = { DoDelta = noop }
    owner._yuna_is_fish = function(item) return item.prefab == "fishmeat" end

    TheWorld.state.cycles = 20
    local cat, slots, rocks_slot, toy_slot = make_cat()
    local g1, g2, g3, g4 = make_item("rocks", 1), make_item("petals", 1), make_item("pinecone", 1), make_item("acorn", 1)
    assert(cat.components.trader:AcceptGift(owner, g1))
    assert(cat.components.trader:AcceptGift(owner, g2))
    assert(cat.components.trader:AcceptGift(owner, g3))
    assert(cat.components.trader:AcceptGift(owner, g4))
    assert(g1.removed and g2.removed and g3.removed and g4.removed)
    assert(rocks_slot.stack == 3 and toy_slot.prefab == "yuna_strawball" and #slots == 2,
        "gifted items must never enter or stack into Catcoon inventory")
    local rec = cat._yuna_bond.players[owner.userid]
    assert(rec.trust == 3 and rec.today.points == 3 and rec.today.gift == 3)
    assert(rec.contentment == nil)
    assert(rec.habits.collector == 1 and rec.habits.personality == nil)

    -- Taming via a collector gift still lets Routine.StoreToy add a strawball.
    local old_companions = TheWorld._yuna_companions
    TheWorld._yuna_companions = {}
    TheWorld.state.cycles = 21
    rec.trust = 99
    local g_tame = make_item("twiggy_nut", 1)
    assert(cat.components.trader:AcceptGift(owner, g_tame))
    assert(g_tame.removed and cat._yuna_bond.owner == owner.userid and rec.trust == 100)
    assert(rocks_slot.stack == 3 and #slots == 3 and slots[3].prefab == "yuna_strawball",
        "StoreToy must still work when a gift triggers taming")

    -- Personality daily decay: below 6 does not decay; above 6 decays -1 per missed day down to 6.
    local captured_personality
    GetClientModRPC = function() return "menu" end
    SendModRPCToClient = function(_, _, _, _, _, _, pers) captured_personality = pers end
    cat._yuna_bond.collar = { name = "Pip", order = "follow", hunt = false }
    local function read_pers()
        captured_personality = nil
        assert(Companion.Menu({ doer = owner, target = cat }))
        return captured_personality
    end

    rec.habits = { day = 20, today = { playful = 1 }, playful = 10, collector = 3, personality = "playful" }
    TheWorld.state.cycles = 21
    assert(read_pers() == "playful" and rec.habits.playful == 10 and rec.habits.collector == 3,
        "1 day after practicing playful must not decay it yet")
    TheWorld.state.cycles = 22
    assert(read_pers() == "playful" and rec.habits.playful == 9 and rec.habits.collector == 3,
        "missing day 21 must decay playful by 1")
    TheWorld.state.cycles = 30
    assert(read_pers() == "playful" and rec.habits.playful == 6 and rec.habits.collector == 3,
        "decay must clamp at formation floor 6 and keep active personality")

    -- Decay enables switching when another category catches up and surpasses.
    rec.habits = { day = 30, today = { collector = 1 }, playful = 9, collector = 7, personality = "playful" }
    TheWorld.state.cycles = 31
    assert(read_pers() == "playful" and rec.habits.playful == 8 and rec.habits.collector == 7)
    Companion.GivenGift(cat, owner, rec)
    assert(rec.habits.collector == 8)
    TheWorld.state.cycles = 32
    assert(read_pers() == "collector" and rec.habits.playful == 7 and rec.habits.collector == 8,
        "collector must overtake decaying playful")

    TheWorld._yuna_companions = old_companions
    GetClientModRPC, SendModRPCToClient = old_get_rpc, old_send_rpc
    Bond.OnActivity, Bond.IsGift, Bond.OnGift = old_onactivity, old_isgift, old_ongift
    SpawnPrefab = old_spawn
    TheWorld.state.cycles, TheWorld.state.time = old_cycles, old_time
end
print("OK: collector gift trust, inventory isolation, and personality daily decay")

-- 1.9.82: follower burrow porting block, escort flag, tighter Follow distances,
-- and Free/Hunt targeting grounded birds without requiring Yuna nearby.
do
    local Burrow = require("yuna_burrow")
    local CatcoonBurrow = require("yuna_catcoon_burrow")
    local Companion = require("yuna_catcoon_companion")
    local Bond = require("yuna_catcoon_bond")

    -- BlockFollowerPorting pauses leashing while leader is inside a burrow.
    local stopped, started = 0, 0
    local follower = {
        leader = { _yuna_burrow = {} },
        StopLeashing = function() stopped = stopped + 1 end,
        StartLeashing = function() started = started + 1 end,
    }
    Burrow.BlockFollowerPorting(follower)
    follower:StartLeashing()
    assert(stopped == 1 and started == 0, "must block leashing while leader is inside burrow")
    follower.leader._yuna_burrow = nil
    follower:StartLeashing()
    assert(stopped == 1 and started == 1, "must allow leashing on surface")

    -- CatcoonBurrow.CanLeave keeps escorting Catcoon inside while owner is visiting.
    local owner = entity("yuna")
    owner.userid = "KU_ESCORT"
    local den = entity("catcoonden")
    den.lives_left = 5
    den.components.childspawner = { childrenoutside = {}, spawning = true }
    local escort = entity("catcoon")
    den.components.childspawner.childrenoutside[escort] = true
    local exit = { hole = den, cx = 0, cz = 0, visitors = { [owner] = true } }
    escort._yuna_den_follow = owner
    assert(not CatcoonBurrow.CanLeave(exit, escort), "escort must stay inside while owner visits")
    exit.visitors[owner] = nil
    assert(CatcoonBurrow.CanLeave(exit, escort), "escort may leave once owner leaves")
    exit.visitors[owner] = true
    escort._yuna_den_follow = nil
    assert(CatcoonBurrow.CanLeave(exit, escort), "cleared escort may leave")

    -- Companion.ConfigureBrain tightens Follow distance (4/8) only for Yuna-bonded followers.
    local old_while, old_run, old_face, old_wander = WhileNode, RunAway, FaceEntity, Wander
    WhileNode = function(_, name) return { name = name } end
    RunAway = function() return {} end
    FaceEntity = function() return {} end
    Wander = function() return {} end
    local follow_node = { name = "Follow", target_dist = 6, max_dist = 25 }
    local brain = { inst = entity("catcoon"), bt = { root = { children = { follow_node } } } }
    Companion.ConfigureBrain(brain)
    WhileNode, RunAway, FaceEntity, Wander = old_while, old_run, old_face, old_wander
    local wilson = entity("wilson")
    local cat_y = entity("catcoon")
    cat_y._yuna_bond = { owner = owner.userid, players = {} }
    cat_y.components.follower = { GetLeader = function() return owner end }
    assert(follow_node.target_dist_fn(cat_y) == 4 and follow_node.max_dist_fn(cat_y) == 8)
    cat_y.components.follower = { GetLeader = function() return wilson end }
    assert(follow_node.target_dist_fn(cat_y) == 6 and follow_node.max_dist_fn(cat_y) == 25)

    -- Free + Hunt targets grounded birds up to 12 units away even when Yuna is far.
    local old_find = FindEntity
    local crow = entity("crow")
    crow:AddTag("smallcreature")
    crow:AddTag("bird")
    crow.components.health.currenthealth = 25
    local seen_radius
    FindEntity = function(_, radius, fn, must, cant, oneof)
        seen_radius = radius
        assert(radius == 12)
        if crow:HasAnyTag(oneof) and not crow:HasAnyTag(cant) and fn(crow) then
            return crow
        end
    end
    local hunter = entity("catcoon")
    hunter.components.combat = {
        target = nil, CanTarget = yes, CalcDamage = function() return 25 end,
        SetTarget = noop, DoAttack = noop, DropTarget = noop,
    }
    hunter.components.sleeper = { IsAsleep = no, SetSleepTest = noop }
    hunter.components.named = { SetName = noop }
    hunter.components.sanityaura = {}
    hunter.AddComponent = noop
    hunter.IsNear = no -- Yuna is far away
    hunter._yuna_bond = { owner = owner.userid, collar = { order = "free", hunt = true }, players = {} }
    Companion.Attach(hunter)
    assert(hunter.components.combat.targetfn(hunter) == crow and seen_radius == 12,
        "free+hunt must target grounded bird within 12 units without owner nearby")
    crow:AddTag("flight")
    assert(hunter.components.combat.targetfn(hunter) == nil,
        "free+hunt must ignore flying bird")
    crow:RemoveTag("flight")
    hunter._yuna_bond.collar.hunt = false
    assert(hunter.components.combat.targetfn(hunter) == nil,
        "peace mode must not hunt bird")
    FindEntity = old_find
end
print("OK: 1.9.82 burrow follower isolation, escort, Follow 4/8, and Free+Hunt bird targeting")

-- 1.9.83: hollow stump healing (+1 HP / 5 s, open and closed) and meat/fish +20 HP heal.
do
    local Bond = require("yuna_catcoon_bond")
    local Progress = require("yuna_catcoon_progress")
    local old_cycles, old_time = TheWorld.state.cycles, TheWorld.state.time
    local old_companions = TheWorld._yuna_companions
    local old_isgift, old_ongift = Bond.IsGift, Bond.OnGift
    TheWorld._yuna_companions = {}
    Bond.IsGift = function(item) return item and item.prefab == "petals" end
    Bond.OnGift = noop
    TheWorld.state.cycles, TheWorld.state.time = 10, 0

    local owner = entity("yuna")
    owner.userid = "KU_HEAL_OWNER"
    owner.components.leader = { AddFollower = noop }
    owner.components.age = { GetAge = function() return 0 end }
    owner._yuna_is_fish = function(item) return item.prefab == "fishmeat" end

    local function make_heal_cat()
        local cat = entity("catcoon")
        local last_cause, heals = nil, 0
        cat.components.health = {
            currenthealth = 110,
            maxhealth = 150,
            IsDead = function(self) return self.currenthealth <= 0 end,
            IsHurt = function(self) return self.currenthealth < self.maxhealth end,
            SetCurrentHealth = function(self, v) self.currenthealth = v end,
            DoDelta = function(self, amount, _, cause)
                self.currenthealth = math.max(0, math.min(self.maxhealth, self.currenthealth + amount))
                last_cause = cause
                heals = heals + 1
            end,
        }
        cat.components.combat = { target = nil, CalcDamage = function() return 25 end }
        cat.components.follower = { GetLeader = function(self) return self.leader end, AddLoyaltyTime = noop, StopFollowing = noop }
        cat.components.inspectable = {}
        cat.components.sleeper = {
            asleep = false, deep = false, elapsed = 0,
            IsAsleep = function(self) return self.asleep end,
            IsInDeepSleep = function(self) return self.deep end,
            GetTimeAsleep = function(self) return self.elapsed end,
        }
        cat.components.trader = {
            test = no,
            onaccept = function(_, _, item) if item and item.Remove then item:Remove() end end,
            SetAcceptTest = function(self, fn) self.test = fn end,
        }
        cat.components.trader.inst = cat
        Bond.Attach(cat)
        local bond = { owner = owner.userid, players = { [owner.userid] = { trust = 100, fed = 0, contentment = 50 } } }
        Bond.Restore(cat, bond)
        return cat, function() return last_cause, heals end, function() last_cause, heals = nil, 0 end
    end

    local den = entity("catcoonden")
    den.components.childspawner = { childreninside = 0 }

    -- Closed stump healing (proportional: 100% max HP in 1 day / 480s, 50% in 240s).
    local cat, stat, reset = make_heal_cat()
    Bond.Move(cat, den)
    assert(den._yuna_bond.stored_hp == 110 and den._yuna_bond.stored_at ~= nil)
    local restored = make_heal_cat()
    Bond.Restore(restored, den._yuna_bond)
    near(restored.components.health.currenthealth, 110)
    assert(restored._yuna_bond.stored_at == nil)

    restored.components.health.currenthealth = 100
    Bond.Move(restored, den)
    TheWorld.state.time = 240 / 480
    local restored2 = make_heal_cat()
    Bond.Restore(restored2, den._yuna_bond)
    near(restored2.components.health.currenthealth, 200)
    assert(restored2._yuna_bond.stored_at == nil, "closed stump must heal 50% HP in half a day")

    restored2.components.health.currenthealth = 195
    Bond.Move(restored2, den)
    TheWorld.state.time = 340 / 480
    local restored3 = make_heal_cat()
    Bond.Restore(restored3, den._yuna_bond)
    assert(restored3.components.health.currenthealth == 200)

    -- Level 20 (455 HP): 240s inside closed stump heals 227.5 -> 455.
    local l20 = make_heal_cat()
    l20._yuna_bond.level = 20
    Progress.Apply(l20)
    assert(l20.components.health.maxhealth == 455)
    l20.components.health.currenthealth = 227.5
    Bond.Move(l20, den)
    TheWorld.state.time = 580 / 480
    local l20_out = make_heal_cat()
    Bond.Restore(l20_out, den._yuna_bond)
    assert(l20_out.components.health.maxhealth == 455)
    near(l20_out.components.health.currenthealth, 455)

    -- Death clears stored_at as well as stored_hp.
    restored3._yuna_bond.stored_hp, restored3._yuna_bond.stored_at = 99, 10
    Progress.OnDeath(restored3._yuna_bond)
    assert(restored3._yuna_bond.stored_hp == nil and restored3._yuna_bond.stored_at == nil)

    -- Open stump healing: awake inside stump heals maxhealth * 5 / 480 (yuna_catcoon_den), napping heals once (yuna_catcoon_nap).
    local open_cat, open_stat, open_reset = make_heal_cat()
    local tick_l1 = 200 * 5 / 480
    open_cat.components.health.currenthealth = 120
    open_cat._yuna_den_home = {}
    open_cat._yuna_care_task.fn(open_cat)
    local cause, count = open_stat()
    near(open_cat.components.health.currenthealth, 120 + tick_l1)
    assert(cause == "yuna_catcoon_den" and count == 1)
    open_reset()
    open_cat.components.sleeper.asleep, open_cat.components.sleeper.elapsed = true, 5
    open_cat._yuna_care_task.fn(open_cat)
    cause, count = open_stat()
    near(open_cat.components.health.currenthealth, 120 + 2 * tick_l1)
    assert(cause == "yuna_catcoon_nap" and count == 1,
        "must not double-heal while napping inside open stump")
    open_reset()
    open_cat.components.sleeper.asleep = false
    open_cat.components.combat.target = entity("spider")
    open_cat._yuna_care_task.fn(open_cat)
    near(open_cat.components.health.currenthealth, 120 + 2 * tick_l1)

    -- Open stump healing scales at Level 20 (455 HP).
    local open_l20 = make_heal_cat()
    open_l20._yuna_bond.level = 20
    Progress.Apply(open_l20)
    open_l20.components.health.currenthealth = 300
    open_l20._yuna_den_home = {}
    open_l20._yuna_care_task.fn(open_l20)
    near(open_l20.components.health.currenthealth, 300 + 455 * 5 / 480)

    -- Feeding meat/fish heals +20 HP (clamped at max); collector gifts and hostile feedings do not heal.
    local fed_cat = make_heal_cat()
    fed_cat.components.health.currenthealth = 150
    local function feed_item(prefab, foodtype)
        local item = entity(prefab)
        item.components.inventoryitem = {}
        if foodtype then item.components.edible = { foodtype = foodtype } end
        fed_cat.components.trader.onaccept(fed_cat, owner, item)
    end
    feed_item("petals", nil)
    assert(fed_cat.components.health.currenthealth == 150, "collector gift must not heal")
    feed_item("meat", FOODTYPE.MEAT)
    assert(fed_cat.components.health.currenthealth == 170, "meat must heal +20 HP")
    feed_item("fishmeat", FOODTYPE.MEAT)
    assert(fed_cat.components.health.currenthealth == 190, "fish must heal +20 HP")
    feed_item("monstermeat", FOODTYPE.MEAT)
    assert(fed_cat.components.health.currenthealth == 200, "heal must clamp at maxhealth")
    fed_cat.components.health.currenthealth = 90
    fed_cat.components.combat.target = owner
    feed_item("meat", FOODTYPE.MEAT)
    assert(fed_cat.components.health.currenthealth == 90, "hostile feeding must not heal")

    -- Go home while hurt keeps Catcoon resting inside until full HP or Follow order.
    local Companion = require("yuna_catcoon_companion")
    local Routine = require("yuna_catcoon_routine")
    local CatcoonBurrow = require("yuna_catcoon_burrow")
    local home_cat = make_heal_cat()
    home_cat.components.health.currenthealth = 110
    home_cat.IsNear = yes
    home_cat._yuna_bond.collar = { order = "home", hunt = false }
    local home_den = entity("catcoonden")
    home_den.lives_left = 5
    home_den.components.childspawner = { childrenoutside = { [home_cat] = true }, spawning = true }
    local home_exit = { hole = home_den, cx = 0, cz = 0, visitors = {} }
    home_cat._yuna_den_home = home_exit
    Companion.GoingHome(home_cat, home_cat._yuna_bond)
    near(Routine.Wait(home_cat._yuna_bond), 216)
    assert(home_cat._yuna_bond.heal_to_full == true,
        "going home hurt must schedule full recovery rest")
    assert(not CatcoonBurrow.CanLeave(home_exit, home_cat),
        "hurt Catcoon sent home must stay inside stump")

    -- Level 20 at 50% HP (227.5 / 455) waits 240s (half a day).
    local home_l20 = make_heal_cat()
    home_l20._yuna_bond.level = 20
    Progress.Apply(home_l20)
    home_l20.components.health.currenthealth = 227.5
    home_l20._yuna_bond.collar = { order = "home", hunt = false }
    Companion.GoingHome(home_l20, home_l20._yuna_bond)
    near(Routine.Wait(home_l20._yuna_bond), 240)
    assert(home_l20._yuna_bond.heal_to_full == true)

    -- Follow order overrides heal_to_full immediately.
    Ents[home_cat.GUID] = home_cat
    home_cat._yuna_den_home = nil
    owner._yuna_burrow = nil
    Companion.Command(owner, home_cat.GUID, "follow")
    assert(home_cat._yuna_bond.heal_to_full == nil and home_cat._yuna_bond.rest_until == nil)
    home_cat._yuna_den_home = home_exit
    assert(CatcoonBurrow.CanLeave(home_exit, home_cat))

    -- Reaching full HP via Tick inside open stump clears heal_to_full.
    home_cat._yuna_bond.heal_to_full = true
    home_cat._yuna_bond.rest_until = 999999
    home_cat.components.health.currenthealth = 199
    home_cat._yuna_care_task.fn(home_cat)
    assert(home_cat.components.health.currenthealth == 200
        and home_cat._yuna_bond.heal_to_full == nil and home_cat._yuna_bond.rest_until == nil)

    -- Reaching full HP via feeding inside open stump also clears heal_to_full.
    home_cat._yuna_bond.heal_to_full = true
    home_cat._yuna_bond.rest_until = 999999
    home_cat.components.health.currenthealth = 190
    local meat = entity("meat")
    meat.components.inventoryitem = {}
    meat.components.edible = { foodtype = FOODTYPE.MEAT }
    home_cat.components.trader.onaccept(home_cat, owner, meat)
    assert(home_cat.components.health.currenthealth == 200
        and home_cat._yuna_bond.heal_to_full == nil and home_cat._yuna_bond.rest_until == nil)
    Ents[home_cat.GUID] = nil

    Bond.IsGift, Bond.OnGift = old_isgift, old_ongift
    TheWorld._yuna_companions = old_companions
    TheWorld.state.cycles, TheWorld.state.time = old_cycles, old_time
end
print("OK: 1.9.84 proportional 1-day stump/nap healing (L1/L20), meat/fish +20 HP heal, and go-home recovery")

-- 2.0.1 regression checks: moved/reserved stump preserves healed HP + legacy fallback + midnight rollover.
do
    local Bond = require("yuna_catcoon_bond")
    local Progress = require("yuna_catcoon_progress")
    local Fetch = require("yuna_fetch")
    local Home = require("yuna_catcoon_home")
    local Routine = require("yuna_catcoon_routine")
    local old_cycles, old_time = TheWorld.state.cycles, TheWorld.state.time
    local old_companions = TheWorld._yuna_companions
    local old_remove = RemoveFromRegrowthManager
    local old_listen, old_watch, old_pending = TheWorld.ListenForEvent, TheWorld._yuna_cycle_watch, TheWorld._yuna_pending_cycle
    local listeners = {}
    TheWorld.ListenForEvent = function(self, name, fn)
        listeners[name] = listeners[name] or {}
        table.insert(listeners[name], fn)
    end
    TheWorld._yuna_cycle_watch = nil
    TheWorld._yuna_pending_cycle = nil
    RemoveFromRegrowthManager = noop
    TheWorld._yuna_companions = {}

    local function make_res_cat(owner_id)
        local c = entity("catcoon")
        c.components.health = {
            currenthealth = 227.5, maxhealth = 455,
            IsDead = function(self) return self.currenthealth <= 0 end,
            IsHurt = function(self) return self.currenthealth < self.maxhealth end,
            SetCurrentHealth = function(self, v) self.currenthealth = v end,
            DoDelta = function(self, n) self.currenthealth = math.max(0, math.min(self.maxhealth, self.currenthealth + n)) end,
            ForceUpdateHUD = noop,
        }
        c.components.combat = { target = nil, CalcDamage = function() return 44 end }
        c.components.follower = { GetLeader = noop, AddLoyaltyTime = noop, StopFollowing = noop }
        c.components.inspectable = {}
        c.components.trader = { test = no, onaccept = noop, SetAcceptTest = function(self, fn) self.test = fn end }
        c.components.trader.inst = c
        Bond.Attach(c)
        return c
    end

    local owner_id = "KU_201_OWNER"
    local den = entity("catcoonden")
    den.OnLoad, den.OnSave, den.lives_left = noop, noop, 5
    local sp = {
        childreninside = 1, childrenoutside = {}, regening = true, spawning = true,
        StopRegen = noop, StartRegen = noop, StopSpawning = noop,
        SetMaxChildren = noop, CanSpawn = yes,
        SetSpawnedFn = function(self, fn) self.onspawned = fn end,
    }
    den.components.childspawner = sp
    Fetch.AttachStump(den)
    Home.AttachStump(den)
    den:OnLoad({ yuna_house = { owner = owner_id, seed = 42 } })

    TheWorld.state.cycles, TheWorld.state.time = 5, 0.5
    local cat = make_res_cat(owner_id)
    Bond.Restore(cat, { owner = owner_id, level = 20, players = { [owner_id] = { trust = 100, fed = 0, contentment = 100 } } })
    Progress.Apply(cat)
    cat.components.health.currenthealth = 227.5
    den:PushEvent("childgoinghome", { child = cat })
    assert(den._yuna_house.health == nil, "Reserve must not save stale state.health on childgoinghome")
    assert(den._yuna_bond.stored_hp == 227.5 and den._yuna_bond.stored_at ~= nil)

    -- Advance across midnight with ms_cyclecomplete firing before TheWorld.state.cycles catches up.
    TheWorld.state.time = 0.01
    local _ = Routine.Now()
    for _, fn in ipairs(listeners.ms_cyclecomplete or {}) do fn(TheWorld, 6) end
    local elapsed_check = Routine.Now() - den._yuna_bond.stored_at
    near(elapsed_check, (0.51) * 480)
    local out = make_res_cat(owner_id)
    sp.onspawned(den, out)
    assert(out.components.health.maxhealth == 455)
    near(out.components.health.currenthealth, 455)

    -- Legacy save fallback: state.health applies ONLY when bond lacks stored_hp, and is cleared.
    den._yuna_house.health = 90
    den._yuna_bond = { owner = owner_id, level = 20, players = { [owner_id] = { trust = 100, fed = 0, contentment = 100 } } }
    local legacy = make_res_cat(owner_id)
    sp.onspawned(den, legacy)
    near(legacy.components.health.currenthealth, 90)
    assert(den._yuna_house.health == nil)

    -- Once TheWorld.state.cycles catches up, pending cycle clears cleanly.
    TheWorld.state.cycles = 6
    near(Routine.Now(), (6 + 0.01) * 480)
    assert(TheWorld._yuna_pending_cycle == nil)

    TheWorld.ListenForEvent, TheWorld._yuna_cycle_watch, TheWorld._yuna_pending_cycle = old_listen, old_watch, old_pending
    RemoveFromRegrowthManager = old_remove
    TheWorld._yuna_companions = old_companions
    TheWorld.state.cycles, TheWorld.state.time = old_cycles, old_time
end
print("OK: 2.0.1 reserved stump preserves healed HP, legacy fallback works, and midnight rollover stays monotonic")

-- Next release: protect Bee Box bees (beebox / playerowned) from tamed Catcoon hunting, attacks, and CATPLAYAIR pounces.
do
    local Companion = require("yuna_catcoon_companion")
    local old_find = FindEntity
    local old_while, old_run, old_face, old_wander = WhileNode, RunAway, FaceEntity, Wander
    WhileNode = function(_, name) return { name = name } end
    RunAway = function() return {} end
    FaceEntity = function() return {} end
    Wander = function() return {} end

    local follow_node = { name = "Follow", target_dist = 6, max_dist = 25 }
    local beebox = entity("beebox")
    beebox:AddTag("beebox")
    beebox:AddTag("playerowned")
    local hermit_box = entity("beebox_hermit")
    hermit_box:AddTag("beebox")
    hermit_box:AddTag("playerowned")
    local beehive = entity("beehive")
    beehive:AddTag("beehive")

    local function make_bee(home)
        local b = entity("bee")
        b:AddTag("smallcreature")
        b:AddTag("bee")
        b.components.health = { IsDead = no, currenthealth = 100, maxhealth = 100 }
        b.components.homeseeker = home and { home = home } or nil
        return b
    end

    local box_bee = make_bee(beebox)
    local hermit_bee = make_bee(hermit_box)
    local wild_hive_bee = make_bee(beehive)
    local free_bee = make_bee(nil)

    local play_target = box_bee
    local play_node = {
        name = "play",
        getactionfn = function() return play_target and { target = play_target } or nil end,
    }
    local root_children = { follow_node, play_node }
    local brain = { inst = entity("catcoon"), bt = { root = { children = root_children } } }
    Companion.ConfigureBrain(brain)
    WhileNode, RunAway, FaceEntity, Wander = old_while, old_run, FaceEntity, Wander

    -- Ensure stop node was still inserted immediately before Follow.
    local follow_idx, stop_idx
    for i, n in ipairs(root_children) do
        if n.name == "Follow" then follow_idx = i end
        if n.name == "Wait by the spot Yuna picked" then stop_idx = i end
    end
    assert(follow_idx ~= nil and stop_idx == follow_idx - 1, "stop node must precede Follow")

    local cat = entity("catcoon")
    local set_calls, attack_calls = 0, 0
    cat.components.combat = {
        target = nil,
        CanTarget = yes,
        CalcDamage = function() return 25 end,
        SetTarget = function(self, t) set_calls = set_calls + 1 self.target = t end,
        DoAttack = function(self, t) attack_calls = attack_calls + 1 return t end,
    }
    cat.components.named = {}
    cat.components.sleeper = { IsAsleep = no, SetSleepTest = noop }
    cat.AddComponent = function(self, name) self.components[name] = self.components[name] or {} end
    cat.PickRandomGift = noop
    Companion.Attach(cat)

    -- Untamed wild Catcoon retains vanilla play action on Bee Box bee.
    assert(play_node.getactionfn(cat) ~= nil and play_node.getactionfn(cat).target == box_bee)

    -- Tamed Catcoon with Hunt enabled.
    cat._yuna_bond = {
        owner = "KU_BEE_OWNER",
        players = { KU_BEE_OWNER = { trust = 100 } },
        collar = { order = "free", hunt = true },
    }
    assert(play_node.getactionfn(cat) == nil, "tamed catcoon must not pounce/play with player beebox bee")
    play_target = hermit_bee
    assert(play_node.getactionfn(cat) == nil, "tamed catcoon must not pounce/play with hermit beebox bee")
    play_target = wild_hive_bee
    assert(play_node.getactionfn(cat) ~= nil and play_node.getactionfn(cat).target == wild_hive_bee)
    play_target = free_bee
    assert(play_node.getactionfn(cat) ~= nil and play_node.getactionfn(cat).target == free_bee)

    local candidates = { box_bee, hermit_bee }
    FindEntity = function(_, radius, fn)
        assert(radius == 12)
        for _, ent in ipairs(candidates) do
            if fn(ent) then return ent end
        end
    end
    assert(cat.components.combat.targetfn(cat) == nil, "targetfn must skip beebox and hermit beebox bees")
    cat.components.combat:SetTarget(box_bee)
    cat.components.combat:SetTarget(hermit_bee)
    assert(set_calls == 0 and cat.components.combat.target == nil)
    assert(cat.components.combat:DoAttack(box_bee) == nil and attack_calls == 0)
    assert(cat.components.combat:DoAttack(hermit_bee) == nil and attack_calls == 0)

    -- Wild beehive bee and homeless bee remain valid prey.
    candidates = { box_bee, wild_hive_bee }
    assert(cat.components.combat.targetfn(cat) == wild_hive_bee)
    cat.components.combat:SetTarget(wild_hive_bee)
    assert(set_calls == 1 and cat.components.combat.target == wild_hive_bee)
    assert(cat.components.combat:DoAttack(wild_hive_bee) == wild_hive_bee and attack_calls == 1)

    candidates = { hermit_bee, free_bee }
    assert(cat.components.combat.targetfn(cat) == free_bee)
    cat.components.combat:SetTarget(free_bee)
    assert(set_calls == 2 and cat.components.combat.target == free_bee)
    assert(cat.components.combat:DoAttack(free_bee) == free_bee and attack_calls == 2)

    -- Bee Box bee stinging Yuna must not make the companion duel or flee home.
    local old_companions = TheWorld._yuna_companions
    local owner = entity("yuna")
    owner.userid = "KU_BEE_OWNER"
    owner.DoPeriodicTask = noop
    owner.IsNear = yes
    cat.IsNear = yes
    cat.components.combat.target = nil
    cat.components.follower = { GetLeader = noop, StopFollowing = noop }
    cat.components.homeseeker = nil
    box_bee.components.combat = {}
    TheWorld._yuna_companions = { KU_BEE_OWNER = cat }
    Companion.Track(owner)
    owner:PushEvent("attacked", { attacker = box_bee })
    assert(cat._yuna_duel_target == nil and not cat._yuna_bond.retreating,
        "beebox bee stinging Yuna must not trigger duel or retreat")
    TheWorld._yuna_companions = old_companions

    FindEntity = old_find
end
print("OK: Bee Box bees protected from tamed Catcoon hunting, attacks, and CATPLAYAIR play")

-- HP-based Catcoon XP, 50% owner kill share anywhere (including Caves/stump),
-- Affectionate aura falloff & owner proximity, and Mosling spinning drive.
do
    local Progress = require("yuna_catcoon_progress")
    local Companion = require("yuna_catcoon_companion")
    local Bond = require("yuna_catcoon_bond")

    local function mob(prefab, max_hp, tags)
        local m = entity(prefab)
        m.components.health = { maxhealth = max_hp, currenthealth = max_hp, IsDead = no }
        for _, tag in ipairs(tags or {}) do m:AddTag(tag) end
        return m
    end

    assert(Progress.KillXP(mob("butterfly", 1)) == 2)
    assert(Progress.KillXP(mob("rabbit", 25)) == 8)
    assert(Progress.KillXP(mob("spider", 100)) == 16)
    assert(Progress.KillXP(mob("hound", 150)) == 20)
    assert(Progress.KillXP(mob("pigman", 250)) == 25)
    assert(Progress.KillXP(mob("spider_warrior", 400)) == 32)
    assert(Progress.KillXP(mob("deerclops", 4000, { "epic" })) == 222)
    assert(Progress.KillXP(mob("moose", 6000, { "epic" })) == 273)
    assert(Progress.KillXP(mob("dragonfly", 27500, { "epic" })) == 583)
    assert(Progress.KillXP(mob("mega_boss", 200000, { "epic" })) == 800)
    assert(Progress.OwnerKillXP(mob("rabbit", 25)) == 4)
    assert(Progress.OwnerKillXP(mob("spider", 100)) == 8)
    assert(Progress.OwnerKillXP(mob("deerclops", 4000, { "epic" })) == 111)
    assert(Progress.OwnerKillXP(mob("butterfly", 1)) == 1)

    for _, excl in ipairs({ "player", "playerghost", "wall", "structure", "companion", "nolife", "abigail", "shadowminion", "balloon", "FX", "DECOR" }) do
        assert(Progress.KillXP(mob("excluded", 500, { excl })) == 0, excl)
    end
    local p_mob = mob("fake_player", 150)
    p_mob.isplayer = true
    assert(Progress.KillXP(p_mob) == 0)

    -- Progress.Award supports living catcoon and living catcoonden, blocks spirit/pilot.
    local cat_xp = entity("catcoon")
    cat_xp.components.health:SetMaxHealth(150)
    cat_xp.components.combat = { defaultdamage = 25, SetDefaultDamage = function(self, v) self.defaultdamage = v end }
    cat_xp._yuna_bond = { owner = "KU_XP", players = { KU_XP = { trust = 100 } } }
    assert(Progress.Award(cat_xp, 10) == true and cat_xp._yuna_bond.xp == 10)
    cat_xp._yuna_pilot = true
    assert(Progress.Award(cat_xp, 10) == false and cat_xp._yuna_bond.xp == 10)
    cat_xp._yuna_pilot = nil

    local den_xp = entity("catcoonden")
    den_xp._yuna_bond = { owner = "KU_XP", players = { KU_XP = { trust = 100 } } }
    assert(Progress.Award(den_xp, 40) == true and den_xp._yuna_bond.level == 2 and den_xp._yuna_bond.xp == 8)
    den_xp._yuna_house = { spirit = true }
    assert(Progress.Award(den_xp, 20) == false and den_xp._yuna_bond.xp == 8)
    den_xp._yuna_house = nil

    -- Owner kill share via killed & entity_death, deduplication, feral/possessed kills, self-kill blocked,
    -- and Cave pending XP save/load + flush on surface.
    local old_listen, old_has_tag, old_companions = TheWorld.ListenForEvent, TheWorld.HasTag, TheWorld._yuna_companions
    local old_hook = TheWorld._yuna_kill_xp_hook
    local world_events = {}
    TheWorld.ListenForEvent = function(_, name, fn)
        world_events[name] = world_events[name] or {}
        table.insert(world_events[name], fn)
    end
    TheWorld._yuna_kill_xp_hook = nil
    local is_cave = false
    TheWorld.HasTag = function(_, tag) return tag == "cave" and is_cave end
    local function fire_world(name, data)
        for _, fn in ipairs(world_events[name] or {}) do fn(TheWorld, data) end
    end

    local owner = create()
    owner.userid = "KU_XP"
    local owner_tick
    owner.DoPeriodicTask = function(_, seconds, fn)
        if seconds == 1 then owner_tick = fn end
        return { Cancel = noop }
    end
    TheWorld._yuna_companions = { KU_XP = cat_xp }
    Companion.Track(owner)
    assert(owner_tick ~= nil)
    owner_tick(owner)
    assert(owner._yuna_has_catcoon == true)

    -- Deduplication: both entity_death and killed on same spider grant +8 XP once.
    local spider = mob("spider", 100)
    fire_world("entity_death", { inst = spider, afflicter = owner })
    owner:PushEvent("killed", { victim = spider })
    assert(cat_xp._yuna_bond.xp == 18)

    -- Non-Catcoon possessed animal kill grants 50% XP.
    local wild_pig = entity("pigman")
    wild_pig._yuna_pilot = owner
    local hound = mob("hound", 150)
    fire_world("entity_death", { inst = hound, afflicter = wild_pig })
    assert(cat_xp._yuna_bond.xp == 28)

    -- Self-kill grants 0 XP.
    cat_xp.components.health.maxhealth = 150
    fire_world("entity_death", { inst = cat_xp, afflicter = owner })
    assert(cat_xp._yuna_bond.xp == 28)

    -- Cave pending XP: save from surface, enter caves, kill Deerclops (+111 XP), save/load, flush on surface.
    local surf_save = {}
    owner:OnSave(surf_save)
    assert(surf_save.yuna_has_catcoon == true)

    is_cave = true
    TheWorld._yuna_companions = {}
    local cave_owner = create(surf_save)
    cave_owner.userid = "KU_XP"
    local cave_tick
    cave_owner.DoPeriodicTask = function(_, seconds, fn)
        if seconds == 1 then cave_tick = fn end
        return { Cancel = noop }
    end
    Companion.Track(cave_owner)
    cave_tick(cave_owner)
    local boss = mob("deerclops", 4000, { "epic" })
    fire_world("entity_death", { inst = boss, afflicter = cave_owner })
    assert(cave_owner._yuna_pending_catcoon_xp == 111)
    local cave_save = {}
    cave_owner:OnSave(cave_save)
    assert(cave_save.yuna_catcoon_xp == 111 and cave_save.yuna_has_catcoon == true)

    -- No pre-tame Cave XP accumulation.
    local untamed_yuna = create({ yuna_has_catcoon = false })
    untamed_yuna.userid = "KU_NO_PET"
    Companion.Track(untamed_yuna)
    local cave_spider = mob("spider", 100)
    fire_world("entity_death", { inst = cave_spider, afflicter = untamed_yuna })
    assert(untamed_yuna._yuna_pending_catcoon_xp == nil)

    -- Return to surface and flush pending XP into companion.
    is_cave = false
    TheWorld._yuna_companions = { KU_XP = cat_xp }
    local back_owner = create(cave_save)
    back_owner.userid = "KU_XP"
    local back_tick
    back_owner.DoPeriodicTask = function(_, seconds, fn)
        if seconds == 1 then back_tick = fn end
        return { Cancel = noop }
    end
    Companion.Track(back_owner)
    back_tick(back_owner)
    assert(back_owner._yuna_pending_catcoon_xp == nil and cat_xp._yuna_bond.level == 4 and cat_xp._yuna_bond.xp == 7)

    -- Stump-stored Catcoon receives 50% XP directly on den bond.
    TheWorld._yuna_companions = { KU_XP = den_xp }
    local pig = mob("pigman", 250)
    owner:PushEvent("killed", { victim = pig })
    assert(den_xp._yuna_bond.level == 2 and den_xp._yuna_bond.xp == 20)

    TheWorld.ListenForEvent = old_listen
    TheWorld.HasTag = old_has_tag
    TheWorld._yuna_companions = old_companions
    TheWorld._yuna_kill_xp_hook = old_hook

    -- Affectionate aura falloff, +8/min value, free+stay sleep test, and playerprox owner guard.
    local aff_cat = entity("catcoon")
    local prox_wakes = 0
    local sleeper_asleep = true
    local sleep_fn
    aff_cat.components.combat = { target = nil, CalcDamage = function() return 25 end, SetTarget = noop, DoAttack = noop, DropTarget = noop }
    aff_cat.components.named = {}
    aff_cat.components.sanityaura = {}
    aff_cat.components.sleeper = {
        IsAsleep = function() return sleeper_asleep end,
        WakeUp = function() prox_wakes = prox_wakes + 1 end,
        SetSleepTest = function(_, fn) sleep_fn = fn end,
        sleeptestfn = no,
    }
    local prox = {
        onnear = function() if sleeper_asleep then prox_wakes = prox_wakes + 1 end end,
        SetOnPlayerNear = function(self, fn) self.onnear = fn end,
    }
    aff_cat.components.playerprox = prox
    aff_cat.AddComponent = function(self, name) self.components[name] = self.components[name] or {} end
    aff_cat.PickRandomGift = noop
    aff_cat.last_wake_time = -999
    aff_cat.nap_interval = 30
    aff_cat._yuna_bond = {
        owner = owner.userid,
        collar = { order = "free", hunt = false },
        players = { [owner.userid] = { trust = 100, habits = { day = TheWorld.state.cycles, affectionate = 8, personality = "affectionate" } } },
    }
    Companion.Attach(aff_cat)
    assert(aff_cat.components.sanityaura.max_distsq == 64)
    assert(aff_cat.components.sanityaura.fallofffn(aff_cat, owner, 0) == 1)
    assert(aff_cat.components.sanityaura.fallofffn(aff_cat, owner, 36) == 1)
    near(aff_cat.components.sanityaura.fallofffn(aff_cat, owner, 49), 49 / 36)
    near(aff_cat.components.sanityaura.aurafn(aff_cat, owner), 8 / 60)
    -- Owner approaching must not wake tamed Catcoon; stranger still wakes it.
    local stranger = entity("wilson")
    stranger.userid = "KU_STRANGER"
    prox.onnear(aff_cat, owner)
    assert(prox_wakes == 0)
    prox.onnear(aff_cat, stranger)
    assert(prox_wakes == 1)
    -- Untamed Catcoon still wakes on Yuna.
    local saved_owner = aff_cat._yuna_bond.owner
    aff_cat._yuna_bond.owner = nil
    prox.onnear(aff_cat, owner)
    assert(prox_wakes == 2)
    aff_cat._yuna_bond.owner = saved_owner
    -- Free + stay orders both permit napping when nap_interval elapsed.
    sleeper_asleep = false
    local old_israining = TheWorld.state.israining
    TheWorld.state.israining = false
    aff_cat.sg.HasAnyStateTag = no
    assert(sleep_fn(aff_cat) == true and aff_cat.nap_length ~= nil)
    aff_cat._yuna_bond.collar.order = "stay"
    assert(sleep_fn(aff_cat) == true)
    TheWorld.state.israining = old_israining

    -- Must never fall through to vanilla SleepTest while heading home or busy with companion activities.
    local travel_cat = entity("catcoon")
    local travel_sleep_fn
    travel_cat.components.combat = { target = nil, CalcDamage = function() return 25 end, SetTarget = noop, DoAttack = noop, DropTarget = noop }
    travel_cat.components.named = {}
    travel_cat.components.sanityaura = {}
    travel_cat.components.sleeper = {
        IsAsleep = no,
        WakeUp = noop,
        SetSleepTest = function(_, fn) travel_sleep_fn = fn end,
        sleeptestfn = yes,
    }
    travel_cat.AddComponent = function(self, name) self.components[name] = self.components[name] or {} end
    travel_cat.PickRandomGift = noop
    travel_cat.last_wake_time = -999
    travel_cat.nap_interval = 30
    travel_cat.sg.HasAnyStateTag = no
    travel_cat._yuna_bond = {
        owner = owner.userid,
        collar = { order = "home", hunt = false },
        players = { [owner.userid] = { trust = 100 } },
    }
    Companion.Attach(travel_cat)
    travel_cat._yuna_homebound = true
    assert(travel_sleep_fn(travel_cat) == false, "must not sleep while going home (order=home)")
    travel_cat._yuna_bond.collar.order = "free"
    assert(travel_sleep_fn(travel_cat) == false, "must not sleep while returning home (order=free)")
    travel_cat._yuna_homebound = nil
    travel_cat._yuna_bond.retreating = true
    assert(travel_sleep_fn(travel_cat) == false, "must not sleep while retreating")
    travel_cat._yuna_bond.retreating = nil
    travel_cat._yuna_move = {}
    assert(travel_sleep_fn(travel_cat) == false, "must not sleep while moving to kit")
    travel_cat._yuna_move = nil
    travel_cat._yuna_fetch_ball = {}
    assert(travel_sleep_fn(travel_cat) == false, "must not sleep while fetching ball")
    travel_cat._yuna_fetch_ball = nil
    travel_cat._yuna_evade_target = entity("hound")
    travel_cat._yuna_evade_until = now + 8
    assert(travel_sleep_fn(travel_cat) == false, "must not sleep while evading danger")
    travel_cat._yuna_evade_target, travel_cat._yuna_evade_until = nil, nil
    assert(travel_sleep_fn(travel_cat) == true, "may sleep again once calm and idle")
end
print("OK: HP-based Catcoon XP, 50% owner share (stump/Caves), Affectionate aura and owner sleep")

do
    local old_sim = TheSim
    local found_ents = {}
    TheSim = {
        FindEntities = function(_, _, _, _, _, must)
            local out = {}
            for _, e in ipairs(found_ents) do
                local ok = true
                if must then
                    for _, tag in ipairs(must) do
                        if tag == "_combat" and not e.components.combat then ok = false end
                    end
                end
                if ok then table.insert(out, e) end
            end
            return out
        end,
    }
    local function place(e, x, z)
        e.px, e.pz = x, z
        e.Transform = { GetWorldPosition = function() return e.px, 0, e.pz end, SetRotation = function(_, r) e.rot = r end }
        e.GetDistanceSqToInst = function(self, other)
            local dx, dz = self.px - other.px, self.pz - other.pz
            return dx * dx + dz * dz
        end
        e.GetAngleToPoint = function(self, tx, _, tz)
            return math.floor(math.atan2(-(tz - self.pz), tx - self.px) * RADIANS + .5) % 360
        end
    end

    local pilot = create()
    place(pilot, 0, 0)
    local moss = entity("mossling")
    moss:AddTag("animal")
    moss:AddTag("yuna_can_attack")
    place(moss, 0, 0)
    local orig_keep = function() return false end
    local set_targets = {}
    local lm_dirs, lm_runs, lm_stops = {}, 0, 0
    moss.components.health = { currenthealth = 525, maxhealth = 525, IsDead = no }
    moss.components.combat = {
        target = nil,
        keeptargetfn = orig_keep,
        GetAttackRange = function() return 2 end,
        GetHitRange = function() return 2 end,
        CalcAttackRangeSq = function() return 6.25 end,
        CalcHitRangeSq = function() return 6.25 end,
        CanTarget = yes,
        GetCooldown = function() return 0 end,
        DropTarget = function(self) self.target = nil end,
        SetTarget = function(self, t) self.target = t table.insert(set_targets, t) end,
        SetKeepTargetFunction = function(self, fn) self.keeptargetfn = fn end,
        SetRetargetFunction = noop,
    }
    moss.components.locomotor = {
        Stop = function() lm_stops = lm_stops + 1 end,
        RunInDirection = function(_, d) lm_runs = lm_runs + 1 table.insert(lm_dirs, d) end,
        SetMoveDir = function(_, d) moss.move_dir = d end,
        WantsToMoveForward = no,
        SetExternalSpeedMultiplier = noop,
        RemoveExternalSpeedMultiplier = noop,
    }
    moss.sg = {
        sg = { name = "mossling", states = { spin_pre = {}, spin_loop = {} } },
        currentstate = { name = "spin_loop" },
        IsListeningForEvent = function(_, ev) return ev == "doattack" end,
        HasStateTag = function(_, tag) return tag == "busy" or tag == "spinning" end,
        statemem = {},
    }

    local neutral = entity("mossling")
    neutral:AddTag("animal")
    place(neutral, 1.5, 0)
    neutral.components.health = { currenthealth = 525, maxhealth = 525, IsDead = no }
    neutral.components.combat = { CanTarget = yes, CanBeAttacked = yes }

    local hostile = entity("spider")
    hostile:AddTag("hostile")
    place(hostile, 0, 1.5)
    hostile.components.health = { currenthealth = 100, maxhealth = 100, IsDead = no }
    hostile.components.combat = { CanTarget = yes, CanBeAttacked = yes }

    found_ents = { neutral }
    pilot.sg:GoToState("yuna_projection")
    local ss = pilot._projection
    place(ss.vessel, 0, 0)
    Spirit.Possess(pilot, ss.seq, moss)
    assert(ss.animal == moss and moss.components.combat.keeptargetfn ~= orig_keep)
    -- Vanilla keeptargetfn overridden so possessed Mosling keeps valid target.
    assert(moss.components.combat.keeptargetfn(moss, neutral) == true)

    -- WASD steers during spinning + busy without hitting unclicked neutral.
    Spirit.Drive(pilot, ss.seq, 90)
    ss.task.fn(pilot)
    assert(moss.move_dir == 90 and lm_runs == 1 and lm_dirs[1] == 90 and moss.components.combat.target == nil)

    -- Spinning near hostile spider without clicking acquires spider automatically.
    found_ents = { neutral, hostile }
    ss.task.fn(pilot)
    assert(moss.components.combat.target == hostile)

    -- Clicking neutral Mosling sets it as target and keeps hitting it even after WASD.
    moss.components.combat.target = nil
    Spirit.Drive(pilot, ss.seq, -1, false, neutral, false)
    ss.task.fn(pilot)
    assert(moss.components.combat.target == neutral)
    moss.components.combat.target = nil
    Spirit.Drive(pilot, ss.seq, 45)
    ss.task.fn(pilot)
    assert(moss.move_dir == 45 and moss.components.combat.target == neutral)

    -- Release restores original keeptargetfn.
    Spirit.Return(pilot, false)
    assert(moss.components.combat.keeptargetfn == orig_keep)
    TheSim = old_sim
end
print("OK: Mosling spinning WASD steering, clicked/hostile targeting, and keeptargetfn restore")

-- v2.0.5: Retreating/homebound/evading tamed Catcoon skips hiss stun-lock and gets 2x flee speed.
do
    -- 1) Spirit.ConfigureCatcoon skips hiss only while piloted or retreating/homebound/evading.
    local raw_hisses = 0
    local function EndPounce(inst)
        inst.sg:GoToState(inst.hiss and "hiss" or "idle")
    end
    local rgraph = { states = {
        hiss = { onenter = function() raw_hisses = raw_hisses + 1 end },
        pawgroundaction = { onenter = function() end },
        pounceplayaction = { onenter = function() end },
        pounceattack = { events = { animover = { fn = EndPounce } } },
        pounceplay = { events = { animover = { fn = EndPounce } } },
    } }
    graph_hooks.catcoon(rgraph)
    local cleared = 0
    local rcat = entity("catcoon")
    rcat.sg = { currentstate = { name = "idle" } }
    function rcat.sg:GoToState(name)
        self.currentstate.name = name
        if rgraph.states[name] and rgraph.states[name].onenter then
            rgraph.states[name].onenter(rcat)
        end
    end
    rcat.ClearBufferedAction = function() cleared = cleared + 1 end

    -- Wild or calm tamed Catcoon keeps native hiss.
    rcat.sg:GoToState("hiss")
    assert(raw_hisses == 1 and rcat.sg.currentstate.name == "hiss")
    rcat._yuna_bond = { owner = "u_yuna" }
    rcat.sg:GoToState("hiss")
    assert(raw_hisses == 2 and rcat.sg.currentstate.name == "hiss")

    -- Retreating, homebound, and active evade skip hiss without clearing buffered action.
    rcat._yuna_bond.retreating = true
    for _, jump in ipairs({ "pounceattack", "pounceplay" }) do
        rcat.sg:GoToState(jump)
        rcat.hiss = true
        rgraph.states[jump].events.animover.fn(rcat)
        assert(rcat.sg.currentstate.name == "idle" and not rcat.hiss)
    end
    rcat.hiss = true
    rcat.sg:GoToState("hiss")
    assert(raw_hisses == 2 and rcat.sg.currentstate.name == "idle" and not rcat.hiss and cleared == 0)

    rcat._yuna_bond.retreating = nil
    rcat._yuna_homebound = true
    rcat.hiss = true
    rcat.sg:GoToState("hiss")
    assert(raw_hisses == 2 and rcat.sg.currentstate.name == "idle" and not rcat.hiss and cleared == 0)

    rcat._yuna_homebound = nil
    rcat._yuna_evade_target = entity("spider")
    rcat._yuna_evade_until = GetTime() + 5
    rcat.hiss = true
    rcat.sg:GoToState("hiss")
    assert(raw_hisses == 2 and rcat.sg.currentstate.name == "idle" and not rcat.hiss and cleared == 0)

    -- Expired evade restores native hiss.
    rcat._yuna_evade_until = GetTime() - 1
    rcat.sg:GoToState("hiss")
    assert(raw_hisses == 3 and rcat.sg.currentstate.name == "hiss")

    -- 2) Companion Flee exits active hiss, applies 2.0x retreat speed, and cleans up across transitions.
    local old_ents = Ents
    local old_time = GetTime
    local tnow = 100
    GetTime = function() return tnow end
    local Companion = package.loaded["yuna_catcoon_companion"]
    local Bond = package.loaded["yuna_catcoon_bond"]
    local old_on_retreat = Bond.OnRetreatChanged
    Bond.OnRetreatChanged = Companion.SyncRetreatSpeed

    local owner = entity("yuna")
    owner.userid = "u_retreat"
    owner.components.leader = { AddFollower = noop }
    owner.components.age = { GetAge = function() return 100 end }
    owner.components.talker = { Say = noop }

    local stump = entity("catcoonden")
    stump:AddTag("catcoonden")
    local spider = entity("spider")
    spider:AddTag("hostile")
    spider.components.health = { currenthealth = 100, maxhealth = 100, IsDead = no }
    spider.components.combat = { defaultdamage = 20 }

    local fcat = entity("catcoon")
    fcat.GUID = 99051
    fcat.AddComponent = function(self, name) self.components[name] = self.components[name] or {} end
    local speed_mults = {}
    local scheduled = {}
    fcat.DoTaskInTime = function(_, dt, fn) table.insert(scheduled, { at = tnow + dt, fn = fn }) end
    fcat.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no, IsHurt = no }
    fcat.components.combat = {
        target = nil,
        DropTarget = function(self) self.target = nil end,
        CalcDamage = function() return 25 end,
    }
    fcat.components.follower = { GetLeader = function() return nil end, StopFollowing = noop }
    fcat.components.homeseeker = { home = stump }
    fcat.components.sleeper = { IsAsleep = no, WakeUp = noop, SetSleepTest = noop }
    fcat.components.locomotor = {
        Stop = noop,
        GoToPoint = noop,
        SetExternalSpeedMultiplier = function(_, src, key, val)
            speed_mults[key] = { src = src, val = val }
        end,
        RemoveExternalSpeedMultiplier = function(_, src, key)
            speed_mults[key] = nil
        end,
    }
    fcat.components.named = { SetName = noop }
    fcat.sg = {
        currentstate = { name = "hiss" },
        GoToState = function(self, name) self.currentstate.name = name end,
        HasAnyStateTag = no,
    }
    fcat.hiss = true
    fcat._yuna_bond = {
        owner = owner.userid,
        collar = { order = "follow", hunt = false },
        players = { [owner.userid] = { trust = 100, contentment = 100 } },
    }
    fcat._yuna_show_name = { set = noop, value = function() return false end }
    fcat.IsNear = yes
    fcat.IsInLimbo = no
    fcat.PushEvent = function(self, ev, data)
        if self._handlers and self._handlers[ev] then
            for _, fn in ipairs(self._handlers[ev]) do fn(self, data) end
        end
    end
    fcat.ListenForEvent = function(self, ev, fn)
        self._handlers = self._handlers or {}
        self._handlers[ev] = self._handlers[ev] or {}
        table.insert(self._handlers[ev], fn)
    end
    fcat.RemoveEventCallback = noop
    fcat.Transform = { GetWorldPosition = function() return 0, 0, 0 end }
    Ents = { [fcat.GUID] = fcat }

    Companion.Attach(fcat)
    -- First hit while already in hiss -> Flee exits hiss immediately and enables 2.0x speed.
    fcat:PushEvent("attacked", { attacker = spider })
    assert(fcat._yuna_bond.retreating == true and fcat._yuna_homebound == true)
    assert(fcat.sg.currentstate.name == "idle" and not fcat.hiss)
    assert(speed_mults.yuna_catcoon_retreat and speed_mults.yuna_catcoon_retreat.val == 2.0)

    -- yuna_pilot_changed clears speed during possession and Refresh restores it after release.
    fcat._yuna_pilot = owner
    fcat:PushEvent("yuna_pilot_changed")
    assert(speed_mults.yuna_catcoon_retreat == nil)
    fcat._yuna_pilot = nil
    Companion.Refresh(fcat)
    assert(speed_mults.yuna_catcoon_retreat and speed_mults.yuna_catcoon_retreat.val == 2.0)

    -- GoingHome clears retreating and removes speed multiplier.
    Companion.GoingHome(fcat, fcat._yuna_bond)
    assert(fcat._yuna_bond.retreating == nil and fcat._yuna_homebound == nil)
    assert(speed_mults.yuna_catcoon_retreat == nil)

    -- Re-trigger retreat then Command("follow") removes speed multiplier.
    fcat._yuna_bond.collar.hunt = false
    fcat:PushEvent("attacked", { attacker = spider })
    assert(speed_mults.yuna_catcoon_retreat and speed_mults.yuna_catcoon_retreat.val == 2.0)
    Companion.Command(owner, fcat.GUID, "follow")
    assert(fcat._yuna_bond.retreating == nil and speed_mults.yuna_catcoon_retreat == nil)

    -- Death clears speed multiplier.
    fcat:PushEvent("attacked", { attacker = spider })
    assert(speed_mults.yuna_catcoon_retreat and speed_mults.yuna_catcoon_retreat.val == 2.0)
    fcat.components.health.IsDead = yes
    fcat:PushEvent("death")
    assert(speed_mults.yuna_catcoon_retreat == nil)
    fcat.components.health.IsDead = no
    fcat._yuna_bond.retreating = nil
    fcat._yuna_homebound = nil

    -- No safe stump -> evade mode grants 2.0x speed and clears on expiry task.
    fcat.components.homeseeker.home = nil
    fcat.sg.currentstate.name = "hiss"
    fcat.hiss = true
    fcat:PushEvent("attacked", { attacker = spider })
    assert(fcat._yuna_evade_target == spider and fcat.sg.currentstate.name == "idle" and not fcat.hiss)
    assert(speed_mults.yuna_catcoon_retreat and speed_mults.yuna_catcoon_retreat.val == 2.0)
    tnow = 109
    for _, job in ipairs(scheduled) do
        if job.at <= tnow then job.fn(fcat) end
    end
    assert(speed_mults.yuna_catcoon_retreat == nil and fcat._yuna_evade_target == nil)

    -- Lost/burnt stump cleared via SyncRetreatSpeed when bond.retreating/homebound are cleared.
    fcat.components.homeseeker.home = stump
    fcat:PushEvent("attacked", { attacker = spider })
    assert(speed_mults.yuna_catcoon_retreat and speed_mults.yuna_catcoon_retreat.val == 2.0)
    fcat._yuna_homebound = nil
    fcat._yuna_bond.retreating = nil
    Bond.OnRetreatChanged(fcat)
    assert(speed_mults.yuna_catcoon_retreat == nil)

    Bond.OnRetreatChanged = old_on_retreat
    Ents = old_ents
    GetTime = old_time
end
print("OK: Catcoon retreat skips hiss stun-lock and manages 2x flee speed cleanly")

-- Unreleased v2.0.6 fixes: Peaceful mode blocks all retaliation, dangerous smallcreatures excluded from IsPrey,
-- Hunt mode retreats on low HP / outnumbered wild bees, and Free mode returns home immediately at <=40% HP.
do
    local old_ents = Ents
    local old_sim = TheSim
    local old_find = FindEntity
    local old_all = AllPlayers
    local old_state = TheWorld.state
    local Companion = package.loaded["yuna_catcoon_companion"]
    local Routine = require("yuna_catcoon_routine")

    TheWorld.state = { cycles = 1, time = 0.25 }
    AllPlayers = {}
    local nearby_mobs = {}
    TheSim = { FindEntities = function() return nearby_mobs end }

    local owner = entity("yuna")
    owner.userid = "u_peace_test"
    owner.components.leader = { AddFollower = noop }
    owner.components.age = { GetAge = function() return 100 end }
    owner.components.talker = { Say = noop }

    local stump = entity("catcoonden")
    stump:AddTag("catcoonden")

    local function make_mob(prefab, tags, hp, dmg)
        local m = entity(prefab)
        for _, tg in ipairs(tags) do m:AddTag(tg) end
        m.components.health = { currenthealth = hp, maxhealth = hp, IsDead = no }
        m.components.combat = { defaultdamage = dmg, target = nil, CanTarget = yes }
        m.Transform = { GetWorldPosition = function() return 0, 0, 0 end }
        return m
    end

    local wild_bee = make_mob("bee", { "smallcreature", "bee" }, 100, 10)
    local wild_bee2 = make_mob("bee", { "smallcreature", "bee" }, 100, 10)
    local idle_spider = make_mob("spider", { "smallcreature", "spider" }, 100, 20)
    local killer_bee = make_mob("killerbee", { "smallcreature", "bee", "killer", "scarytoprey" }, 100, 10)
    local penguin = make_mob("penguin", { "smallcreature", "scarytoprey" }, 150, 33)
    local mosquito = make_mob("mosquito", { "smallcreature", "mosquito" }, 100, 3)
    local fruitdragon = make_mob("fruitdragon", { "smallcreature", "scarytoprey" }, 900, 30)

    local set_calls, atk_calls = 0, 0
    local speed_mults = {}
    local pcat = entity("catcoon")
    pcat.GUID = 99061
    pcat.AddComponent = function(self, name) self.components[name] = self.components[name] or {} end
    pcat.components.health = { currenthealth = 160, maxhealth = 160, IsDead = no, IsHurt = function(self) return self.currenthealth < self.maxhealth end }
    pcat.components.combat = {
        target = nil,
        CanTarget = yes,
        CalcDamage = function() return 27 end,
        SetTarget = function(self, t) set_calls = set_calls + 1 self.target = t end,
        DropTarget = function(self) self.target = nil end,
        DoAttack = function(self, t) atk_calls = atk_calls + 1 return t end,
    }
    pcat.components.follower = { GetLeader = noop, StopFollowing = noop }
    pcat.components.homeseeker = { home = stump }
    pcat.components.sleeper = { IsAsleep = no, WakeUp = noop, SetSleepTest = noop }
    pcat.components.locomotor = {
        Stop = noop,
        GoToPoint = noop,
        SetExternalSpeedMultiplier = function(_, _, key, val) speed_mults[key] = val end,
        RemoveExternalSpeedMultiplier = function(_, _, key) speed_mults[key] = nil end,
    }
    pcat.components.named = {}
    pcat.sg = { currentstate = { name = "idle" }, GoToState = function(self, n) self.currentstate.name = n end, HasAnyStateTag = no }
    pcat.IsNear = yes
    pcat.IsInLimbo = no
    pcat.PickRandomGift = noop
    pcat.Transform = { GetWorldPosition = function() return 0, 0, 0 end }
    pcat.PushEvent = function(self, ev, data)
        if self._handlers and self._handlers[ev] then
            for _, fn in ipairs(self._handlers[ev]) do fn(self, data) end
        end
    end
    pcat.ListenForEvent = function(self, ev, fn)
        self._handlers = self._handlers or {}
        self._handlers[ev] = self._handlers[ev] or {}
        table.insert(self._handlers[ev], fn)
    end
    pcat._yuna_bond = {
        owner = owner.userid,
        collar = { order = "stay", hunt = false },
        players = { [owner.userid] = { trust = 96, contentment = 95 } },
    }
    Ents = { [pcat.GUID] = pcat }
    Companion.Attach(pcat)

    -- a) Peaceful mode blocks SetTarget/DoAttack on bee and flees at 2x speed when attacked.
    pcat.components.combat:SetTarget(wild_bee)
    assert(set_calls == 0 and pcat.components.combat.target == nil)
    assert(pcat.components.combat:DoAttack(wild_bee) == nil and atk_calls == 0)
    pcat:PushEvent("attacked", { attacker = wild_bee })
    assert(pcat._yuna_bond.retreating == true and pcat._yuna_homebound == true and speed_mults.yuna_catcoon_retreat == 2.0)

    -- Reset for Hunt tests.
    Companion.GoingHome(pcat, pcat._yuna_bond)
    pcat._yuna_bond.collar.order = "stay"
    pcat._yuna_bond.collar.hunt = true
    pcat._yuna_bond.retreating = nil
    pcat._yuna_homebound = nil
    pcat.components.health.currenthealth = 160

    -- b) Dangerous smallcreatures are NOT treated as harmless IsPrey.
    for _, bad in ipairs({ killer_bee, penguin, mosquito, fruitdragon }) do
        pcat.components.combat:SetTarget(bad)
        assert(pcat.components.combat.target == nil, "should block " .. bad.prefab)
        assert(pcat.components.combat:DoAttack(bad) == nil, "should block attack on " .. bad.prefab)
    end

    -- e) HasHealthAdvantage with owner == nil does NOT count idle nearby mobs (combat.target == nil).
    nearby_mobs = { wild_bee, idle_spider }
    FindEntity = function(_, _, fn)
        return fn(wild_bee) and wild_bee or nil
    end
    assert(pcat.components.combat.targetfn(pcat) == wild_bee, "idle spider must not count against bee when owner is nil")
    pcat.components.combat:SetTarget(wild_bee)
    assert(set_calls == 1 and pcat.components.combat.target == wild_bee)
    assert(pcat.components.combat:DoAttack(wild_bee) == wild_bee and atk_calls == 1)

    -- c) Hunt mode retreats when attacked by wild bee at <=10% safety floor or hurt against 4 bees.
    local wild_bee3 = make_mob("bee", { "smallcreature", "bee" }, 100, 10)
    local wild_bee4 = make_mob("bee", { "smallcreature", "bee" }, 100, 10)
    nearby_mobs = { wild_bee, wild_bee2, wild_bee3, wild_bee4 }
    pcat.components.health.currenthealth = 100
    pcat:PushEvent("attacked", { attacker = wild_bee })
    assert(pcat._yuna_bond.retreating == true and pcat._yuna_homebound == true, "hurt against 4 bees should retreat")
    Companion.GoingHome(pcat, pcat._yuna_bond)
    nearby_mobs = { wild_bee }
    pcat._yuna_bond.collar.order = "stay"
    pcat._yuna_bond.collar.hunt = true
    pcat.components.combat.target = nil
    pcat.components.health.currenthealth = 16 -- exactly 10% safety floor of 160
    assert(pcat.components.combat:DoAttack(wild_bee) == nil and pcat._yuna_bond.retreating == true)
    Companion.GoingHome(pcat, pcat._yuna_bond)
    pcat._yuna_bond.collar.order = "stay"
    pcat._yuna_bond.collar.hunt = true
    pcat.components.combat.target = nil
    pcat:PushEvent("attacked", { attacker = wild_bee })
    assert(pcat._yuna_bond.retreating == true and pcat._yuna_homebound == true)

    -- d) Free mode at <=40% HP (10/160) immediately heads home and GoingHome schedules full-HP recovery.
    Companion.GoingHome(pcat, pcat._yuna_bond)
    pcat._yuna_bond.collar.order = "stay"
    pcat._yuna_bond.collar.hunt = false
    pcat._yuna_bond.heal_to_full = nil
    pcat._yuna_bond.rest_until = nil
    pcat.components.combat.target = nil
    pcat.components.health.currenthealth = 10
    Companion.Command(owner, pcat.GUID, "free")
    assert(pcat._yuna_bond.collar.order == "free" and pcat._yuna_homebound == true and pcat._yuna_bond.heal_to_full == true)
    Companion.GoingHome(pcat, pcat._yuna_bond)
    assert(pcat._yuna_bond.heal_to_full == true)
    local wait_s = Routine.Wait(pcat._yuna_bond)
    assert(wait_s >= math.ceil(150 / 160 * TUNING.TOTAL_DAY_TIME) - 1, "expected full recovery rest, got " .. tostring(wait_s))

    -- Cleanup globals.
    Ents = old_ents
    TheSim = old_sim
    FindEntity = old_find
    AllPlayers = old_all
    TheWorld.state = old_state
end
print("OK: Peaceful blocks retaliation, dangerous smallcreatures excluded, Hunt retreats, Free heals at <=40% HP")

-- Unreleased v2.0.6 fix: tamed Catcoon uses real attack/pounceattack against combat cattoyairborne targets.
do
    local vanilla_doattack = 0
    local air_graph = {
        states = {
            hiss = { onenter = function() end },
            pawgroundaction = { onenter = function() end },
            pounceplayaction = { onenter = function() end },
        },
        events = {
            doattack = {
                fn = function(inst)
                    vanilla_doattack = vanilla_doattack + 1
                    inst.sg:GoToState("pounceplay")
                end,
            },
        },
    }
    graph_hooks.catcoon(air_graph)

    local last_state, last_target
    local acat = entity("catcoon")
    acat.components.health = { IsDead = no }
    acat.sg = { currentstate = { name = "idle" }, HasStateTag = no }
    function acat.sg:GoToState(name, target)
        self.currentstate.name = name
        last_state, last_target = name, target
    end
    local dist_sq = 4
    acat.GetDistanceSqToInst = function() return dist_sq end

    local combat_bee = entity("bee")
    combat_bee:AddTag("cattoyairborne")
    combat_bee.components.combat = { defaultdamage = 10 }

    local butterfly = entity("butterfly")
    butterfly:AddTag("cattoyairborne")
    butterfly.components.combat = { defaultdamage = 0 }

    -- Wild Catcoon keeps vanilla pounceplay on bee.
    air_graph.events.doattack.fn(acat, { target = combat_bee })
    assert(vanilla_doattack == 1 and last_state == "pounceplay")

    -- Tamed Catcoon uses attack at melee range (<= 3) and pounceattack beyond melee range (> 3).
    acat._yuna_bond = { owner = "u_air_test" }
    dist_sq = 4
    air_graph.events.doattack.fn(acat, { target = combat_bee })
    assert(vanilla_doattack == 1 and last_state == "attack" and last_target == combat_bee)

    dist_sq = 16
    air_graph.events.doattack.fn(acat, { target = combat_bee })
    assert(vanilla_doattack == 1 and last_state == "pounceattack" and last_target == combat_bee)

    -- Tamed Catcoon keeps vanilla pounceplay on harmless butterfly (defaultdamage = 0).
    air_graph.events.doattack.fn(acat, { target = butterfly })
    assert(vanilla_doattack == 2 and last_state == "pounceplay")
end
print("OK: Tamed Catcoon uses attack/pounceattack against combat cattoyairborne and preserves pounceplay for butterflies")

-- v2.0.6: Tactical combat AI (TTK x DPS + recent real DPS, safe kiting, combat agility, no pounceattack hiss).
do
    local old_ents = Ents
    local old_sim = TheSim
    local old_time = GetTime
    local old_map = TheWorld.Map
    local old_vec3 = Vector3
    local tnow = 200
    GetTime = function() return tnow end
    TheWorld.Map = { IsPassableAtPoint = yes }
    Vector3 = function(x, y, z) return { x = x, y = y, z = z } end
    local Progress = require("yuna_catcoon_progress")
    local Companion = package.loaded["yuna_catcoon_companion"]

    -- 1) Progress.AttackPeriod scales L1 = 2.0s -> L20 = 1.6s and applies via Progress.Apply.
    near(Progress.AttackPeriod({ level = 1 }), 2.0)
    near(Progress.AttackPeriod({ level = 20 }), 1.6)
    local pcat = entity("catcoon")
    local applied_period
    pcat._yuna_bond = { owner = "u_prog", level = 20 }
    pcat.components.health = { maxhealth = 150, currenthealth = 150, SetCurrentHealth = function(self, v) self.currenthealth = v end }
    pcat.components.combat = {
        defaultdamage = 25,
        SetDefaultDamage = function(self, v) self.defaultdamage = v end,
        SetAttackPeriod = function(self, p) applied_period = p self.min_attack_period = p end,
    }
    Progress.Apply(pcat)
    near(applied_period, 1.6)

    -- 2) COMBAT_SPEED_KEY scales L1=1.10 -> L20=1.50, never stacks with RETREAT_SPEED_KEY, clears cleanly.
    local mults = {}
    local tcat = entity("catcoon")
    tcat.GUID = 99066
    tcat.AddComponent = function(self, name) self.components[name] = self.components[name] or {} end
    tcat.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no, IsHurt = no, SetCurrentHealth = function(self, v) self.currenthealth = v end }
    tcat.components.combat = {
        target = nil, defaultdamage = 25, min_attack_period = 2.0,
        SetDefaultDamage = function(self, v) self.defaultdamage = v end,
        SetAttackPeriod = function(self, p) self.min_attack_period = p end,
        CanTarget = yes, DropTarget = function(self) self.target = nil end,
        CalcDamage = function() return 25 end,
    }
    tcat.components.follower = { GetLeader = noop, StopFollowing = noop }
    tcat.components.homeseeker = { home = entity("catcoonden") }
    tcat.components.sleeper = { IsAsleep = no, WakeUp = noop, SetSleepTest = noop }
    tcat.components.locomotor = {
        SetExternalSpeedMultiplier = function(_, _, key, val) mults[key] = val end,
        RemoveExternalSpeedMultiplier = function(_, _, key) mults[key] = nil end,
    }
    tcat.components.named = {}
    tcat.sg = { currentstate = { name = "idle" }, GoToState = function(self, n) self.currentstate.name = n end, HasAnyStateTag = no }
    tcat.IsNear = yes
    tcat.IsInLimbo = no
    tcat.PickRandomGift = noop
    tcat.Transform = { GetWorldPosition = function() return 0, 0, 0 end }
    tcat.PushEvent = function(self, ev, data)
        if self._handlers and self._handlers[ev] then
            for _, fn in ipairs(self._handlers[ev]) do fn(self, data) end
        end
    end
    tcat.ListenForEvent = function(self, ev, fn)
        self._handlers = self._handlers or {}
        self._handlers[ev] = self._handlers[ev] or {}
        table.insert(self._handlers[ev], fn)
    end
    tcat._yuna_bond = {
        owner = "u_tac",
        level = 1,
        collar = { order = "stay", hunt = true },
        players = { u_tac = { trust = 100, contentment = 100 } },
    }
    Ents = { [tcat.GUID] = tcat }
    Companion.Attach(tcat)

    local function mk_mob(prefab, tags, hp, dmg, period, x, z)
        local m = entity(prefab)
        for _, tg in ipairs(tags) do m:AddTag(tg) end
        m.components.health = { currenthealth = hp, maxhealth = hp, IsDead = no }
        m.components.combat = { defaultdamage = dmg, min_attack_period = period or 2.0, target = nil, CanTarget = yes }
        m.Transform = { GetWorldPosition = function() return x or 0, 0, z or 0 end }
        return m
    end

    local nearby = {}
    TheSim = { FindEntities = function() return nearby end }
    local bee1 = mk_mob("bee", { "smallcreature", "bee" }, 100, 10, 2.0, 2, 0)
    local bee2 = mk_mob("bee", { "smallcreature", "bee" }, 100, 10, 2.0, 2, 2)
    local bee3 = mk_mob("bee", { "smallcreature", "bee" }, 100, 10, 2.0, 2, -2)
    local sp1 = mk_mob("spider", { "smallcreature", "spider" }, 100, 20, 2.0, 2, 0)
    local sp2 = mk_mob("spider", { "smallcreature", "spider" }, 100, 20, 2.0, 2, 2)
    local hound = mk_mob("hound", { "monster", "hound" }, 150, 20, 2.0, 2, 0)
    local warrior = mk_mob("spider_warrior", { "monster", "spider" }, 400, 20, 2.0, 2, 0)
    local tallbird = mk_mob("tallbird", { "scarytoprey" }, 800, 50, 2.0, 2, 0)

    -- Combat speed L1 = 1.10, clears on drop, never stacks with retreat 2.0.
    tcat.components.combat.target = bee1
    tcat:PushEvent("newcombattarget", { target = bee1 })
    near(mults.yuna_catcoon_combat, 1.10)
    assert(mults.yuna_catcoon_retreat == nil)
    tcat._yuna_bond.level = 20
    Progress.Apply(tcat)
    Companion.SyncRetreatSpeed(tcat)
    near(mults.yuna_catcoon_combat, 1.50)
    tcat._yuna_bond.retreating = true
    tcat._yuna_homebound = true
    Companion.SyncRetreatSpeed(tcat)
    near(mults.yuna_catcoon_retreat, 2.0)
    assert(mults.yuna_catcoon_combat == nil, "combat and retreat speeds must not stack")
    tcat._yuna_bond.retreating = nil
    tcat._yuna_homebound = nil
    tcat.components.combat.target = nil
    tcat:PushEvent("droppedtarget", { target = bee1 })
    assert(mults.yuna_catcoon_combat == nil and mults.yuna_catcoon_retreat == nil)

    -- 3) Discrete Turn Forecast + Anti-Burst Volley Guard + Checkmate + Adaptive Real-DPS.
    local sp3 = mk_mob("spider", { "smallcreature", "spider" }, 100, 20, 3.0, 2, -2)
    sp1.components.combat.min_attack_period = 3.0
    sp2.components.combat.min_attack_period = 3.0
    local frog1 = mk_mob("frog", { "smallcreature", "frog" }, 100, 10, 1.0, 2, 0)
    local frog2 = mk_mob("frog", { "smallcreature", "frog" }, 100, 10, 1.0, 2, 2)
    local pig = mk_mob("pigman", { "pig" }, 250, 33, 3.0, 2, 0)
    local merm = mk_mob("merm", { "merm" }, 500, 30, 3.0, 2, 0)
    local hnd2 = mk_mob("hound", { "monster", "hound" }, 150, 20, 2.0, 2, 2)
    local knight = mk_mob("knight", { "chess", "hostile" }, 900, 40, 2.0, 2, 0)

    tcat._yuna_bond.level = 1
    Progress.Apply(tcat)
    tcat.components.health.currenthealth = 200
    nearby = { bee1 }
    assert(Companion.HasHealthAdvantage(tcat, bee1, nil) == true, "L1 vs 1 bee should accept")
    nearby = { bee1, bee2 }
    assert(Companion.HasHealthAdvantage(tcat, bee1, nil) == true, "L1 vs 2 bees should accept")
    nearby = { bee1, bee2, bee3 }
    assert(Companion.HasHealthAdvantage(tcat, bee1, nil) == true, "L1 (200 HP) vs 3 bees should accept")
    nearby = { sp1 }
    assert(Companion.HasHealthAdvantage(tcat, sp1, nil) == true, "L1 vs 1 spider should accept")
    nearby = { sp1, sp2 }
    assert(Companion.HasHealthAdvantage(tcat, sp1, nil) == true, "L1 vs 2 spiders should accept")
    nearby = { sp1, sp2, sp3 }
    assert(Companion.HasHealthAdvantage(tcat, sp1, nil) == true, "L1 (200 HP) hybrid vs 3 spiders should assist while healthy")
    tcat.components.health.currenthealth = 110
    assert(Companion.HasHealthAdvantage(tcat, sp1, nil) == false, "L1 (110 HP) vs 3 spiders must retreat from pack danger")
    tcat.components.health.currenthealth = 200
    nearby = { hound }
    assert(Companion.HasHealthAdvantage(tcat, hound, nil) == true, "L1 vs 1 hound should accept")
    nearby = { hound, hnd2 }
    assert(Companion.HasHealthAdvantage(tcat, hound, nil) == true, "L1 (200 HP) hybrid vs 2 hounds should assist while healthy")
    tcat.components.health.currenthealth = 100
    assert(Companion.HasHealthAdvantage(tcat, hound, nil) == false, "L1 (100 HP) vs 2 hounds must retreat from pack danger")
    local hnd3 = mk_mob("hound", { "monster", "hound" }, 150, 20, 2.0, -2, 0)
    nearby = { hound, hnd2, hnd3 }
    tcat.components.health.currenthealth = 149
    assert(Companion.HasHealthAdvantage(tcat, hound, nil) == false, "L1 (149 HP) vs 3 hounds must retreat from pack danger")
    tcat.components.health.currenthealth = 200
    nearby = { pig }
    assert(Companion.HasHealthAdvantage(tcat, pig, nil) == true, "L1 (200 HP) vs 1 pigman should assist while healthy")
    tcat.components.health.currenthealth = 99
    assert(Companion.HasHealthAdvantage(tcat, pig, nil) == false, "L1 (99 HP) vs 1 pigman must retreat at <=3 hits")

    -- Realistic base-period win forecast finishes a 25 HP wild Catcoon even at <=3 hits.
    local wc_low = mk_mob("catcoon", { "smallcreature", "catcoon" }, 25, 25, 2.0, 2, 0)
    tcat.components.health.currenthealth = 75
    nearby = { wc_low }
    assert(Companion.HasHealthAdvantage(tcat, wc_low, nil) == true, "L1 (75 HP) should finish 25 HP wild catcoon via realistic forecast")

    -- Lv 10 hybrid assists while healthy and retreats at <=3 hits on unwinnable heavy hitters.
    tcat._yuna_bond.level = 10
    Progress.Apply(tcat)
    tcat.components.health.currenthealth = 245
    nearby = { frog1, frog2 }
    assert(Companion.HasHealthAdvantage(tcat, frog1, nil) == true, "L10 vs 2 frogs should accept")
    nearby = { bee1, bee2, bee3 }
    assert(Companion.HasHealthAdvantage(tcat, bee1, nil) == true, "L10 vs 3 bees should accept")
    nearby = { sp1, sp2, sp3 }
    assert(Companion.HasHealthAdvantage(tcat, sp1, nil) == true, "L10 vs 3 spiders should accept")
    nearby = { pig }
    assert(Companion.HasHealthAdvantage(tcat, pig, nil) == true, "L10 vs 1 pigman should accept")
    nearby = { warrior }
    assert(Companion.HasHealthAdvantage(tcat, warrior, nil) == true, "L10 vs 1 spider_warrior should accept")
    nearby = { merm }
    assert(Companion.HasHealthAdvantage(tcat, merm, nil) == true, "L10 (245 HP) hybrid vs 1 merm should assist while healthy")
    nearby = { hound, hnd2 }
    assert(Companion.HasHealthAdvantage(tcat, hound, nil) == true, "L10 (245 HP) vs 2 hounds should accept")
    nearby = { tallbird }
    assert(Companion.HasHealthAdvantage(tcat, tallbird, nil) == true, "L10 (245 HP) hybrid vs 1 tallbird should assist while healthy")
    tcat.components.health.currenthealth = 150
    assert(Companion.HasHealthAdvantage(tcat, tallbird, nil) == false, "L10 (150 HP) vs 1 tallbird must retreat at <=3 hits")
    tcat.components.health.currenthealth = 245
    nearby = { knight }
    assert(Companion.HasHealthAdvantage(tcat, knight, nil) == true, "L10 (245 HP) hybrid vs 1 knight should assist while healthy")
    tcat.components.health.currenthealth = 120
    assert(Companion.HasHealthAdvantage(tcat, knight, nil) == false, "L10 (120 HP) vs 1 knight must retreat at <=3 hits")

    -- Anti-Burst Volley Guard: 65 HP vs 3 spiders ready to bite together (burst=60).
    tcat.components.health.currenthealth = 65
    nearby = { sp1, sp2, sp3 }
    assert(Companion.HasHealthAdvantage(tcat, sp1, nil) == false, "anti-burst must retreat before triple spider bite")

    -- Checkmate: 25 HP vs lone 20 HP spider on cooldown -> stay and finish!
    local weak_sp = mk_mob("spider", { "smallcreature", "spider" }, 20, 20, 3.0, 2, 0)
    weak_sp.components.combat.GetCooldown = function() return 2.0 end
    tcat.components.combat.GetCooldown = function() return 0 end
    tcat.components.health.currenthealth = 25
    nearby = { weak_sp }
    assert(Companion.HasHealthAdvantage(tcat, weak_sp, nil) == true, "checkmate must finish 1-hit kill before enemy hits")
    tcat.components.combat.GetCooldown = nil

    -- Adaptive real-DPS calibration: 2 heavy recent hits (60 + 60 in 4 s = 30 DPS) forces retreat.
    tcat.components.health.currenthealth = 75
    nearby = { bee1 }
    tcat._yuna_recent_hits = { { t = tnow - 1, dmg = 60 }, { t = tnow, dmg = 60 } }
    assert(Companion.HasHealthAdvantage(tcat, bee1, nil) == false, "high real DPS spike should retreat")
    -- Expired hits pruned by RecentDPS must not crash on #cat._yuna_recent_hits.
    tcat._yuna_recent_hits = { { t = tnow - 10, dmg = 60 }, { t = tnow - 9, dmg = 60 } }
    assert(Companion.HasHealthAdvantage(tcat, bee1, nil) == true, "expired recent hits must not error or trigger spike")
    assert(tcat._yuna_recent_hits == nil)
    tcat._yuna_recent_hits = nil

    tcat._yuna_bond.level = 20
    Progress.Apply(tcat)
    tcat.components.health.currenthealth = 455
    nearby = { bee1, bee2, bee3 }
    assert(Companion.HasHealthAdvantage(tcat, bee1, nil) == true, "L20 vs 3 bees should accept")
    nearby = { sp1, sp2 }
    assert(Companion.HasHealthAdvantage(tcat, sp1, nil) == true, "L20 vs 2 spiders should accept")
    nearby = { warrior }
    assert(Companion.HasHealthAdvantage(tcat, warrior, nil) == true, "L20 vs 1 spider_warrior should accept")
    nearby = { tallbird }
    assert(Companion.HasHealthAdvantage(tcat, tallbird, nil) == true, "L20 (455 HP) hybrid vs tallbird should assist while healthy")
    tcat.components.health.currenthealth = 150
    assert(Companion.HasHealthAdvantage(tcat, tallbird, nil) == false, "L20 (150 HP) vs tallbird must retreat at <=3 hits")

    -- 4) Forced kiting removed: Companion.FindSafeKitePoint must be nil.
    assert(Companion.FindSafeKitePoint == nil, "FindSafeKitePoint must be removed in 2.0.63")

    -- 5) Multi-mob duel handoff: killing sp1 while sp2 is engaged transfers _yuna_duel_target to sp2.
    local duel_owner = entity("yuna")
    duel_owner.userid = "u_tac"
    tcat._yuna_bond.level = 20
    Progress.Apply(tcat)
    tcat.components.health.currenthealth = 455
    tcat.components.combat.SetTarget = function(self, tgt) self.target = tgt end
    sp1:AddTag("hostile")
    sp2:AddTag("hostile")
    sp1.components.combat.target = tcat
    sp2.components.combat.target = tcat
    tcat._yuna_duel_target = sp1
    tcat._yuna_duel_owner = duel_owner
    nearby = { sp1, sp2 }
    tcat:PushEvent("killed", { victim = sp1 })
    assert(tcat._yuna_duel_target == sp2 and tcat._yuna_duel_owner == duel_owner and tcat.components.combat.target == sp2,
        "killing primary duel target must hand off to engaged sp2")
    tcat._yuna_duel_target, tcat._yuna_duel_owner = nil, nil
    tcat.components.combat.target = nil

    -- Bee Box bee must be ignored by both PickBestTarget and duel handoff even if targeting the Catcoon.
    local home_box = entity("beebox")
    home_box:AddTag("beebox")
    home_box:AddTag("playerowned")
    local domestic_bee = mk_mob("bee", { "smallcreature", "bee" }, 50, 10, 2.0, 1, 0)
    domestic_bee.components.homeseeker = { home = home_box }
    domestic_bee.components.combat.target = tcat
    tcat._yuna_duel_target = sp1
    tcat._yuna_duel_owner = duel_owner
    tcat.components.combat.target = sp1
    nearby = { sp1, domestic_bee }
    tcat:PushEvent("killed", { victim = sp1 })
    assert(tcat._yuna_duel_target == nil and tcat.components.combat.target ~= domestic_bee,
        "duel handoff must skip Bee Box bee")
    local attack_calls = 0
    local old_do_attack = tcat.components.combat.DoAttack
    tcat._yuna_duel_target = sp1
    tcat.components.combat.target = sp1
    tcat:PushEvent("attacked", { attacker = sp1, damage = 5 })
    assert(tcat.components.combat.target ~= domestic_bee, "PickBestTarget must skip Bee Box bee")
    tcat._yuna_duel_target, tcat._yuna_duel_owner = nil, nil
    tcat.components.combat.target = nil

    -- 6) pounceattack clears inst.hiss on tamed Catcoon, preserves it on wild Catcoon.
    local pgraph = {
        states = {
            hiss = { onenter = noop },
            pawgroundaction = { onenter = noop },
            pounceplayaction = { onenter = noop },
            pounceattack = { onenter = function(inst) inst.hiss = true end },
        },
    }
    graph_hooks.catcoon(pgraph)
    local hcat = entity("catcoon")
    hcat.hiss = false
    pgraph.states.pounceattack.onenter(hcat)
    assert(hcat.hiss == true, "wild catcoon preserves pounceattack hiss")
    hcat._yuna_bond = { owner = "u_hiss" }
    pgraph.states.pounceattack.onenter(hcat)
    assert(hcat.hiss == false, "tamed catcoon disables pounceattack hiss")

    Ents = old_ents
    TheSim = old_sim
    GetTime = old_time
    TheWorld.Map = old_map
    Vector3 = old_vec3
end
print("OK: v2.0.6 tactical combat AI (TTK x DPS, recent DPS, safe kiting, combat agility, pounceattack hiss)")

-- v2.0.61 additions: Hunt self-defense, 100% XP on participation (30 s window), monstermeat ground pickup, built stump label, and real kiting.
;(function()
    local old_ents, old_sim, old_find, old_all, old_state, old_time = Ents, TheSim, FindEntity, AllPlayers, TheWorld.state, GetTime
    local old_listen, old_hook, old_companions = TheWorld.ListenForEvent, TheWorld._yuna_kill_xp_hook, TheWorld._yuna_companions
    local old_create, old_ded, old_master = CreateEntity, TheNet.IsDedicated, TheWorld.ismastersim
    local old_actions, old_buffered = ACTIONS, BufferedAction
    local old_filter, old_ctx, old_get_netid = ApplyLocalWordFilter, TEXT_FILTER_CTX_CHAT, TheNet.GetNetIdForUser

    local tnow = 500
    GetTime = function() return tnow end
    TheWorld.state = { cycles = 2, time = 0.2 }
    AllPlayers = {}
    local world_events = {}
    TheWorld.ListenForEvent = function(_, name, fn)
        world_events[name] = world_events[name] or {}
        table.insert(world_events[name], fn)
    end
    local function fire_world(name, data)
        for _, fn in ipairs(world_events[name] or {}) do fn(TheWorld, data) end
    end
    TheWorld._yuna_kill_xp_hook = nil
    TheWorld._yuna_companions = {}

    local Companion = package.loaded["yuna_catcoon_companion"]
    local Progress = require("yuna_catcoon_progress")
    local Home = require("yuna_catcoon_home")

    local nearby = {}
    TheSim = { FindEntities = function() return nearby end }

    local owner = entity("yuna")
    owner.userid = "KU_DEF"
    owner.components.leader = { AddFollower = noop }
    owner.components.age = { GetAge = function() return 200 end }
    owner.components.talker = { Say = noop }

    local stump = entity("catcoonden")
    stump:AddTag("catcoonden")
    stump._yuna_house = { owner = owner.userid, seed = 1, name = "Kitty" }

    local function mk_mob(prefab, tags, hp, dmg, period)
        local m = entity(prefab)
        for _, tg in ipairs(tags) do m:AddTag(tg) end
        m.components.health = { currenthealth = hp, maxhealth = hp, IsDead = no }
        m.components.combat = { defaultdamage = dmg, min_attack_period = period or 2.0, target = nil, CanTarget = yes }
        m.Transform = { GetWorldPosition = function() return 2, 0, 0 end }
        return m
    end

    local function mk_cat(level, hunt)
        local c = entity("catcoon")
        c.GUID = 99100 + serial
        c.AddComponent = function(self, name) self.components[name] = self.components[name] or {} end
        local max_hp = Progress.MaxHealth({ level = level })
        c.components.health = {
            currenthealth = max_hp, maxhealth = max_hp,
            IsDead = function(h) return h.currenthealth <= 0 end,
            IsHurt = function(h) return h.currenthealth < h.maxhealth end,
            SetCurrentHealth = function(h, v) h.currenthealth = v end,
            ForceUpdateHUD = noop,
        }
        c.components.combat = {
            target = nil, defaultdamage = 25, min_attack_period = 2.0,
            SetDefaultDamage = function(self, v) self.defaultdamage = v end,
            SetAttackPeriod = function(self, p) self.min_attack_period = p end,
            CanTarget = yes,
            SetTarget = function(self, t) self.target = t end,
            DropTarget = function(self) self.target = nil end,
            CalcDamage = function() return 25 end,
            DoAttack = function(self, t) return t or self.target end,
        }
        c.components.follower = { GetLeader = noop, StopFollowing = noop }
        c.components.homeseeker = { home = stump }
        c.components.sleeper = { IsAsleep = no, WakeUp = noop, SetSleepTest = noop }
        c.components.locomotor = { Stop = noop, SetExternalSpeedMultiplier = noop, RemoveExternalSpeedMultiplier = noop }
        c.components.inventory = { IsFull = no }
        c.components.named = { SetName = noop }
        c.sg = { currentstate = { name = "hiss" }, GoToState = function(self, n) self.currentstate.name = n end, HasAnyStateTag = no, HasStateTag = no }
        c.hiss = true
        c.IsNear = yes
        c.IsInLimbo = no
        c.PickRandomGift = noop
        c.Transform = { GetWorldPosition = function() return 0, 0, 0 end }
        c._yuna_bond = {
            owner = owner.userid, level = level, xp = 0,
            collar = { order = "follow", hunt = hunt, name = "Kitty" },
            players = { [owner.userid] = { trust = 100, contentment = 100 } },
        }
        Progress.Apply(c)
        c.components.health.currenthealth = c.components.health.maxhealth
        Ents[c.GUID] = c
        Companion.Attach(c)
        TheWorld._yuna_companions[owner.userid] = c
        return c
    end

    do
        local hunter = mk_cat(20, true)
        local prey = mk_mob("bee", { "smallcreature", "bee" }, 100, 10)
        local threat = mk_mob("hound", { "monster", "hound" }, 10, 20)
        local combat = hunter.components.combat
        combat:SetTarget(prey)
        threat.components.combat.target = hunter
        nearby = { prey, threat }
        hunter.sg:GoToState("pounceattack")
        assert(combat:DoAttack() == prey, "a committed jump must hit its original target")
        assert(combat.target == threat and hunter._yuna_duel_target == threat,
            "the next attack can switch from prey to duel")
    end

    -- 1) Hunt self-defense: Lv 4 Kitty attacked first by 1 hound defends (cancels hiss, keeps target with owner == nil).
    local cat = mk_cat(4, true)
    local hound1 = mk_mob("hound", { "monster", "hound" }, 150, 20, 2.0)
    local hound2 = mk_mob("hound", { "monster", "hound" }, 150, 20, 2.0)
    nearby = { hound1 }
    cat:PushEvent("attacked", { attacker = hound1, damage = 20 })
    assert(cat._yuna_duel_target == hound1 and cat._yuna_self_defense == true and cat._yuna_duel_owner == nil)
    assert(cat.components.combat.target == hound1 and not cat._yuna_bond.retreating)
    assert(cat.sg.currentstate.name == "idle" and cat.hiss == false)
    assert(cat.components.combat.keeptargetfn(cat, hound1) == true, "self-defense must keep target with owner == nil")

    do
        local hurt = mk_cat(1, true)
        local combat = hurt.components.combat
        hurt.components.health.currenthealth = 22
        hurt._yuna_duel_target, hurt._yuna_self_defense = hound1, true
        combat:SetTarget(hound1)
        assert(combat.keeptargetfn(hurt, hound1) == false and not hurt._yuna_homebound)
        combat:DropTarget()
        hurt:PushEvent("droppedtarget", { target = hound1 })
        assert(hurt._yuna_homebound and hurt._yuna_bond.retreating and hurt._yuna_duel_target == nil,
            "dropping an unsafe duel starts retreat before clearing it")
        TheWorld._yuna_companions[owner.userid] = cat
    end

    -- Reset and check hurt Kitty against 2 hounds STILL flees.
    cat._yuna_duel_target, cat._yuna_duel_owner, cat._yuna_self_defense = nil, nil, nil
    cat.components.combat.target = nil
    cat._yuna_recent_hits = nil
    cat.components.health.currenthealth = 100
    nearby = { hound1, hound2 }
    cat:PushEvent("attacked", { attacker = hound1, damage = 20 })
    assert(cat._yuna_bond.retreating == true and cat._yuna_homebound == true and cat._yuna_duel_target == nil)
    cat.components.health.currenthealth = cat.components.health.maxhealth

    -- Reset and check Bee Box bee & Peaceful mode STILL flee.
    Companion.GoingHome(cat, cat._yuna_bond)
    local home_box = entity("beebox")
    home_box:AddTag("beebox")
    local box_bee = mk_mob("bee", { "smallcreature", "bee" }, 50, 10, 2.0)
    box_bee.components.homeseeker = { home = home_box }
    nearby = { box_bee }
    cat:PushEvent("attacked", { attacker = box_bee, damage = 10 })
    assert(cat._yuna_bond.retreating == true and cat._yuna_duel_target == nil)
    Companion.GoingHome(cat, cat._yuna_bond)
    cat._yuna_bond.collar.hunt = false
    nearby = { hound1 }
    cat:PushEvent("attacked", { attacker = hound1, damage = 20 })
    assert(cat._yuna_bond.retreating == true and cat._yuna_duel_target == nil)
    Companion.GoingHome(cat, cat._yuna_bond)
    cat._yuna_bond.collar.hunt = true

    -- 2) Full 100% XP on battle participation (30 s window) without double-paying Yuna's 50% share.
    Companion.Track(owner)
    cat._yuna_bond.level, cat._yuna_bond.xp = 1, 0
    Progress.Apply(cat)
    cat.components.health.currenthealth = 150

    -- (a) Catcoon hits hound, Yuna kills hound -> 20 XP once (not 30 XP).
    local h_a = mk_mob("hound", { "monster", "hound" }, 150, 20)
    cat:PushEvent("onhitother", { target = h_a, damage = 25 })
    fire_world("entity_death", { inst = h_a, afflicter = owner })
    owner:PushEvent("killed", { victim = h_a })
    assert(cat._yuna_bond.level == 1 and cat._yuna_bond.xp == 20, "expected 20 XP, got " .. tostring(cat._yuna_bond.xp))

    -- (b) Catcoon hits spider, wild pig kills spider -> 16 XP (total 36 -> Lv 2 + 4 XP).
    local sp_b = mk_mob("spider", { "smallcreature", "spider" }, 100, 20)
    local pig_killer = mk_mob("pigman", { "pig" }, 250, 33)
    cat:PushEvent("onhitother", { target = sp_b, damage = 25 })
    fire_world("entity_death", { inst = sp_b, afflicter = pig_killer })
    assert(cat._yuna_bond.level == 2 and cat._yuna_bond.xp == 4, "expected L2+4 XP, got L" .. cat._yuna_bond.level .. "+" .. cat._yuna_bond.xp)

    -- (c) Catcoon hits hound, retreats into stump, Yuna kills hound -> stump bond receives full 20 XP.
    local h_c = mk_mob("hound", { "monster", "hound" }, 150, 20)
    local den_pet = entity("catcoonden")
    den_pet._yuna_bond = cat._yuna_bond
    den_pet._yuna_house = { owner = owner.userid }
    cat:PushEvent("onhitother", { target = h_c, damage = 25 })
    TheWorld._yuna_companions[owner.userid] = den_pet
    fire_world("entity_death", { inst = h_c, afflicter = owner })
    assert(den_pet._yuna_bond.level == 2 and den_pet._yuna_bond.xp == 24, "stump must receive full 20 XP")
    TheWorld._yuna_companions[owner.userid] = cat

    -- (d) Expired hit (> 30 s) falls back to 50% (10 XP).
    local h_d = mk_mob("hound", { "monster", "hound" }, 150, 20)
    cat:PushEvent("onhitother", { target = h_d, damage = 25 })
    tnow = tnow + 31
    fire_world("entity_death", { inst = h_d, afflicter = owner })
    assert(cat._yuna_bond.level == 2 and cat._yuna_bond.xp == 34, "expired hit must pay 50% (10 XP)")

    -- (e) Possessed Catcoon hit does NOT record participation -> Yuna solo kill pays 50% (10 XP).
    local h_e = mk_mob("hound", { "monster", "hound" }, 150, 20)
    cat._yuna_pilot = owner
    cat:PushEvent("onhitother", { target = h_e, damage = 25 })
    cat._yuna_pilot = nil
    assert(h_e._yuna_catcoon_hits == nil)
    fire_world("entity_death", { inst = h_e, afflicter = owner })
    assert(cat._yuna_bond.level == 3 and cat._yuna_bond.xp == 0, "possessed hit must not record participation (expected L3+0, got L" .. cat._yuna_bond.level .. "+" .. cat._yuna_bond.xp .. ")")

    -- 3) Ground monstermeat pickup for tamed Catcoon (keeps tag, 30s cooldown, skips trapped bait & wild cat).
    local play_node = { name = "play", getactionfn = function() return nil end }
    local brain = { inst = cat, bt = { root = { children = { play_node } } } }
    local old_while, old_run, old_face, old_wander = WhileNode, RunAway, FaceEntity, Wander
    WhileNode = function(_, _, child) return { child = child } end
    RunAway, FaceEntity, Wander = noop, noop, noop
    Companion.ConfigureBrain(brain)
    WhileNode, RunAway, FaceEntity, Wander = old_while, old_run, old_face, old_wander

    ACTIONS = { CATPLAYGROUND = { id = "CATPLAYGROUND" } }
    BufferedAction = function(doer, target, action) return { doer = doer, target = target, action = action } end
    local mm = entity("monstermeat")
    mm:AddTag("monstermeat")
    mm.components.inventoryitem = { canbepickedup = true }
    mm.IsOnPassablePoint = yes
    local cooked_mm = entity("cookedmonstermeat")
    cooked_mm:AddTag("monstermeat")
    cooked_mm.components.inventoryitem = { canbepickedup = true }
    cooked_mm.IsOnPassablePoint = yes
    local trapped_mm = entity("monstermeat")
    trapped_mm:AddTag("monstermeat")
    trapped_mm.components.inventoryitem = { canbepickedup = true }
    trapped_mm.components.bait = { trap = {} }
    trapped_mm.IsOnPassablePoint = yes

    local candidates = { cooked_mm, trapped_mm, mm }
    FindEntity = function(_, _, filter, musttags)
        assert(musttags and musttags[1] == "monstermeat")
        for _, cand in ipairs(candidates) do
            if filter(cand) then return cand end
        end
    end
    local act = play_node.getactionfn(cat)
    assert(act ~= nil and act.target == mm and act.action == ACTIONS.CATPLAYGROUND)
    assert(mm:HasTag("monstermeat"), "must preserve monstermeat tag")
    assert(play_node.getactionfn(cat) == nil, "30s cooldown must prevent repeat selection")
    tnow = tnow + 31
    -- Wild catcoon must not get custom monstermeat pickup.
    local wild_cat = entity("catcoon")
    wild_cat.components.inventory = { IsFull = no }
    assert(play_node.getactionfn(wild_cat) == nil)
    -- Tamed cat picks it up again after cooldown expires.
    local act2 = play_node.getactionfn(cat)
    assert(act2 ~= nil and act2.target == mm)

    -- 4) Floating label above built/reserved catcoonden (en + pt_BR, name updates, burn hides with resident outside, spirit keeps).
    local label_count = 0
    CreateEntity = function()
        label_count = label_count + 1
        local ent = entity("den_label")
        ent.entity.AddTransform, ent.entity.AddLabel = noop, noop
        ent.entity.SetParent = noop
        ent.Label = {
            SetFont = noop, SetFontSize = noop, SetColour = noop,
            SetWorldOffset = function(_, x, y, z) assert(x == 0 and y > 2 and z == 0) end,
            SetUIOffset = noop,
            SetText = function(self, t) self.text = t end,
            Enable = function(self, on) self.enabled = on end,
        }
        return ent
    end
    local author_netid = "76561198000000001"
    TheNet.GetNetIdForUser = function(_, userid)
        assert(userid == owner.userid)
        return author_netid
    end
    ApplyLocalWordFilter = function(s, _, author)
        assert(author == author_netid)
        return "flt:" .. s
    end
    TEXT_FILTER_CTX_CHAT = 1
    TheNet.IsDedicated = no
    TheWorld.ismastersim = true

    local wild_den = entity("catcoonden")
    Home.InitLabel(wild_den)
    Home.SyncLabel(wild_den)
    assert(wild_den._yuna_home_show:value() == false and wild_den._yuna_home_label == nil)

    local built_den = entity("catcoonden")
    built_den.components.homeseeker = nil
    built_den._yuna_house = { owner = owner.userid, seed = 1 }
    Home.InitLabel(built_den)
    Home.SyncLabel(built_den)
    assert(built_den._yuna_home_show:value() == true)
    assert(built_den._yuna_home_label.Label.enabled == true)
    assert(built_den._yuna_home_label.Label.text == pick("Catcoon's Home", "Casa do Catcoon", "浣猫的家"))

    -- Named companion syncs to stump label (with client word filter).
    cat.components.homeseeker.home = built_den
    cat._yuna_bond.collar.name = "Kitty"
    -- Even the host's own label must ignore a different shared dialogue language.
    lang.SetLanguage(lang.language, pick("zh", "en", "pt_BR"))
    assert(lang.speech.language ~= lang.language)
    Home.SyncName(cat)
    assert(built_den._yuna_home_name:value() == "Kitty")
    assert(built_den._yuna_home_label.Label.text == pick("flt:Kitty's Home", "Casa de flt:Kitty", "flt:Kitty的家"))
    lang.SetLanguage(lang.language)

    -- Spirit resting keeps label visible.
    built_den._yuna_house.empty = true
    built_den._yuna_house.spirit = true
    Home.SyncLabel(built_den)
    assert(built_den._yuna_home_show:value() == true and built_den._yuna_home_label.Label.enabled == true)

    -- Burning stump with Catcoon outside (den._yuna_bond == nil) MUST hide the label.
    built_den._yuna_bond = nil
    built_den:AddTag("burnt")
    Home.StumpLost(built_den)
    assert(built_den._yuna_home_show:value() == false and built_den._yuna_home_label.Label.enabled == false)

    -- Remote client receives replicated netvars cleanly.
    TheWorld.ismastersim = false
    local client_den = entity("catcoonden")
    Home.InitLabel(client_den)
    assert(client_den._yuna_home_label == nil)
    client_den._yuna_home_show:set(true)
    client_den:PushEvent("yuna_denlabel_dirty")
    assert(client_den._yuna_home_label.Label.text == pick("Catcoon's Home", "Casa do Catcoon", "浣猫的家"))
    client_den._yuna_home_name:set("Mochi")
    client_den._yuna_home_author:set(author_netid)
    client_den:PushEvent("yuna_denlabel_dirty")
    assert(client_den._yuna_home_label.Label.enabled == true)
    assert(client_den._yuna_home_label.Label.text == pick("flt:Mochi's Home", "Casa de flt:Mochi", "flt:Mochi的家"))

    -- 5) v2.0.63: Forced kiting removed from SGcatcoon; pounceattack hiss skip preserved.
    local old_te = TimeEvent
    local old_vec3 = Vector3
    local old_map = TheWorld.Map
    TimeEvent = function(t, fn) return { time = t, fn = fn } end
    Vector3 = function(x, y, z) return { x = x, y = y, z = z } end
    TheWorld.Map = { IsPassableAtPoint = yes }
    local kgraph = {
        states = {
            hiss = { onenter = noop },
            pawgroundaction = { onenter = noop },
            pounceplayaction = { onenter = noop },
            walk_start = { onenter = noop },
            attack = { timeline = { TimeEvent(16 * FRAMES, noop) } },
            pounceattack = { onenter = function(inst) inst.hiss = true end },
        },
    }
    graph_hooks.catcoon(kgraph)
    local wf_calls = 0
    local kcat = entity("catcoon")
    kcat.components.locomotor = { WalkForward = function() wf_calls = wf_calls + 1 end }
    kcat.components.combat = { target = hound1 }
    kcat._yuna_bond = { owner = "KU_K" }
    assert(#kgraph.states.attack.timeline == 1, "attack frame-22 kiting cancel must be removed")
    kgraph.states.walk_start.onenter(kcat)
    assert(wf_calls == 0, "walk_start must not force WalkForward() in 2.0.63")
    kcat._yuna_bond.retreating = true
    kgraph.states.walk_start.onenter(kcat)
    assert(wf_calls == 0, "walk_start must not force WalkForward() during retreat either")
    kcat.hiss = false
    kgraph.states.pounceattack.onenter(kcat)
    assert(kcat.hiss == false, "tamed pounceattack must still suppress random hiss")
    -- 6) Wild unbonded catcoon duel & universal anti-hiss fallback in "attacked".
    local function reset_cat(lv, hunt)
        cat._yuna_bond.level = lv
        cat._yuna_bond.collar.hunt = hunt
        cat._yuna_bond.retreating = nil
        cat._yuna_homebound = nil
        cat._yuna_travel = nil
        cat._yuna_evade_target, cat._yuna_evade_until = nil, nil
        cat._yuna_duel_target, cat._yuna_duel_owner, cat._yuna_self_defense = nil, nil, nil
        cat._yuna_recent_hits = nil
        cat.components.combat.target = nil
        cat.sg.currentstate.name = "hiss"
        cat.hiss = true
        cat.components.homeseeker.home = stump
        Progress.Apply(cat)
        cat.components.health.currenthealth = cat.components.health.maxhealth
    end
    local function mk_wild_catcoon()
        local w = mk_mob("catcoon", { "smallcreature", "animal", "catcoon" }, 150, 25, 2.0)
        w.components.follower = { GetLeader = noop }
        return w
    end
    local wc1, wc2 = mk_wild_catcoon(), mk_wild_catcoon()

    -- (a) Lv 4 Kitty in Hunt defends itself against 1 wild unbonded catcoon.
    reset_cat(4, true)
    wc1.components.combat.target = cat
    wc2.components.combat.target = nil
    nearby = { wc1 }
    cat:PushEvent("attacked", { attacker = wc1, damage = 25 })
    assert(cat._yuna_duel_target == wc1 and cat._yuna_self_defense == true and not cat._yuna_bond.retreating)
    assert(cat.sg.currentstate.name == "idle" and cat.hiss == false)

    -- (b) 2 wild catcoons attacking hurt Lv 4 Kitty (120 -> 95 HP) in Hunt -> Flee and exit hiss.
    reset_cat(4, true)
    cat.components.health.currenthealth = 120
    wc1.components.combat.target = cat
    wc2.components.combat.target = cat
    nearby = { wc1, wc2 }
    cat:PushEvent("attacked", { attacker = wc1, damage = 25 })
    assert(cat._yuna_bond.retreating == true and cat._yuna_homebound == true and cat._yuna_duel_target == nil)
    assert(cat.sg.currentstate.name == "idle" and cat.hiss == false)

    -- (c) Wild catcoon in Peaceful -> Flee and exit hiss.
    reset_cat(4, false)
    nearby = { wc1 }
    cat:PushEvent("attacked", { attacker = wc1, damage = 25 })
    assert(cat._yuna_bond.retreating == true and cat._yuna_duel_target == nil)
    assert(cat.sg.currentstate.name == "idle" and cat.hiss == false)

    -- (d) Non-BattleTarget combat attackers (other Yuna's tamed catcoon, bonding catcoon, eyeturret, other player) -> ALWAYS Flee and exit hiss.
    local other_tamed = mk_wild_catcoon()
    other_tamed._yuna_bond = { owner = "KU_OTHER" }
    local bonding_cat = mk_wild_catcoon()
    bonding_cat:AddTag("yuna_catcoon_bonding")
    local turret = mk_mob("eyeturret", { "structure" }, 1000, 65, 3.0)
    local other_player = mk_mob("wilson", { "player" }, 150, 20, 0.5)
    other_player.userid = "KU_PVP"
    for _, bad in ipairs({ other_tamed, bonding_cat, turret, other_player }) do
        reset_cat(4, true)
        nearby = { bad }
        cat:PushEvent("attacked", { attacker = bad, damage = 10 })
        assert(cat._yuna_bond.retreating == true and cat._yuna_duel_target == nil, "must flee from " .. bad.prefab)
        assert(cat.sg.currentstate.name == "idle" and cat.hiss == false, "must cancel hiss from " .. bad.prefab)
    end

    -- (e) Owner Yuna accidentally hitting her own Kitty does NOT flee.
    reset_cat(4, true)
    owner:AddTag("player")
    owner.components.health.currenthealth = 150
    owner.components.combat = { defaultdamage = 10 }
    nearby = { owner }
    cat:PushEvent("attacked", { attacker = owner, damage = 10 })
    assert(not cat._yuna_bond.retreating and cat._yuna_duel_target == nil)
    owner.components.combat = nil

    -- (f) Wild unbonded catcoon attacking Yuna while Kitty is in Hunt -> Kitty engages to help Yuna.
    reset_cat(4, true)
    nearby = { wc1 }
    wc1.components.combat.target = owner
    owner:PushEvent("attacked", { attacker = wc1 })
    assert(cat._yuna_duel_target == wc1 and cat._yuna_duel_owner == owner and not cat._yuna_bond.retreating,
        "Hunt Kitty must engage wild catcoon attacking Yuna")

    -- (7) v2.0.62: 200-455 HP curve, existing-save auto-upgrade, and Lv 1 (200 HP) vs 1 wild catcoon.
    assert(Progress.MaxHealth({ level = 1 }) == 200)
    assert(Progress.MaxHealth({ level = 4 }) == 215)
    assert(Progress.MaxHealth({ level = 10 }) == 245)
    assert(Progress.MaxHealth({ level = 11 }) == 257)
    assert(Progress.MaxHealth({ level = 19 }) == 425)
    assert(Progress.MaxHealth({ level = 20 }) == 455)
    do
        local Bond = require("yuna_catcoon_bond")
        local old_cat = mk_mob("catcoon", { "catcoon" }, 165, 28, 1.94)
        old_cat.components.health.SetCurrentHealth = function(self, v) self.currenthealth = v end
        old_cat.components.combat.SetDefaultDamage = function(self, v) self.defaultdamage = v end
        old_cat.components.combat.SetAttackPeriod = function(self, p) self.min_attack_period = p end
        old_cat.components.named = {
            name = "Old", name_author_netid = author_netid,
            SetName = function() error("offline author should use native Named load") end,
            OnLoad = function(self, data)
                self.name, self.name_author_netid = data.name, data.name_author_netid
            end,
        }
        old_cat._yuna_show_name = { value = no, set = noop }
        old_cat.IsInLimbo = no
        old_cat.DoPeriodicTask = function() return { Cancel = noop } end
        old_cat.DoTaskInTime = function() return { Cancel = noop } end
        local old_bond = {
            owner = owner.userid, level = 4, xp = 0,
            collar = { name = "Old", order = "follow", hunt = true },
            players = { [owner.userid] = { trust = 100, contentment = 100 } },
        }
        TheNet.GetNetIdForUser = noop
        Bond.Restore(old_cat, old_bond)
        assert(old_cat.components.named.name_author_netid == author_netid
            and old_bond.collar.name_author_netid == author_netid)
        assert(old_cat.components.health.maxhealth == 215 and old_cat.components.health.currenthealth == 165,
            "existing save Lv 4 must upgrade maxhealth 165->215 keeping currenthealth 165")
    end
    reset_cat(1, true)
    assert(cat.components.health.maxhealth == 200)
    wc1.components.combat.target = cat
    nearby = { wc1 }
    assert(Companion.HasHealthAdvantage(cat, wc1, nil) == true, "L1 (200 HP) must accept 1 wild catcoon")
    cat:PushEvent("attacked", { attacker = wc1, damage = 25 })
    assert(cat._yuna_duel_target == wc1 and cat._yuna_self_defense == true and not cat._yuna_bond.retreating,
        "L1 (200 HP) Hunt Kitty must defend itself against 1 wild catcoon")
    assert(cat.sg.currentstate.name == "idle" and cat.hiss == false)

    -- (8) v2.0.63: Realistic base-period win forecast + 3-hit rule + safe Checkmate.
    reset_cat(4, true)
    wc1.components.health.currenthealth = 75
    wc1.components.combat.target = cat
    wc1.components.combat.GetCooldown = function() return 1.5 end
    wc1.sg = { HasStateTag = no }
    cat.components.combat.GetCooldown = function() return 0 end
    cat.components.health.currenthealth = 57
    nearby = { wc1 }
    assert(Companion.HasHealthAdvantage(cat, wc1, nil) == false,
        "L4 at 57 HP vs 75 HP wild catcoon must retreat under real base_period")
    reset_cat(1, true)
    wc1.components.health.currenthealth = 50
    cat.components.health.currenthealth = 75
    assert(Companion.HasHealthAdvantage(cat, wc1, nil) == true,
        "L1 at 75 HP vs 50 HP wild catcoon on cooldown should finish via realistic forecast")
    reset_cat(4, true)
    wc1.components.health.currenthealth = 25
    wc1.components.combat.GetCooldown = function() return 0 end
    cat.components.health.currenthealth = 25
    wc1.sg = { HasStateTag = function(_, tg) return tg == "attack" end }
    assert(Companion.HasHealthAdvantage(cat, wc1, nil) == false,
        "Checkmate must refuse when lone enemy is mid-swing")
    wc1.sg = { HasStateTag = no }
    cat.components.health.currenthealth = 15
    assert(Companion.HasHealthAdvantage(cat, wc1, nil) == false,
        "Checkmate must refuse at or below safety_floor")
    wc1.components.health.currenthealth = 150
    wc1.components.combat.GetCooldown = nil
    wc1.sg = nil
    cat.components.combat.GetCooldown = nil

    -- (9) v2.0.64: Uninterrupted gohome/gohome_raining under attack + direct retreat hiss block.
    do
        local gc = mk_cat(3, true)
        local prey_bee = mk_mob("bee", { "smallcreature", "bee" }, 100, 10, 2.0)
        for _, home_st in ipairs({ "gohome", "gohome_raining" }) do
            gc._yuna_bond.retreating = false
            gc._yuna_homebound = true
            gc._yuna_pilot = nil
            gc._yuna_move = nil
            gc.components.health.currenthealth = 210
            gc.sg.currentstate.name = home_st
            gc.hiss = false
            for _, bad_st in ipairs({ "hiss", "hit", "electrocute", "knockback" }) do
                if bad_st == "hiss" then gc.hiss = true end
                gc.sg:GoToState(bad_st)
                assert(gc.sg.currentstate.name == home_st, home_st .. " must block " .. bad_st)
                if bad_st == "hiss" then assert(gc.hiss == false, home_st .. " must clear cat.hiss") end
            end
            gc.components.combat.target = nil
            gc.components.combat:SetTarget(prey_bee)
            assert(gc.components.combat.target == nil, home_st .. " must block SetTarget")
            assert(gc.components.combat:DoAttack(prey_bee) == nil, home_st .. " must block DoAttack")
            gc.sg:GoToState("idle")
            assert(gc.sg.currentstate.name == "idle", home_st .. " must allow idle exit")
            gc.sg.currentstate.name = home_st
            gc.sg:GoToState("death")
            assert(gc.sg.currentstate.name == "death", home_st .. " must allow death")
        end

        -- Dead, piloted, moving, and wild Catcoons pass through.
        gc.sg.currentstate.name = "gohome"
        gc.components.health.currenthealth = 0
        gc.sg:GoToState("hit")
        assert(gc.sg.currentstate.name == "hit", "dead cat must allow GoToState")
        gc.components.health.currenthealth = 210

        gc.sg.currentstate.name = "gohome"
        gc._yuna_pilot = {}
        gc.sg:GoToState("hit")
        assert(gc.sg.currentstate.name == "hit", "piloted cat must allow GoToState")
        gc._yuna_pilot = nil

        gc.sg.currentstate.name = "gohome"
        gc._yuna_move = {}
        gc.sg:GoToState("hit")
        assert(gc.sg.currentstate.name == "hit", "moving cat must allow GoToState")
        gc._yuna_move = nil

        gc.sg.currentstate.name = "gohome"
        local saved_owner = gc._yuna_bond.owner
        gc._yuna_bond.owner = nil
        gc.sg:GoToState("hiss")
        assert(gc.sg.currentstate.name == "hiss", "wild cat must allow hiss")
        gc._yuna_bond.owner = saved_owner

        -- Retreat walk blocks hiss directly without bouncing to idle.
        gc.sg.currentstate.name = "walk"
        gc._yuna_bond.retreating = true
        gc._yuna_homebound = true
        gc.hiss = true
        gc.sg:GoToState("hiss")
        assert(gc.sg.currentstate.name == "walk" and gc.hiss == false, "retreat walk must block hiss without bouncing to idle")
        gc._yuna_bond.retreating = false
        gc._yuna_homebound = nil
        gc._yuna_travel = nil
        gc._yuna_evade_target = nil
        gc._yuna_evade_until = nil
        gc.sg.currentstate.name = "walk"
        gc.sg:GoToState("hiss")
        assert(gc.sg.currentstate.name == "hiss", "calm walk must allow hiss")
    end

    -- (10) v2.0.65: Fleeing into stump clears Follow -> Free and recovers to full HP.
    do
        local Routine = require("yuna_catcoon_routine")
        local CatcoonBurrow = require("yuna_catcoon_burrow")
        local fc = mk_cat(3, true)
        fc._yuna_bond.collar.order = "follow"
        fc._yuna_bond.collar.hunt = true
        fc._yuna_bond.retreating = true
        fc._yuna_homebound = true
        fc._yuna_den_follow = owner
        fc.components.health.currenthealth = 100
        local fden = entity("catcoonden")
        fden.lives_left = 9
        fden.components.childspawner = { childrenoutside = { [fc] = true }, spawning = true }
        local fexit = { hole = fden, cx = 0, cz = 0, visitors = {} }

        Companion.GoingHome(fc, fc._yuna_bond)
        assert(fc._yuna_bond.collar.order == "free" and fc._yuna_bond.collar.hunt == true,
            "flee from Follow must switch to Free preserving Hunt")
        assert(fc._yuna_bond.collar.x == nil and fc._yuna_bond.collar.z == nil)
        assert(not Companion.MayFollow(fc))
        assert(fc._yuna_bond.retreating == nil and fc._yuna_den_follow == nil)
        assert(fc._yuna_bond.heal_to_full == true, "hurt flee must set heal_to_full")
        local expected_wait = math.ceil(110 / 210 * TUNING.TOTAL_DAY_TIME)
        assert(math.abs(Routine.Wait(fc._yuna_bond) - expected_wait) <= 1,
            "expected recovery wait " .. tostring(expected_wait) .. " got " .. tostring(Routine.Wait(fc._yuna_bond)))
        assert(CatcoonBurrow.CanLeave(fexit, fc) == false, "hurt retreated cat must stay inside stump")

        -- Visiting/closing the stump again preserves Free, heal_to_full, and recovery wait.
        Companion.GoingHome(fc, fc._yuna_bond)
        assert(fc._yuna_bond.collar.order == "free" and fc._yuna_bond.heal_to_full == true)
        assert(math.abs(Routine.Wait(fc._yuna_bond) - expected_wait) <= 1)

        -- Explicit Follow command restores Follow, clears heal_to_full/rest_until, allows leaving.
        fc._yuna_den_home = nil
        owner._yuna_burrow = nil
        Companion.Command(owner, fc.GUID, "follow")
        assert(fc._yuna_bond.collar.order == "follow" and fc._yuna_bond.heal_to_full == nil and fc._yuna_bond.rest_until == nil)
        assert(CatcoonBurrow.CanLeave(fexit, fc) == true)

        -- Retreating while in Stay preserves Stay and coordinates, and still sets heal_to_full.
        fc._yuna_bond.collar.order = "stay"
        fc._yuna_bond.collar.x, fc._yuna_bond.collar.z = 12, -8
        fc._yuna_bond.retreating = true
        fc._yuna_homebound = true
        fc.components.health.currenthealth = 100
        Companion.GoingHome(fc, fc._yuna_bond)
        assert(fc._yuna_bond.collar.order == "stay" and fc._yuna_bond.collar.x == 12 and fc._yuna_bond.collar.z == -8)
        assert(fc._yuna_bond.heal_to_full == true and fc._yuna_bond.retreating == nil)
    end

    TimeEvent = old_te
    Vector3 = old_vec3
    TheWorld.Map = old_map

    Ents, TheSim, FindEntity, AllPlayers, TheWorld.state, GetTime = old_ents, old_sim, old_find, old_all, old_state, old_time
    TheWorld.ListenForEvent, TheWorld._yuna_kill_xp_hook, TheWorld._yuna_companions = old_listen, old_hook, old_companions
    CreateEntity, TheNet.IsDedicated, TheWorld.ismastersim = old_create, old_ded, old_master
    ACTIONS, BufferedAction = old_actions, old_buffered
    ApplyLocalWordFilter, TEXT_FILTER_CTX_CHAT, TheNet.GetNetIdForUser = old_filter, old_ctx, old_get_netid
end)()
print("OK: v2.0.65 additions (flee clears Follow->Free & recovers HP, uninterrupted gohome, no forced kiting, 200-455 HP)")

do
    local Protection = require("yuna_catcoon_protection")
    local old_pvp = TheNet.GetPVPEnabled
    local pvp = false
    TheNet.GetPVPEnabled = function() return pvp end
    local owner, other = entity("yuna"), entity("wilson")
    owner.isplayer, other.isplayer = true, true
    local cat, enemy = entity("catcoon"), entity("hound")
    cat._yuna_bond = { owner = owner.userid }
    local health = cat.components.health
    health.currenthealth = 100
    health.SetVal = function(self, value) self.currenthealth = value end
    health.DoFireDamage = function(self, damage) self.currenthealth = self.currenthealth - damage end
    cat.components.combat = { GetAttacked_Internal = function(_, _, damage) health:DoDelta(-damage) end }
    local combat = cat.components.combat
    Protection.Attach(cat)
    local follower, projectile = entity("pigman"), entity("arrow")
    follower.components.follower = { GetLeader = function() return other end }
    projectile.components.complexprojectile = { attacker = follower }
    combat:GetAttacked_Internal(owner, 5)
    combat:GetAttacked_Internal(projectile, 5)
    health:DoDelta(-5, true, "yuna_bleed")
    health:SetVal(95, "test", other)
    health:DoFireDamage(5, other, true)
    assert(health.currenthealth == 100, "player damage must be blocked when PvP is off")
    combat:GetAttacked_Internal(enemy, 5)
    health:DoDelta(-5, true, "cold")
    assert(health.currenthealth == 90, "enemy and environmental damage must still apply")
    pvp = true
    combat:GetAttacked_Internal(other, 5)
    assert(health.currenthealth == 85, "PvP must restore normal damage")
    pvp = false
    cat._yuna_bond = nil
    combat:GetAttacked_Internal(owner, 5)
    assert(health.currenthealth == 80, "wild Catcoons must remain huntable")
    TheNet.GetPVPEnabled = old_pvp
end
print("OK: Catcoon friendly-fire protection respects ownership and the world's PvP setting")

-- v2.1.3: Support combat stance, rally expiry allowing retreat, and persistent Catcoon HP badge & netvars.
;(function()
    local old_ents, old_sim, old_find, old_all, old_time, old_state = Ents, TheSim, FindEntity, AllPlayers, GetTime, TheWorld.state
    local old_companions, old_rpc, old_send, old_front = TheWorld._yuna_companions, GetModRPC, SendModRPCToServer, TheFrontEnd
    local old_screen, old_templates, old_colors, old_badge_mod, old_image_mod = package.loaded["widgets/screen"], package.loaded["widgets/redux/templates"], UICOLOURS, package.loaded["widgets/badge"], package.loaded["widgets/image"]
    local old_cave = TheWorld.HasTag

    local tnow = 1000
    GetTime = function() return tnow end
    TheWorld.state = { cycles = 3, time = 0.2 }
    local is_cave = false
    TheWorld.HasTag = function(self, tag) return tag == "cave" and is_cave or false end
    local Companion = package.loaded["yuna_catcoon_companion"]
    local Progress = require("yuna_catcoon_progress")
    local Routine = require("yuna_catcoon_routine")

    local owner = entity("yuna")
    owner.userid = "KU_SUP"
    owner._yuna_catcoon_hp = net()
    owner._yuna_catcoon_maxhp = net()
    owner.components.leader = { AddFollower = noop }
    owner.components.age = { GetAge = function() return 200 end }
    owner.components.talker = { Say = noop }
    owner.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no }
    owner.components.inventory = { equipslots = {} }
    owner.Transform = { GetWorldPosition = function() return 0, 0, 0 end }
    owner.IsNear = yes
    owner.DoPeriodicTask = function(self, sec, fn)
        if sec == 1 then self._yuna_track_tick = fn end
        return { Cancel = noop }
    end
    AllPlayers = { owner }
    TheWorld._yuna_companions = {}

    local nearby = {}
    TheSim = { FindEntities = function() return nearby end }
    FindEntity = function(_, _, fn)
        for _, m in ipairs(nearby) do
            if fn(m) then return m end
        end
    end

    local function mk_mob(prefab, tags, hp, dmg, period)
        local m = entity(prefab)
        for _, tg in ipairs(tags) do m:AddTag(tg) end
        m.components.health = { currenthealth = hp, maxhealth = hp, IsDead = function(h) return h.currenthealth <= 0 end }
        m.components.combat = { defaultdamage = dmg, min_attack_period = period or 2.0, target = nil, CanTarget = yes }
        m.Transform = { GetWorldPosition = function() return 2, 0, 0 end }
        m.IsNear = yes
        return m
    end

    local stump = entity("catcoonden")
    stump:AddTag("catcoonden")
    stump.lives_left = 9
    local cat = entity("catcoon")
    cat.GUID = 88401
    cat.AddComponent = function(self, name) self.components[name] = self.components[name] or {} end
    cat.components.health = {
        currenthealth = 210, maxhealth = 210,
        IsDead = function(h) return h.currenthealth <= 0 end,
        IsHurt = function(h) return h.currenthealth < h.maxhealth end,
        SetCurrentHealth = function(h, v) h.currenthealth = v end,
        ForceUpdateHUD = noop,
    }
    cat.components.combat = {
        target = nil, defaultdamage = 27, min_attack_period = 1.95,
        SetDefaultDamage = function(self, v) self.defaultdamage = v end,
        SetAttackPeriod = function(self, p) self.min_attack_period = p end,
        CanTarget = yes,
        SetTarget = function(self, t) self.target = t end,
        DropTarget = function(self) self.target = nil end,
        CalcDamage = function() return 27 end,
        DoAttack = function(self, t) return t end,
    }
    cat.components.follower = { GetLeader = noop, StopFollowing = noop }
    cat.components.homeseeker = { home = stump }
    cat.components.sleeper = { IsAsleep = no, WakeUp = noop, SetSleepTest = noop }
    cat.components.locomotor = { SetExternalSpeedMultiplier = noop, RemoveExternalSpeedMultiplier = noop, Stop = noop, GetWalkSpeed = function() return 3 end }
    cat.components.inventory = { IsFull = no }
    cat.components.named = { SetName = noop }
    cat.sg = { currentstate = { name = "idle" }, GoToState = function(self, n) self.currentstate.name = n end, HasAnyStateTag = no, HasStateTag = no }
    cat.IsNear = yes
    cat.IsInLimbo = no
    cat.PickRandomGift = noop
    cat.Transform = { GetWorldPosition = function() return 0, 0, 0 end }
    cat._yuna_bond = {
        owner = owner.userid, level = 3, xp = 0,
        collar = { order = "follow", hunt = false, mode = "support", name = "Kitty" },
        players = { [owner.userid] = { trust = 100, contentment = 100 } },
    }
    Progress.Apply(cat)
    cat.components.health.currenthealth = 210
    Ents[cat.GUID] = cat
    Companion.Attach(cat)
    Companion.Track(owner)
    TheWorld._yuna_companions[owner.userid] = cat

    -- 1) Support mode: no autonomous hunting, flees when attacked alone, assists Yuna's prey & combat targets, ignores Bee Box bees.
    local rabbit = mk_mob("rabbit", { "smallcreature", "prey" }, 25, 0, 2.0)
    local hound1 = mk_mob("hound", { "monster", "hound" }, 150, 20, 2.0)
    local hound2 = mk_mob("hound", { "monster", "hound" }, 150, 20, 2.0)
    local spider = mk_mob("spider", { "monster", "spider" }, 100, 20, 2.5)
    local home_box = entity("beebox")
    home_box:AddTag("beebox")
    local box_bee = mk_mob("bee", { "smallcreature", "bee" }, 100, 10, 2.0)
    box_bee.components.homeseeker = { home = home_box }

    nearby = { rabbit }
    assert(cat.components.combat.targetfn(cat) == nil, "Support must not hunt prey autonomously")

    -- Attacked alone by spider while healthy -> self-defend without hunting prey autonomously.
    nearby = { spider }
    cat:PushEvent("attacked", { attacker = spider, damage = 20 })
    assert(cat._yuna_duel_target == spider and cat._yuna_self_defense == true and not cat._yuna_bond.retreating,
        "Support attacked alone while healthy must self-defend")
    cat._yuna_duel_target, cat._yuna_duel_owner, cat._yuna_self_defense = nil, nil, nil
    cat.components.combat.target = nil
    cat._yuna_recent_hits = nil

    -- Yuna attacks rabbit -> Support engages rabbit.
    nearby = { rabbit }
    owner:PushEvent("onattackother", { target = rabbit })
    assert(cat._yuna_duel_target == rabbit and cat.components.combat.target == rabbit, "Support must attack prey Yuna attacks")
    cat._yuna_duel_target, cat._yuna_duel_owner = nil, nil
    cat.components.combat.target = nil

    -- Bee Box bee stinging Yuna -> Support ignores it.
    nearby = { box_bee }
    owner:PushEvent("attacked", { attacker = box_bee })
    assert(cat._yuna_duel_target == nil and not cat._yuna_bond.retreating, "Support must ignore Bee Box bee")

    -- Hound attacks Yuna -> Support assists; killed handoff skips spider not targeting Yuna.
    nearby = { hound1, spider }
    hound1.components.combat.target = owner
    owner:PushEvent("attacked", { attacker = hound1 })
    assert(cat._yuna_duel_target == hound1 and cat.components.combat.target == hound1, "Support must assist against hound attacking Yuna")
    spider.components.combat.target = cat
    hound1.components.health.currenthealth = 0
    cat:PushEvent("killed", { victim = hound1 })
    assert(cat._yuna_duel_target == nil, "Support killed handoff must skip mob not threatening Yuna")
    hound1.components.health.currenthealth = 150

    -- Panel cycle: peace -> support -> hunt -> peace, and legacy boolean compatibility.
    local sent_cmds = {}
    local btn_cbs = {}
    package.loaded["widgets/screen"] = { _ctor = noop }
    package.loaded["widgets/redux/templates"] = {
        BackgroundTint = widget, ScreenRoot = widget, CurlyWindow = widget,
        StandardButton = function(cb, label) btn_cbs[label] = cb; return widget() end,
        StandardSingleLineTextEntry = function() local f = widget(); f.textbox = { SetTextLengthLimit = noop, SetString = noop, GetString = function() return "" end }; return f end,
    }
    UICOLOURS = { WHITE = {} }
    GetModRPC = function(_, a) return a end
    SendModRPCToServer = function(_, _, cmd) table.insert(sent_cmds, cmd) end
    TheFrontEnd = { PopScreen = noop }
    package.loaded["widgets/yuna_catcoon_panel"] = nil
    local Panel = require("widgets/yuna_catcoon_panel")
    for _, case in ipairs({ { false, "support" }, { "support", "hunt" }, { true, "peace" }, { "hunt", "peace" } }) do
        btn_cbs = {}
        local pinst = widget()
        Panel.ctor(pinst, 1, 100, 100, false, "none", "Kitty", "follow", case[1], 0, 9, 3, 0, 76, 210, 210, false)
        assert(btn_cbs[lang["collar_" .. case[2]]] ~= nil, "missing next stance button for " .. tostring(case[1]))
        btn_cbs[lang["collar_" .. case[2]]]()
    end
    assert(table.concat(sent_cmds, ",") == "support,hunt,peace,peace", "panel cycle mismatch: " .. table.concat(sent_cmds, ","))
    package.loaded["widgets/yuna_catcoon_panel"] = nil

    -- 2) Rally expires when battle ends -> Catcoon can flee again from remaining/new threat.
    cat._yuna_bond.collar.order = "follow"
    cat._yuna_bond.collar.hunt = true
    cat._yuna_bond.collar.mode = nil
    cat.components.health.currenthealth = 50
    owner._yuna_active_fight = { target = hound1, time = tnow }
    cat._yuna_rally = { owner = owner, target = hound1 }
    cat._yuna_duel_target = hound1
    cat._yuna_duel_owner = owner
    cat.components.combat.target = hound1
    nearby = { hound1, hound2 }
    hound1.components.combat.target = owner
    hound2.components.combat.target = cat
    cat:PushEvent("attacked", { attacker = hound2, damage = 10 })
    assert(not cat._yuna_bond.retreating and cat._yuna_rally ~= nil, "active rally must block retreat while Yuna fights target")
    hound1.components.health.currenthealth = 0
    cat:PushEvent("killed", { victim = hound1 })
    assert(cat._yuna_rally == nil, "killing rallied target must clear _yuna_rally immediately")
    hound2.components.combat.target = cat
    cat:PushEvent("attacked", { attacker = hound2, damage = 10 })
    assert(cat._yuna_bond.retreating == true and cat._yuna_homebound == true, "after rally ends hurt Catcoon must flee again")
    Companion.GoingHome(cat, cat._yuna_bond)
    cat._yuna_bond.retreating, cat._yuna_homebound = nil, nil
    cat._yuna_travel = nil
    hound1.components.health.currenthealth = 150

    -- ActiveRally clears immediately when Yuna stops fighting (window expired).
    cat._yuna_rally = { owner = owner, target = hound1 }
    cat._yuna_duel_target = hound1
    cat.components.combat.target = hound1
    cat.components.health.currenthealth = 50
    tnow = tnow + 10
    cat:PushEvent("attacked", { attacker = hound1, damage = 10 })
    assert(cat._yuna_rally == nil and cat._yuna_bond.retreating == true, "expired owner fight must clear rally and allow fleeing")
    Companion.GoingHome(cat, cat._yuna_bond)
    cat._yuna_bond.retreating, cat._yuna_homebound = nil, nil
    cat._yuna_travel = nil

    -- 3) Persistent Catcoon HP netvars & badge widget.
    cat.components.health.currenthealth = 190
    cat:PushEvent("healthdelta")
    assert(owner._yuna_catcoon_hp:value() == 190 and owner._yuna_catcoon_maxhp:value() == 210, "healthdelta must sync netvars immediately")
    local closed_den = entity("catcoonden")
    closed_den._yuna_bond = { owner = owner.userid, level = 3, xp = 0, stored_hp = 100, stored_at = Routine.Now() }
    TheWorld._yuna_companions[owner.userid] = closed_den
    TheWorld.state.time = TheWorld.state.time + 0.25
    owner:_yuna_track_tick()
    assert(owner._yuna_catcoon_hp:value() > 100 and owner._yuna_catcoon_maxhp:value() == 210, "closed stump must sync regenerating HP")
    is_cave = true
    owner:_yuna_track_tick()
    assert(owner._yuna_catcoon_hp:value() == 0 and owner._yuna_catcoon_maxhp:value() == 0, "Caves must clear Catcoon HP netvars")
    is_cave = false
    TheWorld._yuna_companions[owner.userid] = cat
    cat.components.health.currenthealth = 0
    cat:PushEvent("death")
    assert(owner._yuna_catcoon_hp:value() == 0 and owner._yuna_catcoon_maxhp:value() == 0, "death must clear Catcoon HP netvars")

    -- Badge pulses, warning, and hide states.
    local pulses, warn = {}, false
    package.loaded["widgets/badge"] = {
        _ctor = function(self, _, o)
            self.owner = o
            self.inst = { ListenForEvent = function(_, ev, fn, src) (src or o):ListenForEvent(ev, fn) end }
            self.underNumber = widget()
            self.num = { SetString = function(n, s) n.text = s end }
        end,
        SetPercent = function(self, p) self.pct = p end,
    }
    package.loaded["widgets/image"] = function() local img = widget(); img.SetTint = noop; return img end
    package.loaded["widgets/yuna_catcoon_health_badge"] = nil
    local CatBadge = require("widgets/yuna_catcoon_health_badge")
    local cb = setmetatable(widget(), { __index = CatBadge })
    cb.Show = function(self) self.shown = true end
    cb.Hide = function(self) self.shown = false end
    cb.PulseRed = function() table.insert(pulses, "red") end
    cb.PulseGreen = function() table.insert(pulses, "green") end
    cb.StartWarning = function() warn = true end
    cb.StopWarning = function() warn = false end
    owner._yuna_catcoon_hp:set(0)
    owner._yuna_catcoon_maxhp:set(0)
    CatBadge.ctor(cb, owner)
    assert(cb.shown == false)
    owner._yuna_catcoon_hp:set(200)
    owner._yuna_catcoon_maxhp:set(210)
    owner:PushEvent("yuna_catcoon_hpdirty")
    assert(cb.shown == true and cb.num.text == "200" and not warn)
    owner._yuna_catcoon_hp:set(50)
    owner:PushEvent("yuna_catcoon_hpdirty")
    assert(pulses[1] == "red" and warn == true)
    owner._yuna_catcoon_hp:set(120)
    owner:PushEvent("yuna_catcoon_hpdirty")
    assert(pulses[2] == "green" and warn == false)
    cb:SetHUDHidden(true)
    assert(cb.shown == false)
    cb:SetHUDHidden(false)
    assert(cb.shown == true)

    package.loaded["widgets/yuna_catcoon_health_badge"] = nil
    package.loaded["widgets/screen"], package.loaded["widgets/redux/templates"], UICOLOURS = old_screen, old_templates, old_colors
    package.loaded["widgets/badge"], package.loaded["widgets/image"] = old_badge_mod, old_image_mod
    Ents, TheSim, FindEntity, AllPlayers, GetTime, TheWorld.state = old_ents, old_sim, old_find, old_all, old_time, old_state
    TheWorld._yuna_companions, GetModRPC, SendModRPCToServer, TheFrontEnd = old_companions, old_rpc, old_send, old_front
    TheWorld.HasTag = old_cave
end)()
print("OK: v2.1.3 additions (Support stance, rally expiry -> flee, persistent Catcoon HP badge & netvars)")

-- v2.1.4: Cautious boss finish exception & base/stump chase rescue (aggroed-on-Yuna only).
;(function()
    local Companion = require("yuna_catcoon_companion")
    local Progress = require("yuna_catcoon_progress")
    local Routine = require("yuna_catcoon_routine")
    local old_ents, old_sim, old_find, old_all, old_time, old_state = Ents, TheSim, FindEntity, AllPlayers, GetTime, TheWorld.state
    local old_companions, old_cave = TheWorld._yuna_companions, TheWorld.HasTag
    local old_release = Companion.ReleaseResident
    local old_pathfinder, old_map = TheWorld.Pathfinder, TheWorld.Map
    local old_spawn = SpawnPrefab
    SpawnPrefab = function(pf)
        local m = entity(pf)
        m.Network = { SetClassifiedTarget = noop }
        m.TrackEntity = noop
        return m
    end
    local sim_now = 500
    GetTime = function() return sim_now end
    TheWorld.state = { cycles = 1, time = 100, isday = true, israining = false, phase = "day" }
    TheWorld.HasTag = no
    TheWorld._yuna_companions = {}
    TheWorld.Pathfinder = { IsClear = yes }
    TheWorld.Map = { IsPassableAtPoint = yes }
    Ents = {}

    local function place(e, x, z)
        e._pos = { x = x, z = z }
        e.Transform = { GetWorldPosition = function() return e._pos.x, 0, e._pos.z end }
        e.GetPosition = function(self) return { x = self._pos.x, y = 0, z = self._pos.z, DistSq = function(a, b) return (a.x-b.x)^2 + (a.z-b.z)^2 end, Get = function(a) return a.x, 0, a.z end } end
        e.GetDistanceSqToInst = function(self, other)
            local dx, dz = self._pos.x - other._pos.x, self._pos.z - other._pos.z
            return dx*dx + dz*dz
        end
        e.GetDistanceSqToPoint = function(self, pt)
            local dx, dz = self._pos.x - (pt.x or 0), self._pos.z - (pt.z or 0)
            return dx*dx + dz*dz
        end
        e.IsNear = function(self, other, dist) return self:GetDistanceSqToInst(other) <= dist*dist end
        e.IsInLimbo = no
    end

    local owner = entity("yuna")
    owner.userid = "KU_V214"
    owner.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no }
    owner.components.inventory = { equipslots = {} }
    owner.components.leader = { AddFollower = noop }
    owner.components.talker = { Say = noop }
    owner.DoPeriodicTask = function(self, dt, fn) if dt == 1 then self._tick = fn end return { Cancel = noop } end
    owner._yuna_catcoon_hp, owner._yuna_catcoon_maxhp = net(), net()
    place(owner, 0, 0)
    AllPlayers = { owner }
    Companion.Track(owner)

    local den = entity("catcoonden")
    den.components.childspawner = { childreninside = 0, childrenoutside = {} }
    den.lives_left = 9
    place(den, -18, 0)

    local function make_cat(lvl, hp, order, mode, hunt, x, z)
        local c = entity("catcoon")
        c.components.named = { SetName = noop }
        c.components.follower = { GetLeader = function() return nil end, StopFollowing = noop, AddLoyaltyTime = noop }
        c.components.sleeper = { IsAsleep = no, WakeUp = noop, SetSleepTest = noop }
        c.components.locomotor = { SetExternalSpeedMultiplier = noop, RemoveExternalSpeedMultiplier = noop, Stop = noop, GoToPoint = noop, GetWalkSpeed = function() return 3 end }
        c.components.homeseeker = { home = den }
        c.components.inventory = { IsFull = no }
        c.components.health = { currenthealth = hp, maxhealth = 271, IsDead = no, IsHurt = function(self) return self.currenthealth < self.maxhealth end, SetCurrentHealth = function(self, v) self.currenthealth = v end }
        c.components.combat = {
            defaultdamage = 36, min_attack_period = 1.75, attackrange = 3, hitrange = 3,
            GetCooldown = function() return 0 end,
            CanTarget = yes,
            SetTarget = function(self, t) self.target = t end,
            DropTarget = function(self)
                local old_t = self.target
                self.target = nil
                c:PushEvent("droppedtarget", { target = old_t })
            end,
            DoAttack = function() end,
        }
        c.sg = { currentstate = { name = "idle" }, HasStateTag = no, HasAnyStateTag = no, GoToState = function(s, st) s.currentstate.name = st end }
        c.entity = { SetCanSleep = noop }
        c.AddComponent = function(self, name) self.components[name] = self.components[name] or {} end
        c.PickRandomGift = noop
        c.DoTaskInTime = function(_, _, fn) if fn then fn() end end
        c._yuna_bond = { owner = owner.userid, level = lvl, xp = 0, collar = { name = "Kitty", order = order, hunt = hunt, mode = mode }, players = { [owner.userid] = { trust = 100 } } }
        place(c, x, z)
        Companion.Attach(c)
        Progress.Apply(c)
        c.components.health.currenthealth = hp
        TheWorld._yuna_companions[owner.userid] = c
        return c
    end

    local function make_mob(kind, hp, maxhp, dmg, tags, x, z, target, pdp)
        local m = entity(kind)
        for _, tg in ipairs(tags or {}) do m:AddTag(tg) end
        m.components.health = { currenthealth = hp, maxhealth = maxhp, IsDead = no }
        m.components.combat = { defaultdamage = dmg, min_attack_period = 2.0, hitrange = 3, attackrange = 3, playerdamagepercent = pdp, target = target, GetCooldown = function() return 0 end }
        m.sg = { HasStateTag = no }
        place(m, x, z)
        return m
    end

    local world_ents = {}
    FindEntity = function() return nil end
    TheSim = {
        FindEntities = function(_, x, _, z, r, must, cant)
            local out = {}
            for _, e in ipairs(world_ents) do
                if e:IsValid() then
                    local dx, dz = e._pos.x - x, e._pos.z - z
                    if dx*dx + dz*dz <= r*r then
                        local ok = true
                        for _, tg in ipairs(cant or {}) do if e:HasTag(tg) then ok = false; break end end
                        if ok then table.insert(out, e) end
                    end
                end
            end
            return out
        end,
    }

    -- 1) Cautious boss finish: cap at 250 HP, require Yuna fighting, require 1-hit survival margin.
    local cat = make_cat(12, 271, "follow", nil, true, 1, 0)
    local deer = make_mob("deerclops", 4000, 4000, 150, { "epic", "largecreature" }, 2, 0, owner, 0.5)
    world_ents = { deer }
    owner:PushEvent("onhitother", { target = deer, damage = 40, damageresolved = 40 })
    assert(cat._yuna_duel_target == nil, "must skip 4000 HP Deerclops")

    deer.components.health.currenthealth = 350
    owner:PushEvent("onhitother", { target = deer, damage = 40, damageresolved = 40 })
    assert(cat._yuna_duel_target == nil, "must skip 350 HP Deerclops (over 250 HP cap)")

    -- 150 HP without Yuna fighting must not engage
    deer.components.health.currenthealth = 140
    owner._yuna_active_fight = nil
    owner:PushEvent("attacked", { attacker = deer })
    assert(cat._yuna_duel_target == nil and cat._yuna_bond.retreating == true, "must flee 150 HP Deerclops if Yuna not fighting it")
    cat._yuna_bond.retreating, cat._yuna_homebound = nil, nil
    cat._yuna_travel = nil

    -- Hurt L12 (160 HP <= 150 + 27.1 safety) must not engage
    cat.components.health.currenthealth = 160
    owner:PushEvent("onhitother", { target = deer, damage = 40, damageresolved = 40 })
    assert(cat._yuna_duel_target == nil, "hurt cat must skip 150 HP Deerclops")

    -- Healthy L12 (271 HP > 150 + 27.1) + Yuna fighting 150 HP Deerclops -> engages!
    cat.components.health.currenthealth = 271
    owner:PushEvent("onhitother", { target = deer, damage = 40, damageresolved = 40 })
    assert(cat._yuna_duel_target == deer and cat.components.combat.target == deer, "healthy L12 must finish 150 HP Deerclops with Yuna")

    -- Taking a boss hit down to 121 HP must trigger retreat immediately (never stay for 2nd hit).
    cat.components.health.currenthealth = 121
    cat:PushEvent("attacked", { attacker = deer, damage = 150 })
    assert(cat._yuna_bond.retreating == true and cat._yuna_duel_target == nil, "must retreat after Deerclops drops HP to 121")

    -- 2) Base & stump chase rescue: strictly requires mob already targeting Yuna.
    cat = make_cat(12, 271, "free", nil, true, -24, 0)
    local hound = make_mob("hound", 150, 150, 20, { "hound", "monster" }, 6, 0, nil)
    world_ents = { hound }
    owner:_tick()
    assert(cat._yuna_travel == nil and cat._yuna_duel_target == nil, "must NOT rescue against unaggroed hound")

    hound.components.combat.target = owner
    cat._yuna_bond.players[owner.userid].trust = 80
    owner:_tick()
    assert(cat._yuna_travel == nil and cat._yuna_duel_target == nil, "must NOT rescue at Trust 80 (requires > 80)")
    cat._yuna_bond.players[owner.userid].trust = 81
    owner:_tick()
    assert(cat._yuna_travel ~= nil and cat._yuna_travel.kind == "rescue" and cat._yuna_travel.target == hound,
        "must sprint from base to rescue Yuna when hound targets her and Trust > 80")

    -- Stump rescue: stays inside when heal_to_full, Peaceful, Stay, or outnumbered by 4 hounds; exits when healthy!
    local released_cat
    Companion.ReleaseResident = function(d)
        released_cat = make_cat(12, 271, "free", nil, true, d._pos.x, d._pos.z)
        return released_cat
    end
    den._yuna_bond = { owner = owner.userid, level = 12, xp = 0, stored_hp = 271, stored_at = Routine.Now(), collar = { name = "Kitty", order = "free", hunt = true }, players = { [owner.userid] = { trust = 100 } } }
    TheWorld._yuna_companions[owner.userid] = den

    den._yuna_bond.heal_to_full = true
    owner:_tick()
    assert(released_cat == nil, "injured stump cat must stay inside")
    den._yuna_bond.heal_to_full = nil

    den._yuna_bond.collar.hunt = false
    owner:_tick()
    assert(released_cat == nil, "Peaceful stump cat must stay inside")
    den._yuna_bond.collar.hunt = true

    den._yuna_bond.collar.order = "stay"
    owner:_tick()
    assert(released_cat == nil, "Stay stump cat must stay inside")
    den._yuna_bond.collar.order = "free"

    local h2 = make_mob("hound", 150, 150, 20, { "hound", "monster" }, 7, 1, owner)
    local h3 = make_mob("hound", 150, 150, 20, { "hound", "monster" }, 7, -1, owner)
    local h4 = make_mob("hound", 150, 150, 20, { "hound", "monster" }, 8, 0, owner)
    world_ents = { hound, h2, h3, h4 }
    owner:_tick()
    assert(released_cat == nil, "stump cat must NOT emerge into 4 hounds")

    world_ents = { hound }
    owner:_tick()
    assert(released_cat ~= nil and released_cat._yuna_travel ~= nil and released_cat._yuna_travel.kind == "rescue",
        "healthy stump cat must emerge and sprint to rescue Yuna from 1 hound")

    SpawnPrefab = old_spawn
    Companion.ReleaseResident = old_release
    TheWorld.Pathfinder, TheWorld.Map = old_pathfinder, old_map
    Ents, TheSim, FindEntity, AllPlayers, GetTime, TheWorld.state = old_ents, old_sim, old_find, old_all, old_time, old_state
    TheWorld._yuna_companions, TheWorld.HasTag = old_companions, old_cave
end)()
print("OK: v2.1.4 additions (cautious boss finish cap & base/stump chase rescue)")

-- v2.1.5: LMB petting, compact collar panel (no Pet button), and personality habit cap of 20.
;(function()
    local Bond = require("yuna_catcoon_bond")
    local Companion = require("yuna_catcoon_companion")
    local old_actions, old_state, old_all = ACTIONS, TheWorld.state, AllPlayers
    ACTIONS = { YUNA_PET_CATCOON = "YUNA_PET_CATCOON" }
    TheWorld.state = { cycles = 10, time = 0, isday = true, israining = false, phase = "day" }

    local p = entity("yuna")
    p.userid = "KU_PET"
    p.components.sanity = { DoDelta = noop }
    local c = entity("catcoon")
    c:AddTag("yuna_pettable")
    local left_acts, right_acts = {}, {}
    Bond.Collect(c, p, left_acts, false)
    Bond.Collect(c, p, right_acts, true)
    assert(#left_acts == 1 and left_acts[1] == "YUNA_PET_CATCOON", "pet must collect on left-click only")
    assert(#right_acts == 0, "pet must NOT collect on right-click")

    -- Habit cap at 20: legacy >20 clamps immediately and training never exceeds 20.
    local rec = { trust = 100, habits = { day = 10, playful = 45, hunter = 12, personality = "playful", today = {} } }
    c._yuna_bond = { owner = p.userid, collar = { order = "follow", hunt = false }, players = { [p.userid] = rec } }
    Companion.Activity(c, p, rec, "fetch")
    assert(rec.habits.playful == 20, "legacy habit 45 must clamp to 20 and stay capped at 20, got " .. tostring(rec.habits.playful))
    Companion.Activity(c, p, rec, "fetch")
    assert(rec.habits.playful == 20, "2nd fetch must remain capped at 20")
    assert(rec.habits.personality == "playful", "personality must remain playful after cap")

    -- Verify compact panel creates 6 buttons (Save name + 5 orders), zero "pet" RPC, and cycles stances.
    local old_screen, old_templates, old_colors = package.loaded["widgets/screen"], package.loaded["widgets/redux/templates"], UICOLOURS
    local old_rpc, old_send, old_front = GetModRPC, SendModRPCToServer, TheFrontEnd
    local btn_labels, sent_cmds, labels_seen = {}, {}, {}
    UICOLOURS = { WHITE = {} }
    package.loaded["widgets/screen"] = { _ctor = noop }
    package.loaded["widgets/redux/templates"] = {
        BackgroundTint = widget,
        ScreenRoot = widget,
        CurlyWindow = widget,
        StandardSingleLineTextEntry = function()
            local e = widget()
            e.textbox = { SetTextLengthLimit = noop, SetString = noop, GetString = function() return "Kitty" end }
            return e
        end,
        StandardButton = function(cb, label)
            table.insert(btn_labels, label)
            local b = widget()
            b.cb = cb
            return b
        end,
    }
    local old_text = package.loaded["widgets/text"]
    package.loaded["widgets/text"] = function(_, _, text)
        table.insert(labels_seen, text)
        return widget()
    end
    GetModRPC = function() return "cmd" end
    SendModRPCToServer = function(_, _, act, val) table.insert(sent_cmds, { act, val }) end
    TheFrontEnd = { PopScreen = noop }
    package.loaded["widgets/yuna_catcoon_panel"] = nil
    local Panel = require("widgets/yuna_catcoon_panel")
    local pnl = widget()
    Panel.ctor(pnl, 9, 100, 95, false, "affectionate", "Kitty", "follow", "support", 0, 9, 12, 100, 208, 271, 271, true)
    assert(#btn_labels == 6, "compact panel must have 6 buttons total (Save name + 5 orders), got " .. #btn_labels)
    assert(btn_labels[2] == pick("Follow", "Seguir", "跟随"))
    assert(labels_seen[2] == pick("Trust 100/100", "Confiança 100/100", "信任度 100/100"))
    assert(not table.concat(labels_seen, "|"):find("+0/20", 1, true), "compact panel must omit daily trust line")

    package.loaded["widgets/yuna_catcoon_panel"] = nil
    package.loaded["widgets/text"] = old_text
    package.loaded["widgets/screen"], package.loaded["widgets/redux/templates"], UICOLOURS = old_screen, old_templates, old_colors
    GetModRPC, SendModRPCToServer, TheFrontEnd = old_rpc, old_send, old_front
    ACTIONS, TheWorld.state, AllPlayers = old_actions, old_state, old_all
end)()
print("OK: v2.1.5 additions (LMB petting, compact panel, 20-point personality cap)")

-- v2.1.6: "How to Tame a Catcoon" paginated guide book screen.
;(function()
    local old_screen, old_templates, old_text, old_colors, old_front =
        package.loaded["widgets/screen"], package.loaded["widgets/redux/templates"],
        package.loaded["widgets/text"], UICOLOURS, TheFrontEnd
    local popped = 0
    local texts, btns = {}, {}
    UICOLOURS = { WHITE = {}, GOLD_SELECTED = {} }
    package.loaded["widgets/screen"] = { _ctor = noop }
    package.loaded["widgets/redux/templates"] = {
        BackgroundTint = widget, ScreenRoot = widget, CurlyWindow = widget,
        StandardButton = function(cb, label)
            local b = widget()
            b.cb, b.label, b.enabled = cb, label, true
            b.Enable = function(self) self.enabled = true end
            b.Disable = function(self) self.enabled = false end
            table.insert(btns, b)
            return b
        end,
    }
    package.loaded["widgets/text"] = function(_, _, s)
        local t = widget()
        t.text = s
        t.SetString = function(self, v) self.text = v end
        table.insert(texts, t)
        return t
    end
    TheFrontEnd = { PopScreen = function() popped = popped + 1 end }
    package.loaded["widgets/yuna_catcoon_guide_screen"] = nil
    local Guide = require("widgets/yuna_catcoon_guide_screen")
    local g = widget()
    Guide.ctor(g)
    assert(g._yuna_page() == 1 and g._yuna_total == 5)
    assert(texts[1].text == pick("1. Befriending & Taming", "1. Amizade e Domesticação", "1. 结交与驯服"))
    assert(btns[1].enabled == false and btns[2].enabled == true, "prev disabled on page 1")
    btns[1].cb()
    assert(g._yuna_page() == 1, "cannot go before page 1")
    for p = 2, 5 do
        btns[2].cb()
        assert(g._yuna_page() == p, "expected page " .. p)
        assert(#(texts[1].text or "") > 0 and #(texts[2].text or "") > 40, "page text must be populated")
    end
    assert(btns[1].enabled == true and btns[2].enabled == false, "next disabled on page 5")
    btns[2].cb()
    assert(g._yuna_page() == 5, "cannot go past page 5")
    local old_cancel = CONTROL_CANCEL
    CONTROL_CANCEL = 99
    Guide.OnControl(g, CONTROL_CANCEL, false)
    assert(popped == 1, "ESC must close guide screen")
    CONTROL_CANCEL = old_cancel
    -- Verify Playful personality restores +5 sanity up to 2x/day (+10 total, 0 on 3rd).
    local old_state_play = TheWorld.state
    TheWorld.state = { cycles = 1, time = 0 }
    local Companion = require("yuna_catcoon_companion")
    local sanity_gain = 0
    local p_play = entity("yuna")
    p_play.userid = "KU_PLAY"
    p_play.components.sanity = { DoDelta = function(_, d) sanity_gain = sanity_gain + d end }
    local c_play = entity("catcoon")
    local rec_play = { trust = 100, habits = { day = 1, playful = 10, personality = "playful", today = {} } }
    c_play._yuna_bond = { owner = p_play.userid, collar = { order = "follow", hunt = false }, players = { [p_play.userid] = rec_play } }
    Companion.Activity(c_play, p_play, rec_play, "fetch")
    Companion.Activity(c_play, p_play, rec_play, "fetch")
    Companion.Activity(c_play, p_play, rec_play, "fetch")
    assert(sanity_gain == 10, "Playful fetch must restore +5 sanity x2/day (=10), got " .. tostring(sanity_gain))
    TheWorld.state = old_state_play
    package.loaded["widgets/yuna_catcoon_guide_screen"] = nil
    package.loaded["widgets/screen"], package.loaded["widgets/redux/templates"] = old_screen, old_templates
    package.loaded["widgets/text"], UICOLOURS, TheFrontEnd = old_text, old_colors, old_front
end)()
print("OK: v2.1.6 additions (How to Tame a Catcoon 5-page guide screen)")

;(function()
    local old_time, old_companions = GetTime, TheWorld._yuna_companions
    local old_ents = Ents
    local sim_now = 100
    GetTime = function() return sim_now end
    local Companion = require("yuna_catcoon_companion")
    local owner = entity("yuna")
    owner.userid = "KU_SPAM"
    owner.x, owner.z = 0, 0
    local speeches = 0
    owner.components.talker = { Say = function() speeches = speeches + 1 end }
    local home = entity("catcoonden")
    home.x, home.z = 20, 0
    local cat = entity("catcoon")
    cat.x, cat.z = 2, 0
    cat.components.health = { maxhealth = 200, currenthealth = 200, IsDead = function() return false end }
    cat.components.follower = { leader = owner, SetLeader = function(self, l) self.leader = l end, StopFollowing = function(self) self.leader = nil end }
    cat.components.combat = {
        target = nil,
        DropTarget = function(self) self.target = nil end,
        SetTarget = function(self, t) self.target = t end,
        CanTarget = function() return true end,
    }
    cat.components.locomotor = {
        Stop = noop,
        GoToPoint = noop,
        GoToEntity = noop,
        RemoveExternalSpeedMultiplier = noop,
        SetExternalSpeedMultiplier = noop,
    }
    cat.components.homeseeker = { home = home }
    cat.components.sleeper = { IsAsleep = function() return false end, WakeUp = noop }
    cat.IsNear = function(self, other, dist)
        local dx, dz = (self.x or 0) - (other.x or 0), (self.z or 0) - (other.z or 0)
        return dx * dx + dz * dz <= dist * dist
    end
    cat.GetPosition = function(self) return Vector3(self.x or 0, 0, self.z or 0) end
    owner.GetPosition = cat.GetPosition
    cat.IsInLimbo = function() return false end
    cat.sg = { currentstate = { name = "idle" }, GoToState = function(self, s) self.currentstate = { name = s } end, HasStateTag = function() return false end }
    cat._yuna_bond = {
        owner = owner.userid,
        level = 1,
        collar = { order = "follow", hunt = false, mode = "support", name = "Mittens" },
        players = { [owner.userid] = { trust = 100 } },
    }
    TheWorld._yuna_companions = { [owner.userid] = cat }
    Ents = {}

    -- 1. Redundant follow when already beside Yuna in follow mode is a silent no-op.
    assert(Companion.SurfaceOrder(owner, "follow") == true)
    assert(speeches == 0, "redundant follow near owner must not trigger speech")

    -- 2. Moving cat away lets follow execute; immediate retreat within 0.6s is throttled.
    cat.x = 12
    assert(Companion.SurfaceOrder(owner, "follow") == true)
    assert(speeches == 1, "follow from afar must speak once")
    assert(Companion.SurfaceOrder(owner, "retreat") == nil, "retreat within 0.6s cooldown must be blocked")
    assert(cat._yuna_bond.collar.order == "follow", "blocked retreat must not change order")

    -- 3. After cooldown expires, retreat cancels an active rescue travel.
    sim_now = sim_now + 0.7
    local mob = entity("spider")
    cat._yuna_travel = { kind = "rescue", owner = owner, target = mob }
    assert(Companion.SurfaceOrder(owner, "retreat") == true, "retreat must cancel active rescue travel")
    assert(cat._yuna_bond.collar.order == "home", "retreat must switch order to home")
    assert(not cat._yuna_travel or cat._yuna_travel.kind ~= "rescue", "rescue travel must be cleared")
    assert(speeches == 2)

    -- 4. Second retreat immediately after must also be throttled by cooldown.
    assert(Companion.SurfaceOrder(owner, "retreat") == nil, "repeat retreat within 0.6s must be throttled")

    GetTime, TheWorld._yuna_companions, Ents = old_time, old_companions, old_ents
end)()
print("OK: Catcoon surface order anti-spam cooldown, redundant follow guard, and rescue retreat override")

;(function()
    local old_time, old_find = GetTime, TheSim.FindEntities
    local sim_now = 500
    GetTime = function() return sim_now end

    -- 1. Skills.ToggleMeditate blocks rapid V toggles within 0.35s.
    local m = create()
    m.components.health.currenthealth = 150
    m.components.hunger.current = 150
    Skills.ToggleMeditate(m)
    assert(m._yuna_meditating, "first ToggleMeditate must enter meditation")
    Skills.ToggleMeditate(m)
    assert(m._yuna_meditating, "ToggleMeditate within 0.35s must be ignored")
    sim_now = sim_now + 0.4
    Skills.ToggleMeditate(m)
    assert(not m._yuna_meditating, "ToggleMeditate after 0.35s must exit meditation")

    -- 2. Skills.Dodge rate-limits low-mana speech to once per 1.5s.
    local d = create()
    local blink_says = 0
    d.components.talker = { Say = function() blink_says = blink_says + 1 end }
    d:SetYunaMana(0)
    Skills.Dodge(d, 0)
    assert(blink_says == 1, "first low-mana Dodge must speak once")
    sim_now = sim_now + 0.5
    Skills.Dodge(d, 0)
    assert(blink_says == 1, "repeat low-mana Dodge within 1.5s must stay silent")
    sim_now = sim_now + 1.1
    Skills.Dodge(d, 0)
    assert(blink_says == 2, "low-mana Dodge after 1.5s must speak again")

    -- 3. Spirit.Possess rate-limits repeated lookups within 0.15s, but releasing stays instant.
    local calls = 0
    local ghost_p = create()
    ghost_p:AddTag("playerghost")
    ghost_p.sg = { currentstate = { name = "idle" }, HasStateTag = function() return false end, GoToState = noop }
    TheSim.FindEntities = function() calls = calls + 1; return {} end
    Spirit.Possess(ghost_p, 0, nil, 5, 0)
    assert(calls == 1, "first ghost possess lookup must run")
    Spirit.Possess(ghost_p, 0, nil, 5, 0)
    assert(calls == 1, "second possess lookup within 0.15s must be rate-limited")
    sim_now = sim_now + 0.2
    Spirit.Possess(ghost_p, 0, nil, 5, 0)
    assert(calls == 2, "possess lookup after 0.15s must run")

    -- Releasing an active host must bypass _yuna_possess_at immediately.
    local pilot = create()
    local animal = entity("rabbit")
    animal.components.health = { IsDead = function() return false end, maxhealth = 25, currenthealth = 25 }
    animal.components.locomotor = { Stop = noop, RemoveExternalSpeedMultiplier = noop, SetExternalSpeedMultiplier = noop }
    animal.GetPosition = function() return Vector3(0, 0, 0) end
    local left = false
    pilot._yuna_possess_at = sim_now
    pilot._projection = { seq = 7, vessel = animal, animal = animal, task = { Cancel = function() left = true end }, timers = {} }
    pilot.components.sanity = { externalmodifiers = { RemoveModifier = noop } }
    pilot._yuna_spirit_target = net()
    pilot._yuna_vessel = net()
    pilot._yuna_vessel_seq = net()
    pilot._yuna_animal_hp = net()
    pilot._yuna_animal_maxhp = net()
    pilot._yuna_special_icon = net()
    pilot._yuna_attack_time = net()
    pilot._yuna_special_time = net()
    pilot._yuna_blink_time = net()
    pilot:AddTag("yuna_projecting")
    Spirit.Possess(pilot, 7)
    assert(left or (pilot._projection and pilot._projection.animal == nil), "releasing active host must not be delayed by rate-limit")

    GetTime, TheSim.FindEntities = old_time, old_find
end)()
print("OK: RPC anti-spam guards for ToggleMeditate, Dodge speech, and Possess (instant release)")

;(function()
    -- Trust gating for SurfaceOrder: Follow requires Trust > 60; Retreat works at any Trust.
    local old_time, old_companions, old_ents = GetTime, TheWorld._yuna_companions, Ents
    local sim_now = 900
    GetTime = function() return sim_now end
    local Companion = require("yuna_catcoon_companion")
    local L = require("yuna_strings")
    local owner = entity("yuna")
    owner.userid = "KU_TRUST_GATE"
    owner.x, owner.z = 0, 0
    local last_say
    owner.components.talker = { Say = function(_, s) last_say = s end }
    local home = entity("catcoonden")
    home.x, home.z = 20, 0
    local cat = entity("catcoon")
    cat.x, cat.z = 12, 0
    cat.components.health = { maxhealth = 200, currenthealth = 200, IsDead = no }
    cat.components.follower = { leader = nil, SetLeader = function(self, l) self.leader = l end, StopFollowing = function(self) self.leader = nil end }
    cat.components.combat = { target = nil, DropTarget = noop, SetTarget = noop, CanTarget = yes }
    cat.components.locomotor = { Stop = noop, GoToPoint = noop, GoToEntity = noop, RemoveExternalSpeedMultiplier = noop, SetExternalSpeedMultiplier = noop }
    cat.components.homeseeker = { home = home }
    cat.components.sleeper = { IsAsleep = no, WakeUp = noop }
    cat.IsNear = function(self, other, dist)
        local dx, dz = (self.x or 0) - (other.x or 0), (self.z or 0) - (other.z or 0)
        return dx * dx + dz * dz <= dist * dist
    end
    cat.GetPosition = function(self) return Vector3(self.x or 0, 0, self.z or 0) end
    owner.GetPosition = cat.GetPosition
    cat.IsInLimbo = no
    cat.sg = { currentstate = { name = "idle" }, GoToState = noop, HasStateTag = no }
    local rec = { trust = 60 }
    cat._yuna_bond = { owner = owner.userid, level = 1, collar = { order = "stay", hunt = false, name = "Mittens" }, players = { [owner.userid] = rec } }
    TheWorld._yuna_companions = { [owner.userid] = cat }
    Ents = {}

    assert(Companion.SurfaceOrder(owner, "follow") == nil)
    assert(last_say == L.collar_call_trust:format("Mittens"), "Trust 60 must refuse Follow call")
    assert(cat._yuna_bond.collar.order == "stay")

    sim_now = sim_now + 0.7
    rec.trust = 61
    assert(Companion.SurfaceOrder(owner, "follow") == true)
    assert(cat._yuna_bond.collar.order == "follow", "Trust 61 must answer Follow call")

    sim_now = sim_now + 0.7
    rec.trust = 30
    assert(Companion.SurfaceOrder(owner, "retreat") == true)
    assert(cat._yuna_bond.collar.order == "home", "Retreat must work even at low Trust")

    -- Panel renders Trust X/100 only (no Contentment, no hungry/low-trust warning).
    local old_screen, old_tpl, old_colors, old_text = package.loaded["widgets/screen"], package.loaded["widgets/redux/templates"], UICOLOURS, package.loaded["widgets/text"]
    local rendered = {}
    UICOLOURS = { WHITE = {} }
    package.loaded["widgets/screen"] = { _ctor = noop }
    package.loaded["widgets/redux/templates"] = {
        BackgroundTint = widget, ScreenRoot = widget, CurlyWindow = widget,
        StandardButton = function() return widget() end,
        StandardSingleLineTextEntry = function() local f = widget(); f.textbox = { SetTextLengthLimit = noop, SetString = noop, GetString = function() return "" end }; return f end,
    }
    package.loaded["widgets/text"] = function(_, _, s) table.insert(rendered, s); return widget() end
    package.loaded["widgets/yuna_catcoon_panel"] = nil
    local Panel = require("widgets/yuna_catcoon_panel")
    local pinst = widget()
    Panel.ctor(pinst, 1, 35, 0, true, "none", "Mittens", "follow", false, 0, 9, 3, 10, 56, 200, 200, false)
    local joined = table.concat(rendered, "\n")
    assert(joined:find(L.collar_status:format(35), 1, true), "panel must show Trust X/100")
    assert(not joined:find(L.collar_hungry, 1, true), "panel must NOT show hungry/low-trust warning")
    assert(not joined:find("Satisfação", 1, true) and not joined:find("Contentment", 1, true), "panel must NOT mention Contentment")

    package.loaded["widgets/yuna_catcoon_panel"] = nil
    package.loaded["widgets/screen"], package.loaded["widgets/redux/templates"], package.loaded["widgets/text"], UICOLOURS = old_screen, old_tpl, old_text, old_colors
    GetTime, TheWorld._yuna_companions, Ents = old_time, old_companions, old_ents
end)()
print("OK: unified Trust thresholds (>80 rescue, >60 follow call, <40 pet hiss) and clean panel")

;(function()
    local old_time, old_companions, old_ents = GetTime, TheWorld._yuna_companions, Ents
    local old_while, old_run, old_face, old_action, old_wander = WhileNode, RunAway, FaceEntity, ActionNode, Wander
    WhileNode = function(cond, name, child) return { cond = cond, name = name, child = child } end
    RunAway = function() return {} end
    FaceEntity = function() return {} end
    ActionNode = function(fn) return { fn = fn } end
    Wander = function() return {} end
    local sim_now = 1200
    GetTime = function() return sim_now end
    local Companion = require("yuna_catcoon_companion")
    local owner = entity("yuna")
    owner.userid = "KU_HB_FIX"
    owner.x, owner.z = 20, 0
    owner.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no }
    owner.GetPosition = function(self) return Vector3(self.x or 0, 0, self.z or 0) end
    owner.IsNear = function(self, other, dist)
        local dx, dz = (self.x or 0) - (other.x or 0), (self.z or 0) - (other.z or 0)
        return dx * dx + dz * dz <= dist * dist
    end

    local cat = entity("catcoon")
    cat.x, cat.z = 0, 0
    cat.components.health = { currenthealth = 215, maxhealth = 215, IsDead = no }
    cat.components.combat = { target = nil, defaultdamage = 28, min_attack_period = 1.9, attackrange = 2, hitrange = 2, CanTarget = yes, DropTarget = noop, SetTarget = function(self, t) self.target = t end, GetCooldown = function() return 0 end }
    cat.components.locomotor = { Stop = noop, GoToPoint = noop, GoToEntity = noop, RemoveExternalSpeedMultiplier = noop, SetExternalSpeedMultiplier = noop }
    cat.components.follower = { leader = nil, GetLeader = function(self) return self.leader end, StopFollowing = noop }
    cat.components.sleeper = { IsAsleep = no, WakeUp = noop }
    cat.sg = { currentstate = { name = "idle" }, HasStateTag = no, GoToState = noop }
    cat.GetPosition = function(self) return Vector3(self.x or 0, 0, self.z or 0) end
    cat.IsNear = function(self, other, dist)
        local dx, dz = (self.x or 0) - (other.x or 0), (self.z or 0) - (other.z or 0)
        return dx * dx + dz * dz <= dist * dist
    end
    cat.IsInLimbo = no
    cat._yuna_bond = { owner = owner.userid, level = 4, collar = { order = "free", hunt = false, mode = "support" }, players = { [owner.userid] = { trust = 95 } } }

    local hairball_node = { name = "Sequence", children = { { name = "hairball", fn = yes } } }
    local chase_node = { name = "ChaseAndAttack" }
    local follow_node = { name = "Follow", target_dist = 6, max_dist = 25 }
    local root = { children = { { name = "Panic1" }, { name = "Panic2" }, { name = "Panic3" }, hairball_node, chase_node, follow_node } }
    Companion.ConfigureBrain({ inst = cat, bt = { root = root } })

    -- ChaseAndAttack must sit before hairball.
    local ci, hi
    for i, n in ipairs(root.children) do
        if n == chase_node then ci = i elseif n == hairball_node then hi = i end
    end
    assert(ci and hi and ci < hi, "ChaseAndAttack must precede hairball node")
    assert(hairball_node.children[1].fn() == true, "hairball allowed when idle")
    cat.components.combat.target = entity("catcoon")
    assert(hairball_node.children[1].fn() == false, "hairball blocked with combat target")
    cat.components.combat.target = nil
    cat._yuna_duel_target = entity("catcoon")
    assert(hairball_node.children[1].fn() == false, "hairball blocked with duel target")
    cat._yuna_duel_target = nil
    cat._yuna_travel = { kind = "rescue" }
    assert(hairball_node.children[1].fn() == false, "hairball blocked during travel")
    cat._yuna_travel = nil
    cat._yuna_bond.retreating = true
    assert(hairball_node.children[1].fn() == false, "hairball blocked while retreating")
    cat._yuna_bond.retreating = nil

    -- Rescue travel must NOT cancel when wild catcoon briefly drops target while Yuna is fighting it.
    local wild = entity("catcoon")
    wild.x, wild.z = 21, 0
    wild.components.health = { currenthealth = 80, maxhealth = 150, IsDead = no }
    wild.components.combat = { target = nil, defaultdamage = 25, min_attack_period = 2.0, hitrange = 2, attackrange = 2, GetCooldown = function() return 0 end }
    wild.GetPosition = function(self) return Vector3(self.x or 0, 0, self.z or 0) end
    wild.IsNear = cat.IsNear
    wild.sg = { HasStateTag = no }
    owner._yuna_active_fight = { target = wild, time = sim_now }
    cat._yuna_travel = { kind = "rescue", owner = owner, target = wild }
    local travel_node
    for _, n in ipairs(root.children) do
        if n.name == "Walk to the owner or shelter" then travel_node = n; break end
    end
    assert(travel_node ~= nil)
    local step_fn = travel_node.child and travel_node.child.fn
    assert(step_fn ~= nil)
    step_fn()
    assert(cat._yuna_travel ~= nil and cat._yuna_travel.kind == "rescue",
        "rescue travel must persist while Yuna is actively fighting target even if mob dropped target")

    WhileNode, RunAway, FaceEntity, ActionNode, Wander = old_while, old_run, old_face, old_action, old_wander
    GetTime, TheWorld._yuna_companions, Ents = old_time, old_companions, old_ents
end)()
print("OK: Catcoon rescue brain priority (ChaseAndAttack before hairball) and OwnerFighting rescue guard")

;(function()
    local old_time, old_companions, old_ents, old_sim, old_all, old_spawn = GetTime, TheWorld._yuna_companions, Ents, TheSim, AllPlayers, SpawnPrefab
    local old_cave = TheWorld.HasTag
    local old_find_entities = TheSim and TheSim.FindEntities
    local sim_now = 2400
    GetTime = function() return sim_now end
    TheWorld.HasTag = function(_, tag) return tag == "cave" and false or (old_cave and old_cave(TheWorld, tag) or false) end

    local Companion = require("yuna_catcoon_companion")
    local Progress = require("yuna_catcoon_progress")

    local nearby = {}
    local function dist_ok(a, b, dist)
        local dx, dz = (a.x or 0) - (b.x or 0), (a.z or 0) - (b.z or 0)
        return dx * dx + dz * dz <= dist * dist
    end
    TheSim = TheSim or {}
    TheSim.FindEntities = function(_, x, _, z, r)
        local out = {}
        for _, m in ipairs(nearby) do
            local dx, dz = (m.x or 0) - x, (m.z or 0) - z
            if m:IsValid() and dx * dx + dz * dz <= r * r then table.insert(out, m) end
        end
        return out
    end

    local function mk_mob(prefab, hp, maxhp, dmg, x, z)
        local m = entity(prefab)
        m:AddTag("monster")
        m:AddTag(prefab)
        m.x, m.z = x or 2, z or 0
        m.components.health = { currenthealth = hp, maxhealth = maxhp, IsDead = function(self) return self.currenthealth <= 0 end }
        m.components.combat = {
            target = nil, defaultdamage = dmg, min_attack_period = 2.0, hitrange = 2.5, attackrange = 2.5,
            playerdamagepercent = 1, GetCooldown = function() return 0.5 end,
            CanTarget = yes, DropTarget = function(self) self.target = nil end,
            SetTarget = function(self, t) self.target = t end,
        }
        m.GetPosition = function(self) return Vector3(self.x or 0, 0, self.z or 0) end
        m.IsNear = dist_ok
        m.sg = { currentstate = { name = "idle" }, HasStateTag = no }
        return m
    end

    local owner = entity("yuna")
    owner.userid = "KU_LOWHP_FIX"
    owner.x, owner.z = 0, 0
    owner.components.health = { currenthealth = 1, maxhealth = 150, IsDead = no }
    owner.components.inventory = { equipslots = {} }
    owner.components.leader = { AddFollower = noop }
    owner.components.talker = { Say = noop }
    owner.GetPosition = function(self) return Vector3(self.x or 0, 0, self.z or 0) end
    owner.IsNear = dist_ok
    local periodic_tasks = {}
    owner.DoPeriodicTask = function(_, interval, fn)
        local t = { interval = interval, fn = fn, Cancel = noop }
        table.insert(periodic_tasks, t)
        return t
    end
    owner.SpawnPrefab = noop
    SpawnPrefab = function(p)
        local e = entity(p)
        e.Network = { SetClassifiedTarget = noop }
        e.TrackEntity = noop
        return e
    end

    local den = entity("catcoonden")
    den.x, den.z = 8, 0
    den.GetPosition = function(self) return Vector3(self.x or 0, 0, self.z or 0) end
    den.IsNear = dist_ok

    local cat = entity("catcoon")
    cat.x, cat.z = 1.5, 0
    cat.components.health = {
        currenthealth = 215, maxhealth = 215,
        IsDead = function(self) return self.currenthealth <= 0 end,
        IsHurt = function(self) return self.currenthealth < self.maxhealth end,
        SetMaxHealth = function(self, v) self.maxhealth = v end,
        SetCurrentHealth = function(self, v) self.currenthealth = v end,
    }
    cat.components.combat = {
        target = nil, defaultdamage = 28, min_attack_period = 1.9, attackrange = 2, hitrange = 2,
        CanTarget = yes, DropTarget = function(self) self.target = nil end,
        SetTarget = function(self, t) self.target = t end, GetCooldown = function() return 0 end,
        CalcDamage = function(self) return self.defaultdamage end, DoAttack = noop,
    }
    cat.components.locomotor = {
        Stop = noop, GoToPoint = noop, GoToEntity = noop,
        GetWalkSpeed = function() return 4 end,
        RemoveExternalSpeedMultiplier = noop, SetExternalSpeedMultiplier = noop,
    }
    cat.components.follower = { leader = owner, SetLeader = function(self, l) self.leader = l end, GetLeader = function(self) return self.leader end, StopFollowing = function(self) self.leader = nil end }
    cat.components.sleeper = { IsAsleep = no, WakeUp = noop, SetSleepTest = noop }
    cat.components.homeseeker = { home = den }
    cat.sg = { currentstate = { name = "idle" }, HasStateTag = no, GoToState = function(sg, name) sg.currentstate = { name = name } end }
    cat.GetPosition = function(self) return Vector3(self.x or 0, 0, self.z or 0) end
    cat.IsNear = dist_ok
    cat.IsInLimbo = no
    cat.AddComponent = function(self, name)
        self.components[name] = self.components[name] or {}
        return self.components[name]
    end
    cat._yuna_bond = {
        owner = owner.userid, level = 4, xp = 0,
        collar = { order = "follow", hunt = false, mode = "support", name = "Kitty" },
        players = { [owner.userid] = { trust = 95, fed = 0 } },
    }
    Progress.Apply(cat)
    cat.components.health.currenthealth = cat.components.health.maxhealth
    Companion.Attach(cat)
    TheWorld._yuna_companions = { [owner.userid] = cat }
    AllPlayers = { owner }
    Ents = { [owner.GUID] = owner, [cat.GUID] = cat, [den.GUID] = den }

    Companion.Track(owner)
    local hound = mk_mob("hound", 60, 150, 20, 2, 0)
    hound.components.combat.target = owner
    nearby = { hound }

    -- 1a) Yuna at 1/150 HP + full-HP Kitty vs 1 wounded Hound: ReactToOwnerCombat engages.
    owner:PushEvent("attacked", { attacker = hound, damage = 0 })
    assert(cat._yuna_duel_target == hound and not cat._yuna_bond.retreating,
        "full-HP Kitty must defend 1-HP Yuna against 1 wounded Hound (ReactToOwnerCombat)")

    -- 1b) Reset and verify attacked event on Kitty also engages instead of fleeing.
    cat._yuna_duel_target, cat._yuna_duel_owner, cat._yuna_self_defense = nil, nil, nil
    cat.components.combat.target = nil
    cat._yuna_recent_hits = nil
    cat:PushEvent("attacked", { attacker = hound, damage = 20 })
    assert(cat._yuna_duel_target == hound and not cat._yuna_bond.retreating,
        "full-HP Kitty must stay and fight when hit near 1-HP Yuna vs 1 wounded Hound")

    -- 1c) Reset and verify RescueOwner triggers for 1-HP Yuna in free+hunt.
    cat._yuna_duel_target, cat._yuna_duel_owner, cat._yuna_self_defense = nil, nil, nil
    cat.components.combat.target = nil
    cat._yuna_bond.collar.order = "free"
    cat._yuna_bond.collar.hunt = true
    cat._yuna_bond.collar.mode = nil
    local rescue_tick = periodic_tasks[#periodic_tasks]
    assert(rescue_tick ~= nil)
    rescue_tick.fn(owner)
    assert(cat._yuna_duel_target == hound or (cat._yuna_travel and cat._yuna_travel.kind == "rescue"),
        "full-HP Kitty must rescue 1-HP Yuna against 1 wounded Hound")

    -- 1d) Hurt Kitty vs 3 Hounds with 1-HP Yuna still flees safely.
    cat._yuna_duel_target, cat._yuna_duel_owner, cat._yuna_travel = nil, nil, nil
    cat.components.combat.target = nil
    cat._yuna_recent_hits = nil
    cat.components.health.currenthealth = 50
    local h2 = mk_mob("hound", 150, 150, 20, 2.5, 1)
    local h3 = mk_mob("hound", 150, 150, 20, 2.5, -1)
    h2.components.combat.target = owner
    h3.components.combat.target = owner
    nearby = { hound, h2, h3 }
    cat:PushEvent("attacked", { attacker = hound, damage = 20 })
    assert(cat._yuna_bond.retreating == true and cat._yuna_duel_target == nil,
        "hurt Kitty vs 3 Hounds must still flee even with 1-HP Yuna")

    -- 2) SurfaceOrder("follow") switches peace -> support (even when already following nearby)
    --    and preserves hunt / support modes.
    cat._yuna_bond.retreating, cat._yuna_homebound, cat._yuna_travel = nil, nil, nil
    cat._yuna_evade_target, cat._yuna_evade_until = nil, nil
    cat.components.combat.target = nil
    cat.components.health.currenthealth = cat.components.health.maxhealth
    cat.components.follower.leader = owner
    cat._yuna_bond.collar.order = "follow"
    cat._yuna_bond.collar.hunt = false
    cat._yuna_bond.collar.mode = nil -- peace
    sim_now = sim_now + 1
    assert(Companion.SurfaceOrder(owner, "follow") == true, "calling peaceful nearby Catcoon must succeed")
    assert(cat._yuna_bond.collar.hunt == false and cat._yuna_bond.collar.mode == "support",
        "calling peaceful Catcoon must switch mode to support")

    sim_now = sim_now + 1
    cat._yuna_bond.collar.hunt = true
    cat._yuna_bond.collar.mode = nil
    assert(Companion.SurfaceOrder(owner, "follow") == true)
    assert(cat._yuna_bond.collar.hunt == true and cat._yuna_bond.collar.mode == nil,
        "calling hunt Catcoon must preserve hunt")

    sim_now = sim_now + 1
    cat._yuna_bond.collar.hunt = false
    cat._yuna_bond.collar.mode = "support"
    assert(Companion.SurfaceOrder(owner, "follow") == true)
    assert(cat._yuna_bond.collar.hunt == false and cat._yuna_bond.collar.mode == "support",
        "calling support Catcoon must preserve support")

    -- 3) GoingHome switches sent_home / retreated / free arrivals to free + hunt,
    --    while preserving follow + support on an ordinary non-retreat visit.
    cat._yuna_bond.collar.order = "home"
    cat._yuna_bond.collar.hunt = false
    cat._yuna_bond.collar.mode = "support"
    cat._yuna_bond.retreating = nil
    Companion.GoingHome(cat, cat._yuna_bond)
    assert(cat._yuna_bond.collar.order == "free" and cat._yuna_bond.collar.hunt == true and cat._yuna_bond.collar.mode == nil,
        "sent_home arrival must switch to free + hunt")

    cat._yuna_bond.collar.order = "follow"
    cat._yuna_bond.collar.hunt = false
    cat._yuna_bond.collar.mode = "support"
    cat._yuna_bond.retreating = true
    Companion.GoingHome(cat, cat._yuna_bond)
    assert(cat._yuna_bond.collar.order == "free" and cat._yuna_bond.collar.hunt == true and cat._yuna_bond.collar.mode == nil,
        "retreat arrival must switch to free + hunt")

    cat._yuna_bond.collar.order = "free"
    cat._yuna_bond.collar.hunt = false
    cat._yuna_bond.collar.mode = nil -- peace
    cat._yuna_bond.retreating = nil
    Companion.GoingHome(cat, cat._yuna_bond)
    assert(cat._yuna_bond.collar.order == "free" and cat._yuna_bond.collar.hunt == true and cat._yuna_bond.collar.mode == nil,
        "free arrival must switch to free + hunt")

    cat._yuna_bond.collar.order = "follow"
    cat._yuna_bond.collar.hunt = false
    cat._yuna_bond.collar.mode = "support"
    cat._yuna_bond.retreating = nil
    cat._yuna_settling_home = nil
    Companion.GoingHome(cat, cat._yuna_bond)
    assert(cat._yuna_bond.collar.order == "follow" and cat._yuna_bond.collar.hunt == false and cat._yuna_bond.collar.mode == "support",
        "ordinary follow visit must preserve follow + support")

    -- Stump RescueOwner still works after GoingHome switches to free + hunt.
    local old_release = Companion.ReleaseResident
    cat._yuna_bond.collar.order = "home"
    cat._yuna_bond.collar.hunt = false
    cat._yuna_bond.collar.mode = "support"
    Companion.GoingHome(cat, cat._yuna_bond)
    den._yuna_bond = cat._yuna_bond
    den._yuna_house = nil
    den._yuna_bond.heal_to_full = nil
    den._yuna_bond.shelter_until = nil
    den._yuna_bond.stored_hp = cat.components.health.maxhealth
    TheWorld._yuna_companions[owner.userid] = den
    local released = false
    Companion.ReleaseResident = function()
        released = true
        TheWorld._yuna_companions[owner.userid] = cat
        cat._yuna_duel_target, cat._yuna_travel = nil, nil
        cat.components.combat.target = nil
        return cat
    end
    nearby = { hound }
    rescue_tick.fn(owner)
    assert(released == true and (cat._yuna_duel_target == hound or (cat._yuna_travel and cat._yuna_travel.kind == "rescue")),
        "stump RescueOwner must still rescue 1-HP Yuna after GoingHome sets free + hunt")
    Companion.ReleaseResident = old_release

    if TheSim then TheSim.FindEntities = old_find_entities end
    TheWorld.HasTag = old_cave
    GetTime, TheWorld._yuna_companions, Ents, TheSim, AllPlayers, SpawnPrefab = old_time, old_companions, old_ents, old_sim, old_all, old_spawn
end)()
print("OK: low-HP Yuna solo rescue fallback, SurfaceOrder peace->support, and GoingHome free+hunt")

;(function()
    local old_time, old_companions, old_ents, old_cave = GetTime, TheWorld._yuna_companions, Ents, TheWorld.HasTag
    local sim_now = 3000
    GetTime = function() return sim_now end
    TheWorld.HasTag = function(_, tag) return tag == "cave" and false or (old_cave and old_cave(TheWorld, tag) or false) end

    local Companion = require("yuna_catcoon_companion")
    local Routine = require("yuna_catcoon_routine")

    local says = 0
    local owner = entity("yuna")
    owner.userid = "KU_FREE_15S"
    owner.x, owner.z = 0, 0
    owner.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no }
    owner.components.talker = { Say = function() says = says + 1 end }
    owner.GetPosition = function(self) return Vector3(self.x or 0, 0, self.z or 0) end
    owner.IsNear = function(self, other, d)
        local dx, dz = (self.x or 0) - (other.x or 0), (self.z or 0) - (other.z or 0)
        return dx * dx + dz * dz <= d * d
    end

    local den = entity("catcoonden")
    den.x, den.z = 12, 0
    den.GetPosition = owner.GetPosition
    den.IsNear = owner.IsNear

    local cat = entity("catcoon")
    cat.x, cat.z = 2, 0
    cat.components.health = {
        currenthealth = 215, maxhealth = 215,
        IsDead = no,
        IsHurt = function(self) return self.currenthealth < self.maxhealth end,
    }
    cat.components.combat = { target = nil, DropTarget = function(self) self.target = nil end, SetTarget = function(self, t) self.target = t end, CanTarget = yes }
    cat.components.locomotor = { Stop = noop, GoToPoint = noop, GoToEntity = noop, RemoveExternalSpeedMultiplier = noop, SetExternalSpeedMultiplier = noop }
    cat.components.follower = { leader = owner, GetLeader = function(self) return self.leader end, StopFollowing = function(self) self.leader = nil end }
    cat.components.sleeper = { IsAsleep = no, WakeUp = noop }
    cat.components.homeseeker = { home = den }
    cat.sg = { currentstate = { name = "idle" }, HasStateTag = no, HasAnyStateTag = no, GoToState = function(sg, s) sg.currentstate = { name = s } end }
    cat.GetPosition = owner.GetPosition
    cat.IsNear = owner.IsNear
    cat.IsInLimbo = no
    cat._yuna_bond = {
        owner = owner.userid, level = 4, xp = 0,
        collar = { order = "follow", hunt = false, mode = "support", name = "Kitty" },
        players = { [owner.userid] = { trust = 30, fed = 0 } },
    }
    TheWorld._yuna_companions = { [owner.userid] = cat }
    Ents = { [owner.GUID] = owner, [cat.GUID] = cat, [den.GUID] = den }

    -- 1) GoingHome retreating at full HP uses 15s shelter timer.
    cat._yuna_bond.retreating = true
    cat._yuna_bond.rest_until, cat._yuna_bond.shelter_until = nil, nil
    Companion.GoingHome(cat, cat._yuna_bond)
    assert(math.abs((cat._yuna_bond.shelter_until or 0) - (Routine.Now() + 15)) < 0.01, "full-HP retreat shelter must be 15s")
    assert(math.abs((Routine.Wait(cat._yuna_bond) or 0) - 15) < 0.01, "full-HP retreat Routine.Wait must be 15s")
    assert(not cat._yuna_bond.heal_to_full, "full-HP retreat must not set heal_to_full")

    -- 2) GoingHome retreating while hurt keeps heal_to_full and proportional recovery.
    cat.components.health.currenthealth = 100
    cat._yuna_bond.retreating = true
    cat._yuna_bond.rest_until, cat._yuna_bond.shelter_until = nil, nil
    Companion.GoingHome(cat, cat._yuna_bond)
    assert(cat._yuna_bond.heal_to_full == true, "hurt retreat must set heal_to_full")
    local expected_hurt = math.ceil(115 / 215 * TUNING.TOTAL_DAY_TIME)
    assert(math.abs((Routine.Wait(cat._yuna_bond) or 0) - expected_hurt) <= 1, "hurt retreat must keep proportional recovery")

    -- 3) SurfaceOrder("free") works at Trust 30, clears retreat/travel, stops following, and is silent when redundant.
    cat.components.health.currenthealth = 215
    cat._yuna_bond.collar.order = "follow"
    cat._yuna_bond.retreating = true
    cat._yuna_homebound = true
    cat._yuna_travel = { kind = "home", owner = owner }
    cat.components.follower.leader = owner
    owner._yuna_surface_order_at = nil
    says = 0
    assert(Companion.SurfaceOrder(owner, "free") == true, "SurfaceOrder free must work at low trust")
    assert(cat._yuna_bond.collar.order == "free", "order must become free")
    assert(cat.components.follower.leader == nil, "must stop following on free")
    assert(not cat._yuna_bond.retreating and not cat._yuna_homebound and not cat._yuna_travel, "must clear retreat/travel on free")
    assert(says == 1, "free must speak once")
    sim_now = sim_now + 1
    assert(Companion.SurfaceOrder(owner, "free") == true, "redundant free returns true")
    assert(says == 1, "redundant free must be silent")

    -- 4) SurfaceOrder("free") on a catcoonden sets order=free without releasing the resident.
    local old_release = Companion.ReleaseResident
    local released = false
    Companion.ReleaseResident = function() released = true; return cat end
    den._yuna_bond = {
        owner = owner.userid, level = 4, xp = 0,
        collar = { order = "follow", hunt = true, name = "Kitty", x = 5, z = 5 },
        players = { [owner.userid] = { trust = 30 } },
    }
    TheWorld._yuna_companions[owner.userid] = den
    sim_now = sim_now + 1
    says = 0
    assert(Companion.SurfaceOrder(owner, "free") == true)
    assert(released == false, "free on stump must not release resident")
    assert(den._yuna_bond.collar.order == "free" and den._yuna_bond.collar.x == nil and den._yuna_bond.collar.z == nil)
    assert(says == 1)
    Companion.ReleaseResident = old_release

    TheWorld.HasTag = old_cave
    GetTime, TheWorld._yuna_companions, Ents = old_time, old_companions, old_ents
end)()
print("OK: 15s full-HP retreat shelter timer and Free surface order button")

;(function()
    local old_time, old_input, old_sec, old_sim = GetTime, TheInput, CONTROL_SECONDARY, TheSim
    local old_badge = package.loaded["widgets/badge"]
    local old_text = package.loaded["widgets/text"]
    local old_uianim = package.loaded["widgets/uianim"]
    local old_image = package.loaded["widgets/image"]
    local old_drag = package.loaded["widgets/yuna_hud_drag"]
    local old_mana = package.loaded["widgets/yuna_mana_badge"]
    local old_stam = package.loaded["widgets/yuna_stamina_badge"]
    local old_catb = package.loaded["widgets/yuna_catcoon_health_badge"]
    local old_get_atlas = GetInventoryItemAtlas

    -- 1) HudDrag: RMB drag, clamping, persistence, ApplyDefault respect, double-RMB reset.
    local sim_now = 100
    GetTime = function() return sim_now end
    CONTROL_SECONDARY = 2
    local persisted = {}
    local screen_width, screen_height = 1280, 720
    TheSim = {
        GetPersistentString = function(_, k, cb) cb(persisted[k] ~= nil, persisted[k]) end,
        SetPersistentString = function(_, k, v) persisted[k] = v end,
        GetScreenSize = function() return screen_width, screen_height end,
    }
    local function vec(x, y) return { x = x, y = y, z = 0, Get = function(s) return s.x, s.y, s.z end } end
    local mx, my = 500, 300
    local move_cb, ctrl_cb
    TheInput = {
        GetScreenPosition = function() return vec(mx, my) end,
        AddMoveHandler = function(_, fn)
            move_cb = fn
            return { Remove = function() move_cb = nil end }
        end,
        AddControlHandler = function(_, ctrl, fn)
            assert(ctrl == CONTROL_SECONDARY)
            ctrl_cb = fn
            return { Remove = function() ctrl_cb = nil end }
        end,
    }
    package.loaded["widgets/yuna_hud_drag"] = nil
    local HudDrag = require("widgets/yuna_hud_drag")
    HudDrag._ResetCacheForTests()

    local w = widget()
    w.pos = { x = -116, y = -140 }
    w.SetPosition = function(self, x, y, z) self.pos = { x = x, y = y, z = z or 0 } end
    w.GetPosition = function(self) return vec(self.pos.x, self.pos.y) end
    w.GetWorldPosition = function(self) return vec(640 + self.pos.x, 360 + self.pos.y) end
    local btn = widget()
    HudDrag.ApplyDefault(w, -116, -140)
    HudDrag.Attach(w, "orders", { btn })
    assert(btn:OnControl(CONTROL_SECONDARY, true) == true, "RMB down on button must start drag")
    mx, my = 560, 270
    assert(move_cb ~= nil)
    move_cb(mx, my)
    assert(ctrl_cb ~= nil)
    ctrl_cb(false)
    assert(w._yuna_custom_pos ~= nil and w._yuna_custom_pos.x == -56 and w._yuna_custom_pos.y == -170,
        "drag must update _yuna_custom_pos")
    assert(persisted["yuna_hud_positions_v1"] == "orders=-56,-170",
        "drag release must persist position, got " .. tostring(persisted["yuna_hud_positions_v1"]))
    HudDrag.ApplyDefault(w, 10, 20)
    assert(w.pos.x == -56 and w.pos.y == -170, "ApplyDefault must not overwrite custom pos")
    assert(w._yuna_default_pos.x == 10 and w._yuna_default_pos.y == 20, "ApplyDefault must record new default")

    -- Double-RMB resets to _yuna_default_pos and clears persisted key.
    sim_now = sim_now + 1
    assert(w:OnControl(CONTROL_SECONDARY, true) == true)
    ctrl_cb(false)
    sim_now = sim_now + 0.1
    assert(w:OnControl(CONTROL_SECONDARY, true) == true)
    assert(w._yuna_custom_pos == nil and w.pos.x == 10 and w.pos.y == 20, "double-RMB must reset to default pos")
    assert(persisted["yuna_hud_positions_v1"] == "", "double-RMB must remove key from persisted string")

    -- Scaled screen (1.5x proportional DPI/resolution): mouse (+150, -90) -> local (+100, -60).
    local ws = widget()
    ws.pos = { x = 0, y = 0 }
    ws.SetPosition = function(self, x, y, z) self.pos = { x = x, y = y, z = z or 0 } end
    ws.GetPosition = function(self) return vec(self.pos.x, self.pos.y) end
    ws.GetWorldPosition = function(self) return vec(640 + self.pos.x * 1.5, 360 + self.pos.y * 1.5) end
    HudDrag.ApplyDefault(ws, 0, 0)
    HudDrag.Attach(ws, "orders_scaled")
    mx, my = 400, 400
    assert(ws:OnControl(CONTROL_SECONDARY, true) == true)
    mx, my = 550, 310
    move_cb(mx, my)
    ctrl_cb(false)
    assert(ws._yuna_custom_pos ~= nil and ws._yuna_custom_pos.x == 100 and ws._yuna_custom_pos.y == -60,
        "1.5x scaled drag must track cursor 1:1, got " .. tostring(ws._yuna_custom_pos and ws._yuna_custom_pos.x) .. "," .. tostring(ws._yuna_custom_pos and ws._yuna_custom_pos.y))

    -- Saved orders must fit as a group after loading and after changing the viewport.
    HudDrag._ResetCacheForTests()
    local saved_orders = "orders=500,-200"
    local old_frontend = TheFrontEnd
    local hud_scale = 1
    TheFrontEnd = { GetHUDScale = function() return hud_scale end }
    persisted["yuna_hud_positions_v1"] = saved_orders
    local restored = widget()
    restored.shown = true
    restored.SetPosition = w.SetPosition
    restored.GetPosition = w.GetPosition
    restored.GetWorldPosition = function(self)
        return vec(screen_width / 2 + self.pos.x * hud_scale, screen_height / 2 + self.pos.y * hud_scale)
    end
    HudDrag.ApplyDefault(restored, 0, 0)
    HudDrag.Attach(restored, "orders")
    assert(restored.pos.x == 500 and restored.pos.y == -200)
    screen_width, screen_height = 640, 360
    restored:OnUpdate(0.1)
    assert(restored:GetWorldPosition().x <= screen_width - 119)
    assert(restored:GetWorldPosition().y >= 17)
    assert(persisted["yuna_hud_positions_v1"] == saved_orders)
    local reopened = widget()
    reopened.SetPosition = w.SetPosition
    reopened.GetPosition = w.GetPosition
    reopened.GetWorldPosition = restored.GetWorldPosition
    HudDrag.ApplyDefault(reopened, 0, 0)
    HudDrag.Attach(reopened, "orders")
    assert(reopened.pos.x == restored.pos.x and reopened.pos.y == restored.pos.y)
    screen_width, screen_height = 1280, 720
    restored:OnUpdate(0.1)
    assert(restored.pos.x == 500 and restored.pos.y == -200)
    hud_scale = 1.5
    restored:OnUpdate(0.1)
    assert(restored:GetWorldPosition().x + 119 * hud_scale <= screen_width)
    assert(persisted["yuna_hud_positions_v1"] == saved_orders)
    hud_scale = 1
    restored:OnUpdate(0.1)
    assert(restored.pos.x == 500 and restored.pos.y == -200)
    TheFrontEnd = old_frontend

    GetTime, TheInput, CONTROL_SECONDARY, TheSim = old_time, old_input, old_sec, old_sim
    package.loaded["widgets/yuna_hud_drag"] = old_drag
end)()
print("OK: RMB HudDrag persistence, double-RMB reset, and 1.5x proportional DPI scaling")

;(function()
    local old_time, old_companions, old_ents, old_cave = GetTime, TheWorld._yuna_companions, Ents, TheWorld.HasTag
    local old_while, old_run, old_face, old_action, old_wander = WhileNode, RunAway, FaceEntity, ActionNode, Wander
    WhileNode = function(cond, name, child) return { cond = cond, name = name, child = child } end
    RunAway = function() return {} end
    FaceEntity = function() return {} end
    ActionNode = function(fn) return { fn = fn } end
    Wander = function() return {} end
    local sim_now = 4000
    GetTime = function() return sim_now end
    TheWorld.HasTag = function(_, tag) return tag == "cave" and false or (old_cave and old_cave(TheWorld, tag) or false) end

    local Bond = require("yuna_catcoon_bond")
    local Companion = require("yuna_catcoon_companion")
    local L = require("yuna_strings")

    -- 1) Wake action replaces Pet Catcoon when sleeping (even without yuna_pettable).
    local y = entity("yuna")
    y.userid = "KU_WAKE_ROAM"
    y.x, y.z = 0, 0
    y.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no }
    y.components.talker = { Say = noop }
    y.GetPosition = function(self) return { x = self.x or 0, y = 0, z = self.z or 0, DistSq = function(a, b) local dx, dz = a.x - b.x, a.z - b.z; return dx * dx + dz * dz end } end
    y.IsNear = function(self, other, d)
        local dx, dz = (self.x or 0) - (other.x or 0), (self.z or 0) - (other.z or 0)
        return dx * dx + dz * dz <= d * d
    end

    local woke = 0
    local cat = entity("catcoon")
    cat.x, cat.z = 1, 0
    cat:AddTag("sleeping")
    cat:AddTag("yuna_collared")
    cat.components.health = { currenthealth = 215, maxhealth = 215, IsDead = no, IsHurt = no }
    cat.components.combat = { target = nil, lastattacker = nil, GetLastAttackedTime = function() return -100 end, DropTarget = function(self) self.target = nil end, SetTarget = function(self, t) self.target = t end, CanTarget = yes }
    cat.components.follower = { leader = nil, GetLeader = function(self) return self.leader end, StopFollowing = function(self) self.leader = nil end }
    cat.components.locomotor = { Clear = noop, Stop = noop, GoToPoint = noop, RemoveExternalSpeedMultiplier = noop, SetExternalSpeedMultiplier = noop }
    cat.components.sleeper = { sleeping = true, IsAsleep = function(self) return self.sleeping end, WakeUp = function(self) self.sleeping = false; woke = woke + 1 end }
    cat.sg = { currentstate = { name = "sleep" }, HasStateTag = function(_, t) return t == "sleeping" and cat.components.sleeper.sleeping end, HasAnyStateTag = function(_, ...) for _, t in ipairs({...}) do if t == "sleeping" and cat.components.sleeper.sleeping then return true end end return false end, GoToState = function(sg, s) sg.currentstate = { name = s } end }
    cat.GetPosition = y.GetPosition
    cat.IsNear = y.IsNear
    cat.IsInLimbo = no
    cat.ForceFacePoint = noop
    cat._yuna_bond = {
        owner = y.userid, level = 4, xp = 0,
        collar = { order = "follow", hunt = true, name = "Kitty" },
        players = { [y.userid] = { trust = 95, pet = 0 } },
    }

    local actions = {}
    Bond.Collect(cat, y, actions, false)
    assert(#actions == 1 and actions[1] == ACTIONS.YUNA_PET_CATCOON, "sleeping collared cat must expose wake action")
    assert(L.bond_wake ~= nil and L.bond_wake ~= "", "bond_wake string must exist")
    assert(Bond.Pet({ doer = y, target = cat }) == true, "Bond.Pet must wake sleeping cat")
    assert(woke == 1 and cat.components.sleeper.sleeping == false, "sleeping cat must wake up")
    assert(cat.sg.currentstate.name == "sleep", "wake must not trigger pet hiss/pawground animation")

    -- 2) SurfaceOrder("free") walks back toward home roaming area when > 20 units away.
    local den = entity("catcoonden")
    den.x, den.z = 40, 0
    den.GetPosition = y.GetPosition
    den.IsNear = y.IsNear
    cat.components.homeseeker = { home = den }
    local remembered = nil
    cat.components.knownlocations = { RememberLocation = function(_, name, pos) if name == "home" then remembered = pos end end }
    local root = { children = { { name = "Panic1" }, { name = "Panic2" }, { name = "Panic3" } } }
    Companion.ConfigureBrain({ inst = cat, bt = { root = root } })
    local travel_node
    for _, n in ipairs(root.children) do
        if n.name == "Walk to the owner or shelter" then travel_node = n; break end
    end
    assert(travel_node ~= nil)

    TheWorld._yuna_companions = { [y.userid] = cat }
    Ents = { [y.GUID] = y, [cat.GUID] = cat, [den.GUID] = den }

    -- Near home (<= 20u): no roam travel started.
    cat.x = 25
    cat._yuna_bond.collar.order = "follow"
    y._yuna_surface_order_at = nil
    assert(Companion.SurfaceOrder(y, "free") == true)
    assert(cat._yuna_travel == nil, "near home must not start roam travel")
    assert(remembered ~= nil, "free must refresh knownlocations home")

    -- Far from home (> 20u): starts roam travel and clears once within 14u.
    cat.x = 0
    cat._yuna_bond.collar.order = "follow"
    sim_now = sim_now + 1
    assert(Companion.SurfaceOrder(y, "free") == true)
    assert(cat._yuna_travel ~= nil and cat._yuna_travel.kind == "roam", "far from home must start roam travel")
    cat.x = 28 -- distance 12 <= 14
    travel_node.child.fn()
    assert(cat._yuna_travel == nil, "roam travel must clear once within 14u of home")

    WhileNode, RunAway, FaceEntity, ActionNode, Wander = old_while, old_run, old_face, old_action, old_wander
    TheWorld.HasTag = old_cave
    GetTime, TheWorld._yuna_companions, Ents = old_time, old_companions, old_ents
end)()
print("OK: Wake action replaces Pet while sleeping, and Free returns Catcoon to home roaming area")

;(function()
    local old_time, old_companions, old_ents, old_sim, old_all = GetTime, TheWorld._yuna_companions, Ents, TheSim, AllPlayers
    local sim_now = 5000
    GetTime = function() return sim_now end
    local Companion = require("yuna_catcoon_companion")
    local Progress = require("yuna_catcoon_progress")

    local nearby = {}
    local function dist_ok(a, b, d)
        local dx, dz = (a.x or 0) - (b.x or 0), (a.z or 0) - (b.z or 0)
        return dx * dx + dz * dz <= d * d
    end
    TheSim = {
        FindEntities = function(_, x, _, z, r, must, cant)
            local out = {}
            for _, m in ipairs(nearby) do
                local dx, dz = (m.x or 0) - x, (m.z or 0) - z
                if m:IsValid() and dx * dx + dz * dz <= r * r then
                    local ok = true
                    for _, t in ipairs(must or {}) do
                        if t ~= "_combat" and t ~= "_health" and not m:HasTag(t) then ok = false; break end
                    end
                    if ok then
                        for _, t in ipairs(cant or {}) do
                            if m:HasTag(t) then ok = false; break end
                        end
                    end
                    if ok then table.insert(out, m) end
                end
            end
            return out
        end,
    }

    local function mk_mob(prefab, tags, hp, maxhp, dmg, x, z)
        local m = entity(prefab)
        for _, t in ipairs(tags) do m:AddTag(t) end
        m.x, m.z = x or 5, z or 0
        m.components.health = { currenthealth = hp, maxhealth = maxhp, IsDead = function(s) return s.currenthealth <= 0 end }
        m.components.combat = { target = nil, defaultdamage = dmg, min_attack_period = 2.0, hitrange = 2.5, attackrange = 2.5, playerdamagepercent = 1, GetCooldown = function() return 0 end }
        m.GetPosition = function(s) return { x = s.x or 0, y = 0, z = s.z or 0 } end
        m.IsNear = dist_ok
        m.sg = { currentstate = { name = "idle" }, HasStateTag = no }
        return m
    end

    local owner = entity("yuna")
    owner.userid = "KU_PREEMPT"
    owner.x, owner.z = 0, 0
    owner.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no }
    owner.components.inventory = { equipslots = {} }
    owner.GetPosition = function(s) return { x = s.x or 0, y = 0, z = s.z or 0 } end
    owner.IsNear = dist_ok

    local den = entity("catcoonden")
    den.x, den.z = 18, 0
    den.GetPosition = owner.GetPosition
    den.IsNear = dist_ok

    local cat = entity("catcoon")
    cat.x, cat.z = 1, 0
    cat.components.health = { currenthealth = 215, maxhealth = 215, IsDead = no, IsHurt = no, SetMaxHealth = function(s, v) s.maxhealth = v end, SetCurrentHealth = function(s, v) s.currenthealth = v end }
    cat.components.combat = { target = nil, defaultdamage = 28, min_attack_period = 1.9, attackrange = 2, hitrange = 2, SetDefaultDamage = function(s, v) s.defaultdamage = v end, SetAttackPeriod = function(s, v) s.min_attack_period = v end, CanTarget = yes, DropTarget = function(s) s.target = nil end, SetTarget = function(s, t) s.target = t end, GetCooldown = function() return 0 end }
    cat.components.follower = { leader = owner, GetLeader = function(s) return s.leader end, StopFollowing = function(s) s.leader = nil end }
    cat.components.locomotor = { Stop = noop, RemoveExternalSpeedMultiplier = noop, SetExternalSpeedMultiplier = noop }
    cat.components.sleeper = { IsAsleep = no, WakeUp = noop }
    cat.components.homeseeker = { home = den }
    cat.sg = { currentstate = { name = "idle" }, HasStateTag = no, GoToState = noop }
    cat.GetPosition = owner.GetPosition
    cat.IsNear = dist_ok
    cat.IsInLimbo = no
    cat._yuna_bond = {
        owner = owner.userid, level = 12, xp = 0,
        collar = { order = "follow", hunt = false, mode = "support", name = "Kitty" },
        players = { [owner.userid] = { trust = 95 } },
    }
    Progress.Apply(cat)
    cat.components.health.currenthealth = cat.components.health.maxhealth
    AllPlayers = { owner }
    TheWorld._yuna_companions = { [owner.userid] = cat }
    Ents = { [owner.GUID] = owner, [cat.GUID] = cat, [den.GUID] = den }

    local function reset()
        cat._yuna_bond.retreating, cat._yuna_homebound, cat._yuna_evade_target, cat._yuna_evade_until = nil, nil, nil, nil
        cat._yuna_duel_target, cat._yuna_duel_owner, cat._yuna_travel = nil, nil, nil
        cat.components.combat.target = nil
        cat.components.health.currenthealth = cat.components.health.maxhealth
        cat._yuna_bond.collar.hunt, cat._yuna_bond.collar.mode = false, "support"
        owner.components.health.currenthealth = 150
        owner._yuna_active_fight = nil
    end

    -- 1) Full-HP Kitty near full Deerclops targeting it -> preemptive flee.
    reset()
    local deer = mk_mob("deerclops", { "epic", "hostile" }, 4000, 4000, 75, 6, 0)
    deer.components.combat.target = cat
    nearby = { deer }
    Companion._CheckPreemptiveDanger(cat)
    assert(cat._yuna_bond.retreating == true, "must preemptively flee full Deerclops")

    -- 2) Full-HP L12 Kitty near finishable Deerclops (150 HP) with Yuna fighting -> stays.
    reset()
    deer.components.health.currenthealth = 140
    deer.components.combat.target = owner
    owner._yuna_active_fight = { target = deer, time = sim_now }
    owner._yuna_support_hits = { [deer] = { { time = sim_now, damage = 40 } } }
    nearby = { deer }
    Companion._CheckPreemptiveDanger(cat)
    assert(not cat._yuna_bond.retreating, "must NOT flee finishable Deerclops while healthy Yuna fights")

    -- 3) 1-HP Kitty with Hound targeting it -> preemptive flee.
    reset()
    cat.components.health.currenthealth = 1
    local hound = mk_mob("hound", { "monster", "hound" }, 150, 150, 20, 5, 0)
    hound.components.combat.target = cat
    nearby = { hound }
    Companion._CheckPreemptiveDanger(cat)
    assert(cat._yuna_bond.retreating == true, "1-HP Kitty must preemptively flee targeting Hound")

    -- 4) Full-HP Kitty in Support with 1 Spider targeting it -> stays.
    reset()
    local spider = mk_mob("spider", { "monster", "spider" }, 100, 100, 20, 4, 0)
    spider.components.combat.target = cat
    nearby = { spider }
    Companion._CheckPreemptiveDanger(cat)
    assert(not cat._yuna_bond.retreating, "healthy Support Kitty must NOT flee 1 Spider")

    -- 5) Calm Bee Box bee -> ignored; angry Bee Box bee targeting Kitty -> preemptive flee.
    reset()
    local box = entity("beebox"); box:AddTag("beebox")
    local bee = mk_mob("bee", { "smallcreature", "bee" }, 50, 50, 10, 3, 0)
    bee.components.homeseeker = { home = box }
    bee.components.combat.target = nil
    nearby = { bee }
    Companion._CheckPreemptiveDanger(cat)
    assert(not cat._yuna_bond.retreating, "calm Bee Box bee must not trigger preemptive flee")

    reset()
    bee.components.combat.target = cat
    nearby = { bee }
    Companion._CheckPreemptiveDanger(cat)
    assert(cat._yuna_bond.retreating == true, "angry Bee Box bee targeting Kitty must trigger preemptive flee")

    -- 6) Peaceful Kitty with 1 Spider targeting it -> preemptive flee.
    reset()
    cat._yuna_bond.collar.hunt, cat._yuna_bond.collar.mode = false, nil
    nearby = { spider }
    Companion._CheckPreemptiveDanger(cat)
    assert(cat._yuna_bond.retreating == true, "Peaceful Kitty must preemptively flee targeting Spider")

    GetTime, TheWorld._yuna_companions, Ents, TheSim, AllPlayers = old_time, old_companions, old_ents, old_sim, old_all
end)()
print("OK: preemptive danger flee (Boss & low-HP hostile targeting, angry Bee Box flee, Peaceful)")

do
    local Bond = require("yuna_catcoon_bond")
    assert(Bond.SCHEMA == 2, "Bond.SCHEMA must be 2")

    local function mk_cat()
        local inst = entity("catcoon")
        inst.DoPeriodicTask = noop
        return inst
    end

    -- Legacy v1 bond without schema: migrates to 2, drops obsolete contentment fields, preserves other/unknown keys.
    local c1 = mk_cat()
    local legacy = {
        future_keep = "ok",
        players = {
            KU_SCHEMA_1 = { trust = 75, contentment = 80, contented_at = 10, extra = 7 },
        },
    }
    Bond.Restore(c1, legacy)
    assert(c1._yuna_bond.schema == 2, "legacy bond must migrate to schema 2")
    assert(c1._yuna_bond.players.KU_SCHEMA_1.contentment == nil, "obsolete contentment must be removed")
    assert(c1._yuna_bond.players.KU_SCHEMA_1.contented_at == nil, "obsolete contented_at must be removed")
    assert(c1._yuna_bond.players.KU_SCHEMA_1.trust == 75, "trust must be preserved")
    assert(c1._yuna_bond.players.KU_SCHEMA_1.extra == 7, "unknown record field must be preserved")
    assert(c1._yuna_bond.future_keep == "ok", "unknown bond field must be preserved")

    -- Future bond with higher schema version: must not downgrade schema or drop future fields.
    local c2 = mk_cat()
    local future = {
        schema = 99,
        future_field = 123,
        players = {
            KU_SCHEMA_2 = { trust = 90, contentment = 42 },
        },
    }
    Bond.Restore(c2, future)
    assert(c2._yuna_bond.schema == 99, "higher schema version must not be downgraded")
    assert(c2._yuna_bond.future_field == 123, "future bond field must be preserved")
    assert(c2._yuna_bond.players.KU_SCHEMA_2.contentment == 42, "higher schema record must not be stripped by v1->v2 migration")
end
print("OK: bond.schema v2 versioning, v1->v2 migration, and forward compatibility")

do
    local Companion = require("yuna_catcoon_companion")
    local Progress = require("yuna_catcoon_progress")
    local old_time, old_companions, old_ents, old_sim, old_all = GetTime, TheWorld._yuna_companions, Ents, TheSim, AllPlayers
    local sim_now = 500
    GetTime = function() return sim_now end

    local function dist_ok(a, b, r)
        local dx, dz = (a.x or 0) - (b.x or 0), (a.z or 0) - (b.z or 0)
        return dx * dx + dz * dz <= r * r
    end

    local owner = entity("yuna")
    owner.userid = "KU_BEARGER_MP"
    owner.x, owner.z = 0, 0
    owner.components.health = { currenthealth = 10, maxhealth = 150, IsDead = no }
    owner.components.inventory = { equipslots = {} }
    owner.components.talker = { Say = noop }
    owner.components.leader = { AddFollower = noop }
    owner.GetPosition = function(s) return { x = s.x or 0, y = 0, z = s.z or 0 } end
    owner.IsNear = dist_ok

    local friend = entity("wilson")
    friend.userid = "KU_FRIEND"
    friend.x, friend.z = 7, 0
    friend.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no }
    friend.GetPosition = owner.GetPosition
    friend.IsNear = dist_ok

    local cat = entity("catcoon")
    cat.x, cat.z = -3, 0
    cat.components.health = { currenthealth = 245, maxhealth = 245, IsDead = no, IsHurt = no, SetMaxHealth = function(s, v) s.maxhealth = v end, SetCurrentHealth = function(s, v) s.currenthealth = v end }
    cat.components.combat = { target = nil, defaultdamage = 34, min_attack_period = 1.9, attackrange = 2, hitrange = 2, SetDefaultDamage = function(s, v) s.defaultdamage = v end, SetAttackPeriod = function(s, v) s.min_attack_period = v end, CanTarget = yes, DropTarget = function(s) s.target = nil end, SetTarget = function(s, t) s.target = t end, GetCooldown = function() return 0 end }
    cat.components.follower = { leader = owner, GetLeader = function(s) return s.leader end, StopFollowing = function(s) s.leader = nil end, AddLoyaltyTime = noop }
    cat.components.locomotor = { Stop = noop, GoToPoint = noop, RemoveExternalSpeedMultiplier = noop, SetExternalSpeedMultiplier = noop }
    cat.components.sleeper = { IsAsleep = no, WakeUp = noop }
    cat.components.homeseeker = {}
    cat.sg = { currentstate = { name = "idle" }, HasStateTag = no, GoToState = noop }
    cat.GetPosition = owner.GetPosition
    cat.IsNear = dist_ok
    cat.IsInLimbo = no
    cat._yuna_bond = {
        owner = owner.userid, level = 10, xp = 0,
        collar = { order = "follow", hunt = false, mode = "support", name = "Kitty" },
        players = { [owner.userid] = { trust = 100 } },
    }
    Progress.Apply(cat)
    cat.components.health.currenthealth = cat.components.health.maxhealth

    local boss = entity("bearger")
    boss:AddTag("epic")
    boss:AddTag("hostile")
    boss.x, boss.z = 5, 0
    boss.components.health = { currenthealth = 50, maxhealth = 6000, IsDead = function(s) return s.currenthealth <= 0 end }
    boss.components.combat = { target = friend, defaultdamage = 175, min_attack_period = 3.0, hitrange = 6, attackrange = 6, playerdamagepercent = 0.5, GetCooldown = function() return 0 end }
    boss.GetPosition = owner.GetPosition
    boss.IsNear = dist_ok
    boss.sg = { currentstate = { name = "idle" }, HasStateTag = no }

    AllPlayers = { owner, friend }
    TheWorld._yuna_companions = { [owner.userid] = cat }
    Ents = { [owner.GUID] = owner, [friend.GUID] = friend, [cat.GUID] = cat, [boss.GUID] = boss }
    TheSim = { FindEntities = function() return {} end }
    owner._yuna_active_fight = { target = boss, time = sim_now }

    -- 1) Nearby Follow call: Bearger 50 HP targeting friend, Yuna 10 HP, healthy L10 Kitty (245 HP) -> engages.
    owner._yuna_surface_order_at = nil
    assert(Companion.SurfaceOrder(owner, "follow") == true, "nearby Follow call must succeed")
    assert(cat._yuna_duel_target == boss and cat.components.combat.target == boss,
        "healthy Kitty must engage 50-HP Bearger targeting friend even if Yuna has 10 HP")

    -- 2) Remote Follow call from Free (16u away): runs to Yuna and engages Bearger on arrival.
    cat._yuna_duel_target, cat._yuna_duel_owner, cat.components.combat.target = nil, nil, nil
    cat._yuna_bond.collar.order = "free"
    cat.x = -16
    owner._yuna_surface_order_at = nil
    assert(Companion.SurfaceOrder(owner, "follow") == true, "remote Follow call must start travel")
    assert(cat._yuna_travel ~= nil and cat._yuna_travel.kind == "follow", "must be in follow travel")
    cat.x = -3
    Companion._StepTravel(cat)
    assert(cat._yuna_duel_target == boss and cat.components.combat.target == boss,
        "Kitty arriving from Follow call must engage finishable Bearger targeting friend")

    -- 3) Same 50-HP Bearger targeting Yuna (10 HP, > cat_dmg 34) -> refused (Yuna cannot survive a hit).
    cat._yuna_duel_target, cat._yuna_duel_owner, cat.components.combat.target = nil, nil, nil
    cat._yuna_bond.collar.order = "follow"
    boss.components.combat.target = owner
    boss.components.health.currenthealth = 50
    owner._yuna_surface_order_at = nil
    Companion.SurfaceOrder(owner, "follow")
    assert(cat._yuna_duel_target == nil, "must NOT engage 50-HP Bearger targeting 10-HP Yuna")

    -- 4) Lethal blow window: 30-HP Bearger (<= cat_dmg 34) targeting Yuna (10 HP)
    --    blocked while boss swing is ready (cd=0), allowed while boss is on cooldown (cd=1.0).
    boss.components.health.currenthealth = 30
    owner._yuna_surface_order_at = nil
    Companion.SurfaceOrder(owner, "follow")
    assert(cat._yuna_duel_target == nil, "must NOT engage lethal 30-HP Bearger targeting 10-HP Yuna if boss swing is ready")

    boss.components.combat.GetCooldown = function() return 1.0 end
    owner._yuna_surface_order_at = nil
    Companion.SurfaceOrder(owner, "follow")
    assert(cat._yuna_duel_target == boss and cat.components.combat.target == boss,
        "must engage lethal-blow 30-HP Bearger on cooldown even when targeting 10-HP Yuna")
    boss.components.combat.GetCooldown = function() return 0 end

    -- 5) Injured Kitty (150 HP < 175 + safety_floor) vs 50-HP Bearger targeting friend -> still refused.
    cat._yuna_duel_target, cat._yuna_duel_owner, cat.components.combat.target = nil, nil, nil
    boss.components.combat.target = friend
    boss.components.health.currenthealth = 50
    cat.components.health.currenthealth = 150
    owner._yuna_surface_order_at = nil
    Companion.SurfaceOrder(owner, "follow")
    assert(cat._yuna_duel_target == nil, "injured Kitty must still refuse 50-HP Bearger")

    GetTime, TheWorld._yuna_companions, Ents, TheSim, AllPlayers = old_time, old_companions, old_ents, old_sim, old_all
end
print("OK: weakened boss finish via Follow (distracted target, lethal window, injured Catcoon & Yuna safety)")

do
    local Companion = require("yuna_catcoon_companion")
    local old_time, old_rain = GetTime, TheWorld.state.israining
    local sim_now = 1000
    GetTime = function() return sim_now end
    TheWorld.state.israining = false

    local cat = entity("catcoon")
    cat.entity = { SetCanSleep = noop }
    cat.components.named = { SetName = noop }
    cat.components.combat = { target = nil, defaultdamage = 25, min_attack_period = 2.0, SetDefaultDamage = noop, SetAttackPeriod = noop, SetTarget = noop, DropTarget = noop, CanTarget = yes }
    cat.components.health = { currenthealth = 200, maxhealth = 200, IsDead = no, IsHurt = no, SetMaxHealth = noop, SetCurrentHealth = noop }
    cat.components.follower = { leader = nil, GetLeader = function(s) return s.leader end, StopFollowing = noop }
    cat.components.locomotor = { Stop = noop, RemoveExternalSpeedMultiplier = noop, SetExternalSpeedMultiplier = noop }
    cat.components.sleeper = {
        sleeptestfn = function(inst) return GetTime() - (inst.last_wake_time or 0) >= (inst.nap_interval or 30) end,
        SetSleepTest = function(s, fn) s.sleeptestfn = fn end,
        IsAsleep = no,
        WakeUp = function() cat:PushEvent("onwakeup") end,
    }
    cat.components.sanityaura = {}
    cat.components.playerprox = { SetOnPlayerNear = noop }
    cat.sg = { currentstate = { name = "idle" }, HasStateTag = no, HasAnyStateTag = no }
    cat.last_wake_time = sim_now - 300
    cat.nap_interval = 60
    cat._yuna_bond = {
        owner = "KU_SLEEP", level = 1, xp = 0,
        collar = { order = "follow", hunt = false, mode = "support", name = "Kitty" },
        players = { KU_SLEEP = { trust = 100 } },
    }
    cat.DoPeriodicTask = noop
    cat.AddComponent = function(s, n) s.components[n] = s.components[n] or {}; return s.components[n] end
    cat.PickRandomGift = function() return "petals" end
    Companion.Attach(cat)

    -- 1) order == "follow" (even with leader == nil and expired nap timer) must NOT sleep.
    assert(cat.components.sleeper.sleeptestfn(cat) == false, "Follow order must block napping even without leader")

    -- 2) order == "free" during active travel must NOT sleep.
    cat._yuna_bond.collar.order = "free"
    cat._yuna_travel = { kind = "follow" }
    assert(cat.components.sleeper.sleeptestfn(cat) == false, "active travel must block napping even in Free")

    -- 3) Stay / Free with no travel and expired timer DO nap normally.
    cat._yuna_travel = nil
    assert(cat.components.sleeper.sleeptestfn(cat) == true, "Free with expired timer must nap")
    cat._yuna_bond.collar.order = "stay"
    assert(cat.components.sleeper.sleeptestfn(cat) == true, "Stay with expired timer must nap")

    -- 4) onwakeup resets last_wake_time and nap_interval so Catcoon stays awake after manual wakeup.
    cat:PushEvent("onwakeup")
    assert(cat.last_wake_time == sim_now, "onwakeup must reset last_wake_time")
    assert(cat.nap_interval >= 30 and cat.nap_interval <= 120, "onwakeup must refresh nap_interval")
    assert(cat.components.sleeper.sleeptestfn(cat) == false, "Catcoon must not nap immediately after wakeup")
    sim_now = sim_now + cat.nap_interval
    assert(cat.components.sleeper.sleeptestfn(cat) == true, "Catcoon may nap again after full nap_interval")

    GetTime, TheWorld.state.israining = old_time, old_rain
end
print("OK: Catcoon sleep blocked in Follow/travel and nap timer reset on wakeup")

do
    local Companion = require("yuna_catcoon_companion")
    local mults = {}
    local cat = entity("catcoon")
    cat.components.health = { currenthealth = 245, maxhealth = 245, IsDead = no }
    cat.components.combat = { target = entity("hound") }
    cat.components.locomotor = {
        SetExternalSpeedMultiplier = function(_, _, k, v) mults[k] = v end,
        RemoveExternalSpeedMultiplier = function(_, _, k) mults[k] = nil end,
    }
    cat._yuna_bond = { owner = "KU_COVER", level = 10, xp = 0, collar = { order = "follow", mode = "support" }, players = { KU_COVER = { trust = 100 } } }
    cat._yuna_cover = { expires = 999 }
    Companion.SyncRetreatSpeed(cat)
    assert(mults.yuna_catcoon_retreat == 2.0, "cover regrouping must grant 2x retreat speed")
    assert(mults.yuna_catcoon_combat == nil, "combat speed key must be cleared while covering")

    cat._yuna_cover = nil
    Companion.SyncRetreatSpeed(cat)
    assert(mults.yuna_catcoon_retreat == nil, "2x retreat speed must clear after cover ends")
    assert(mults.yuna_catcoon_combat ~= nil and mults.yuna_catcoon_combat > 1.0, "combat speed must restore after cover ends")
end
print("OK: cover regrouping grants 2x speed and restores combat speed when cleared")

do
    local Companion = require("yuna_catcoon_companion")
    local prev_long = TUNING.YUNA_CATCOON_LONG_FOLLOW
    local prev_has_tag = TheWorld.HasTag
    TUNING.YUNA_CATCOON_LONG_FOLLOW = true
    TheWorld.HasTag = function(_, tag) return tag ~= "cave" and prev_has_tag and prev_has_tag(_, tag) or false end
    local owner = entity("yuna")
    owner.userid = "KU_P3_HOME"
    owner.Transform = { GetWorldPosition = function() return 0, 0, 0 end }
    owner.IsNear = function() return true end
    owner.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no }
    owner._yuna_burrow = nil
    local home = entity("catcoonden")
    home.IsValid = yes
    home.HasAnyTag = no
    local cat = entity("catcoon")
    cat.GUID = 999123
    cat._yuna_bond = {
        owner = owner.userid, level = 5, xp = 0,
        players = { [owner.userid] = { trust = 90 } },
        collar = { order = "follow", mode = "support" },
    }
    cat.Transform = { GetWorldPosition = function() return 0, 0, 0 end }
    cat.IsNear = function() return true end
    cat.components.health = { currenthealth = 200, maxhealth = 200, IsDead = no }
    cat.components.homeseeker = { home = home }
    cat.components.follower = { StopFollowing = noop }
    cat.components.combat = { DropTarget = noop }
    cat.components.sleeper = { IsAsleep = no, WakeUp = noop }
    cat.components.locomotor = { Stop = noop, SetExternalSpeedMultiplier = noop, RemoveExternalSpeedMultiplier = noop }
    cat.sg = { currentstate = { name = "idle" }, GoToState = noop, HasStateTag = no }
    Ents[cat.GUID] = cat
    Companion.Command(owner, cat.GUID, "home")
    assert(cat._yuna_travel and cat._yuna_travel.kind == "home", "panel Go Home must start home travel when long follow is enabled")
    Ents[cat.GUID] = nil
    TUNING.YUNA_CATCOON_LONG_FOLLOW = prev_long
    TheWorld.HasTag = prev_has_tag
end
print("OK: panel Go Home starts home travel immediately when CATCOON_LONG_FOLLOW is enabled")

do
    local Companion = require("yuna_catcoon_companion")
    local prev_long = TUNING.YUNA_CATCOON_LONG_FOLLOW
    local prev_time = GetTime
    local prev_has_tag = TheWorld.HasTag
    local prev_map = TheWorld.Map
    local prev_pf = TheWorld.Pathfinder
    local prev_players = AllPlayers

    local sim_now = 100
    GetTime = function() return sim_now end
    local owner_land = false
    local owner_clear = false
    local vec_mt
    local function mkvec(x, y, z)
        return setmetatable({ x = x, y = y, z = z }, vec_mt)
    end
    vec_mt = {
        __index = {
            DistSq = function(a, b) return (a.x - b.x)^2 + (a.z - b.z)^2 end,
        },
    }
    TheWorld.HasTag = function(_, tag) return false end
    TheWorld.Map = {
        IsLandTileAtPoint = function() return owner_land end,
        IsPassableAtPoint = function() return owner_land end,
    }
    TheWorld.Pathfinder = {
        IsClear = function() return owner_clear end,
    }
    local owner = entity("yuna")
    owner.userid = "KU_AUTO_FOLLOW"
    owner.IsValid = yes
    owner.HasTag = no
    owner.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no }
    owner.GetPosition = function() return mkvec(30, 0, 0) end
    owner._yuna_burrow = nil
    AllPlayers = { owner }

    local cat = entity("catcoon")
    cat._yuna_bond = {
        owner = owner.userid, level = 8, xp = 0,
        players = { [owner.userid] = { trust = 95 } },
        collar = { order = "follow", mode = "support" },
    }
    cat.GetPosition = function() return mkvec(0, 0, 0) end
    cat.IsNear = function() return false end
    cat.components.health = { currenthealth = 200, maxhealth = 200, IsDead = no }
    cat.components.follower = { GetLeader = function() return owner end, StopFollowing = noop }
    cat.components.combat = { target = nil }
    cat.components.sleeper = { IsAsleep = no, WakeUp = noop }
    cat.components.locomotor = { Stop = noop, SetExternalSpeedMultiplier = noop, RemoveExternalSpeedMultiplier = noop }
    cat.sg = { currentstate = { name = "idle" }, GoToState = noop, HasStateTag = no }

    -- Disabled setting: never triggers.
    TUNING.YUNA_CATCOON_LONG_FOLLOW = false
    assert(Companion.MaybeAutoFollowTravel(cat) == false)
    assert(cat._yuna_travel == nil)

    -- Enabled, owner on water: never triggers.
    TUNING.YUNA_CATCOON_LONG_FOLLOW = true
    owner_land = false
    assert(Companion.MaybeAutoFollowTravel(cat) == false)
    assert(cat._yuna_travel == nil)

    -- Enabled, owner on dry land across water: waits 2.5s stall, then auto-starts Follow planning.
    owner_land = true
    assert(Companion.MaybeAutoFollowTravel(cat) == false) -- starts stall timer
    sim_now = 101.0
    assert(Companion.MaybeAutoFollowTravel(cat) == false) -- < 2.5s
    sim_now = 102.6
    assert(Companion.MaybeAutoFollowTravel(cat) == true)
    assert(cat._yuna_travel and cat._yuna_travel.kind == "follow" and cat._yuna_travel.auto == true)
    assert(cat._yuna_travel.follow_route and cat._yuna_travel.follow_route.plan == true)

    TUNING.YUNA_CATCOON_LONG_FOLLOW = prev_long
    GetTime = prev_time
    TheWorld.HasTag = prev_has_tag
    TheWorld.Map = prev_map
    TheWorld.Pathfinder = prev_pf
    AllPlayers = prev_players
end
print("OK: stalled normal Follow auto-switches to smart land routing after 2.5s")

do
    local Bond = require("yuna_catcoon_bond")
    local prev_cycles = TheWorld.state.cycles
    local prev_actions = ACTIONS
    local prev_collar_cb = Bond.OnCollarChanged
    Bond.OnCollarChanged = nil
    ACTIONS = { YUNA_PET_CATCOON = "YUNA_PET_CATCOON" }
    TheWorld.state.cycles = 50

    local modmain_src = assert(io.open("yuna_nekomimi/modmain.lua", "r")):read("*a")
    assert(modmain_src:find('ActionHandler(open_den, "domediumaction")', 1, true),
        "YUNA_OPEN_DEN must use domediumaction crafting animation")
    assert(not modmain_src:find('ActionHandler(open_den, "dig_start")', 1, true),
        "YUNA_OPEN_DEN must no longer use dig_start")

    local function make_actor(prefab, uid)
        local p = entity(prefab)
        p.userid = uid
        p.IsValid = yes
        p.HasAnyTag = no
        p.HasTag = no
        p._projection = nil
        p.Transform = { GetWorldPosition = function() return 1, 0, 0 end }
        return p
    end

    local owner = make_actor("yuna", "KU_OWNER_GP")
    local guest_wilson = make_actor("wilson", "KU_GUEST_W")
    local guest_yuna = make_actor("yuna", "KU_GUEST_Y")

    local cat = entity("catcoon")
    cat.prefab = "catcoon"
    cat.IsValid = yes
    cat.IsInLimbo = no
    cat.IsNear = yes
    cat:AddTag("yuna_collared")
    cat.ForceFacePoint = noop
    cat.Transform = { GetWorldPosition = function() return 0, 0, 0 end }
    local health_stub = {
        currenthealth = 200, maxhealth = 200, IsDead = no,
        SetMaxHealth = function(self, v) self.maxhealth = v end,
        SetCurrentHealth = function(self, v) self.currenthealth = v end,
    }
    cat.components.health = health_stub
    cat.components.combat = {
        target = nil, lastattacker = nil, DropTarget = noop,
        GetLastAttackedTime = function() return 0 end,
        SetDefaultDamage = noop, SetAttackPeriod = noop,
    }
    cat.components.locomotor = { Clear = noop }
    cat.components.sleeper = { IsAsleep = no, WakeUp = noop }
    cat.components.follower = { GetLeader = function() return nil end }
    cat.components.named = { SetName = noop }
    local last_sg
    cat.sg = {
        HasStateTag = no,
        HasAnyStateTag = no,
        GoToState = function(_, s) last_sg = s end,
    }
    cat.WatchWorldState = nil
    local owner_rec = { trust = 85, today = { day = 50, points = 4, pet = 1, seconds = 0 }, fed = 0 }
    local bond = {
        schema = 2,
        owner = owner.userid,
        collar = { order = "free", mode = "support" },
        players = { [owner.userid] = owner_rec },
        habits = { affectionate = 5 },
    }
    Bond.Restore(cat, bond)
    assert(cat:HasTag("yuna_guest_pettable"))

    -- Collect offers Pet to Wilson and guest Yuna while awake.
    local a1, a2 = {}, {}
    Bond.Collect(cat, guest_wilson, a1, false)
    Bond.Collect(cat, guest_yuna, a2, false)
    assert(#a1 == 1 and a1[1] == ACTIONS.YUNA_PET_CATCOON, "Wilson must see Pet on collared cat")
    assert(#a2 == 1 and a2[1] == ACTIONS.YUNA_PET_CATCOON, "guest Yuna must see Pet on collared cat")

    -- Sleeping: guests do NOT get Collect and cannot wake via Bond.Pet.
    cat:AddTag("sleeping")
    local as = {}
    Bond.Collect(cat, guest_wilson, as, false)
    Bond.Collect(cat, guest_yuna, as, false)
    assert(#as == 0, "sleeping collared cat must not offer Pet/Wake to guests")
    cat.components.sleeper.IsAsleep = yes
    assert(Bond.Pet({ doer = guest_wilson, target = cat }) == false)
    assert(Bond.Pet({ doer = guest_yuna, target = cat }) == false)
    cat:RemoveTag("sleeping")
    cat.components.sleeper.IsAsleep = no

    -- 3 guest pets allowed per day; owner Trust, daily pet/points, and habits untouched.
    assert(Bond.Pet({ doer = guest_wilson, target = cat }) == true and last_sg == "pawground")
    assert(Bond.Pet({ doer = guest_yuna, target = cat }) == true and last_sg == "pawground")
    owner_rec.trust = 30
    assert(Bond.Pet({ doer = guest_wilson, target = cat }) == true and last_sg == "hiss")
    assert(not cat:HasTag("yuna_guest_pettable"), "4th guest pet blocked by 3/day cap")
    assert(Bond.Pet({ doer = guest_yuna, target = cat }) == false)
    assert(owner_rec.trust == 30 and owner_rec.today.pet == 1 and owner_rec.today.points == 4
        and bond.habits.affectionate == 5, "guest pets must not alter owner Trust, counters, or habits")
    assert(cat:HasTag("yuna_pettable"), "owner yuna_pettable must remain unaffected by guest pet cap")

    -- Next day resets guest pet cap.
    TheWorld.state.cycles = 51
    cat.components.health = health_stub
    Bond.Restore(cat, bond)
    assert(cat:HasTag("yuna_guest_pettable"))

    -- Wild (uncollared) Catcoon is NOT pettable by non-Yuna guests.
    local wild = entity("catcoon")
    wild.prefab = "catcoon"
    wild.IsValid = yes
    wild.HasAnyTag = no
    local aw = {}
    Bond.Collect(wild, guest_wilson, aw, false)
    assert(#aw == 0, "non-Yuna must not pet wild Catcoons")

    TheWorld.state.cycles = prev_cycles
    Bond.OnCollarChanged = prev_collar_cb
    ACTIONS = prev_actions
end
print("OK: guest petting (3/day, awake-only, owner trust untouched) and domediumaction open_den")

do
    local Companion = require("yuna_catcoon_companion")
    local prev_long = TUNING.YUNA_CATCOON_LONG_FOLLOW
    local prev_sim = TheSim
    local prev_map = TheWorld.Map
    local prev_pf = TheWorld.Pathfinder
    local prev_tag = TheWorld.HasTag
    TheWorld.HasTag = function(_, tag) return tag ~= "cave" and prev_tag and prev_tag(_, tag) or false end
    TheWorld.Map = {
        IsPassableAtPoint = yes,
        IsLandTileAtPoint = yes,
    }
    TheWorld.Pathfinder = {
        IsClear = yes,
    }
    local vec_mt
    local function mkvec(x, y, z)
        return setmetatable({ x = x, y = y, z = z }, vec_mt)
    end
    vec_mt = {
        __index = {
            DistSq = function(a, b) return (a.x - b.x)^2 + (a.z - b.z)^2 end,
            Get = function(a) return a.x, a.y, a.z end,
        },
    }
    local prev_vec3 = Vector3
    Vector3 = mkvec
    local threat_pos = mkvec(6, 0, 0.5)
    local cat_pos = mkvec(0, 0, 0)
    local threat = entity("spider")
    threat.prefab = "spider"
    threat.IsValid = yes
    threat:AddTag("monster")
    threat:AddTag("hostile")
    threat:AddTag("_combat")
    threat.components.health = { IsDead = no }
    threat.components.combat = { target = nil }
    threat.GetPosition = function() return threat_pos end
    TheSim = {
        FindEntities = function() return { threat } end,
    }
    local cat = entity("catcoon")
    cat.prefab = "catcoon"
    cat.IsValid = yes
    cat.sg = { HasStateTag = no }
    cat._yuna_bond = { owner = "KU_SIDESTEP", collar = { order = "follow", mode = "support" } }
    cat.GetPosition = function() return cat_pos end
    cat.GetDistanceSqToPoint = function(_, p) return (cat_pos.x - p.x)^2 + (cat_pos.z - p.z)^2 end
    cat.IsNear = function(_, other, r) local op = other:GetPosition(); return (cat_pos.x - op.x)^2 + (cat_pos.z - op.z)^2 <= r * r end
    local moved_to = nil
    cat.components.locomotor = {
        pathcaps = {},
        allow_platform_hopping = true,
        SetAllowPlatformHopping = function(self, v) self.allow_platform_hopping = v end,
        GoToPoint = function(_, pt) moved_to = pt end,
        Stop = function() end,
    }
    local goal_pt = mkvec(12, 0, 0)

    -- OFF mode: zero enemy sidestep, moves straight to destination.
    TUNING.YUNA_CATCOON_LONG_FOLLOW = false
    cat._yuna_travel = { kind = "spawn", point = goal_pt }
    moved_to = nil
    Companion._StepTravel(cat)
    assert(moved_to and moved_to.x == 12 and moved_to.z == 0, "OFF mode must not invoke lateral enemy sidestep")

    -- ON mode: threat at (6, 0.5) blocks (0, 0) -> (12, 0), so sidestep moves toward -Z (away from threat).
    TUNING.YUNA_CATCOON_LONG_FOLLOW = true
    cat._yuna_travel = { kind = "spawn", point = goal_pt }
    moved_to = nil
    Companion._StepTravel(cat)
    assert(moved_to and moved_to.z < -2, "ON mode must sidestep laterally away from threat, got z=" .. tostring(moved_to and moved_to.z))

    -- Clear path (threat far away): moves straight to destination.
    threat_pos = mkvec(6, 0, 20)
    cat._yuna_travel = { kind = "spawn", point = goal_pt }
    moved_to = nil
    Companion._StepTravel(cat)
    assert(moved_to and moved_to.x == 12 and moved_to.z == 0, "clear segment must go straight to destination")

    Ents[threat.GUID] = nil
    Ents[cat.GUID] = nil
    TUNING.YUNA_CATCOON_LONG_FOLLOW = prev_long
    TheSim = prev_sim
    TheWorld.Map = prev_map
    TheWorld.Pathfinder = prev_pf
    TheWorld.HasTag = prev_tag
    Vector3 = prev_vec3
end
print("OK: lateral enemy sidestep active only when CATCOON_LONG_FOLLOW is enabled")

do
    local Companion = require("yuna_catcoon_companion")
    local prev_time, prev_find, prev_players, prev_ents = GetTime, FindEntity, AllPlayers, Ents
    local prev_while, prev_action, prev_face, prev_runaway, prev_wander = WhileNode, ActionNode, FaceEntity, RunAway, Wander
    local now = 500
    GetTime = function() return now end

    local cat = entity("catcoon")
    cat.prefab = "catcoon"
    cat.IsValid = yes
    cat.raining = true
    cat.components.inventory = { IsFull = yes }
    cat.components.health = { currenthealth = 75, maxhealth = 200, IsDead = no, GetPercent = function() return 75/200 end }
    cat.components.combat = {
        target = nil,
        defaultdamage = 25,
        CalcDamage = function() return 25 end,
        SetTarget = function(self, t) self.target = t end,
        DoAttack = noop,
        DropTarget = function(self) self.target = nil end,
        CanTarget = yes,
    }
    cat.components.sleeper = { IsAsleep = no, WakeUp = noop, SetSleepTest = noop }
    cat.components.follower = { GetLeader = noop, StopFollowing = noop }
    cat.components.named = { SetName = noop }
    cat.components.sanityaura = {}
    cat.AddComponent = noop
    cat.sg = { HasStateTag = no, HasAnyStateTag = no }
    local owner = entity("yuna")
    owner.userid = "KU_FOLLOW_CONFLICT"
    owner.prefab = "yuna"
    owner:AddTag("player")
    owner.IsValid = yes
    owner.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no }
    AllPlayers = { owner }
    Ents = { [owner.GUID] = owner, [cat.GUID] = cat }

    local cat_x, owner_x, prey_x = 0, 4, 6
    local function near_fn(ax, bx, r) return math.abs(ax - bx) <= r end
    cat.IsNear = function(_, other, r)
        local ox = other == owner and owner_x or prey_x
        return near_fn(cat_x, ox, r)
    end
    owner.IsNear = function(_, other, r)
        local ox = other == cat and cat_x or prey_x
        return near_fn(owner_x, ox, r)
    end

    -- 1. Native GoingHome (rain) and DepositInv (full inventory) blocked in follow/stay, allowed in wild/free.
    local rain_cond = { name = "GoingHome", fn = function() return cat.raining end }
    local inv_cond = { name = "DepositInv", fn = function() return cat.components.inventory:IsFull() end }
    local rain_node = { children = { rain_cond } }
    local inv_node = { children = { inv_cond } }
    local brain = { inst = cat, bt = { root = { children = { rain_node, inv_node } } } }
    WhileNode = function(fn, name, child) return { name = name, children = { { name = name, fn = fn }, child } } end
    ActionNode = function(fn) return { fn = fn } end
    FaceEntity = function() return {} end
    RunAway = function() return {} end
    Wander = function() return {} end
    Companion.ConfigureBrain(brain)

    cat._yuna_bond = nil
    assert(rain_cond.fn() == true and inv_cond.fn() == true, "wild catcoon keeps rain/deposit GoingHome")
    cat._yuna_bond = { owner = owner.userid, collar = { order = "follow", hunt = true } }
    assert(rain_cond.fn() == false and inv_cond.fn() == false, "follow blocks rain/deposit GoingHome")
    cat._yuna_bond.collar.order = "stay"
    assert(rain_cond.fn() == false and inv_cond.fn() == false, "stay blocks rain/deposit GoingHome")
    cat._yuna_bond.collar.order = "free"
    assert(rain_cond.fn() == true and inv_cond.fn() == true, "free allows rain/deposit GoingHome")

    -- 2. Follow + Hunt prey leash and post-drop cooldown.
    local prey = entity("rabbit")
    prey.prefab = "rabbit"
    prey.IsValid = yes
    prey:AddTag("prey")
    prey:AddTag("smallcreature")
    prey.components.health = { IsDead = no }
    prey.components.combat = { defaultdamage = 0 }
    prey.IsNear = function(_, other, r)
        local ox = other == owner and owner_x or cat_x
        return near_fn(prey_x, ox, r)
    end
    FindEntity = function(_, radius, fn)
        if near_fn(cat_x, prey_x, radius) and fn(prey) then return prey end
    end
    Companion.Attach(cat)
    cat._yuna_bond.collar.order = "follow"
    cat._yuna_bond.collar.hunt = true

    cat_x, owner_x, prey_x = 0, 4, 6
    assert(cat.components.combat.targetfn(cat) == prey, "Follow+Hunt hunts prey near owner")
    owner_x = 12
    assert(cat.components.combat.targetfn(cat) == nil, "Follow+Hunt skips hunting when owner is >10u away")
    owner_x, prey_x = 4, 15
    assert(cat.components.combat.targetfn(cat) == nil, "Follow+Hunt skips prey >10u from owner")
    owner_x, prey_x = 4, 6
    cat:PushEvent("droppedtarget", { target = prey })
    assert(cat.components.combat.targetfn(cat) == nil, "dropped live prey gets 4s cooldown")
    now = now + 4.1
    assert(cat.components.combat.targetfn(cat) == prey, "prey is huntable again after 4s cooldown")
    owner_x = 16
    assert(cat.components.combat.keeptargetfn(cat, prey) == false, "keeptargetfn drops prey when owner moves >14u away")
    assert((prey._yuna_hunt_skip_until or 0) > now, "keeptargetfn sets skip cooldown on dropped prey")

    -- Free + Hunt still hunts without nearby owner.
    cat._yuna_bond.collar.order = "free"
    now = now + 10
    owner_x = 50
    assert(cat.components.combat.targetfn(cat) == prey, "Free+Hunt hunts normally without nearby owner")

    GetTime, FindEntity, AllPlayers, Ents = prev_time, prev_find, prev_players, prev_ents
    WhileNode, ActionNode, FaceEntity, RunAway, Wander = prev_while, prev_action, prev_face, prev_runaway, prev_wander
end
print("OK: Follow blocks native GoingHome/DepositInv and prevents Follow+Hunt prey ping-pong")

do
    local Companion = require("yuna_catcoon_companion")
    local L = require("yuna_strings")
    local old_screen, old_tpl, old_text, old_colors, old_rpc, old_send, old_crpc, old_csend, old_front, old_time, old_ents, old_players =
        package.loaded["widgets/screen"], package.loaded["widgets/redux/templates"], package.loaded["widgets/text"],
        UICOLOURS, GetModRPC, SendModRPCToServer, GetClientModRPC, SendModRPCToClient, TheFrontEnd, GetTime, Ents, AllPlayers
    local now, pops, dispatched, synced = 200, 0, {}, {}
    GetTime = function() return now end
    local text_widgets, btn_widgets = {}, {}
    UICOLOURS = { WHITE = { 1, 1, 1, 1 } }
    package.loaded["widgets/screen"] = { _ctor = noop }
    package.loaded["widgets/text"] = function(_, _, s)
        local w = widget()
        w.text = s
        w.SetString = function(self, v) self.text = v end
        table.insert(text_widgets, w)
        return w
    end
    package.loaded["widgets/redux/templates"] = {
        BackgroundTint = function() return widget() end,
        ScreenRoot = function() return widget() end,
        CurlyWindow = function() return widget() end,
        StandardButton = function(cb, label)
            local b = widget()
            b.cb, b.text = cb, label
            b.SetText = function(self, v) self.text = v end
            btn_widgets[label] = b
            return b
        end,
        StandardSingleLineTextEntry = function()
            local f = widget()
            f.textbox = { SetTextLengthLimit = noop, SetString = noop, GetString = function() return "" end }
            return f
        end,
    }
    GetModRPC = function(_, a) return a end
    SendModRPCToServer = function(_, _, cmd) table.insert(dispatched, cmd) end
    GetClientModRPC = function(_, a) return a end
    SendModRPCToClient = function(rpc, uid, g, m, o) table.insert(synced, { rpc = rpc, uid = uid, guid = g, mode = m, order = o }) end
    TheFrontEnd = { PopScreen = function() pops = pops + 1 end }
    package.loaded["widgets/yuna_catcoon_panel"] = nil
    local Panel = require("widgets/yuna_catcoon_panel")
    local pnl = widget()
    Panel.ctor(pnl, 77, 90, 90, false, "none", "Kitty", "follow", false, 0, 9, 3, 10, 56, 200, 200, false)
    local mode_btn = btn_widgets[L.collar_support]
    local mode_label = text_widgets[3]
    assert(mode_btn and mode_label)
    mode_btn.cb()
    mode_btn.cb() -- spam click at dt=0 ignored by 0.2s debounce
    assert(#dispatched == 1 and dispatched[1] == "support", "client debounce must drop rapid duplicate click")
    assert(pops == 0 and mode_label.text:find(L.collar_support, 1, true) and mode_btn.text == L.collar_hunt)
    now = now + 0.25
    mode_btn.cb()
    assert(pops == 0 and mode_label.text:find(L.collar_hunt, 1, true) and mode_btn.text == L.collar_peace)
    now = now + 0.25
    mode_btn.cb()
    assert(pops == 0 and mode_label.text:find(L.collar_peace, 1, true) and mode_btn.text == L.collar_support)
    pnl:SyncState(99, "hunt", "stay") -- mismatched guid ignored
    assert(mode_label.text:find(L.collar_peace, 1, true))
    pnl:SyncState(77, "hunt", "free") -- authoritative resync updates mode and order
    assert(mode_label.text:find(L.collar_hunt, 1, true) and mode_label.text:find(L.collar_free, 1, true) and mode_btn.text == L.collar_peace)
    pnl._yuna_notify_close()
    assert(table.concat(dispatched, ",") == "support,hunt,peace,close", "unexpected dispatch: " .. table.concat(dispatched, ","))
    pnl = widget()
    Panel.ctor(pnl, 77, 90, 90, false, "none", "Kitty", "follow", false, 0, 9, 3, 10, 56, 200, 200, false)
    pnl:SyncState(77, "close")
    assert(pops == 1, "server close sync must pop panel")

    -- Server keeps _yuna_menu_wait alive, enforces 0.15s cooldown, and replies with menu_sync.
    local owner = entity("yuna")
    owner.userid = "KU_PANEL_KEEP"
    owner.prefab = "yuna"
    owner:AddTag("player")
    owner.IsValid = yes
    owner.IsNear = yes
    owner.components.health = { IsDead = no }
    local cat = entity("catcoon")
    cat.prefab = "catcoon"
    cat.GUID = 77
    cat.IsValid = yes
    cat.IsNear = yes
    cat._yuna_bond = { owner = owner.userid, collar = { order = "follow", hunt = false } }
    cat._yuna_menu_wait = { player = owner, until_time = now + 2 }
    cat.components.combat = { target = nil, DropTarget = noop }
    cat.components.health = { IsDead = no }
    Ents = { [owner.GUID] = owner, [cat.GUID] = cat }
    AllPlayers = { owner }
    now = now + 5
    Companion.Command(owner, cat.GUID, "support")
    assert(cat._yuna_menu_wait and cat._yuna_menu_wait.until_time > now, "stance toggle must refresh _yuna_menu_wait")
    assert(cat._yuna_bond.collar.mode == "support" and cat._yuna_bond.collar.hunt == false)
    assert(#synced == 1 and synced[1].rpc == "menu_sync" and synced[1].guid == 77 and synced[1].mode == "support" and synced[1].order == "follow")
    -- Rapid second command within 0.15s does not mutate stance and resyncs actual mode.
    now = now + 0.05
    Companion.Command(owner, cat.GUID, "hunt")
    assert(cat._yuna_bond.collar.mode == "support" and cat._yuna_bond.collar.hunt == false, "server cooldown must drop rapid toggle")
    assert(#synced == 2 and synced[2].mode == "support" and synced[2].order == "follow")
    -- Out of range / invalid CanUse sends close sync and clears _yuna_menu_wait immediately.
    now = now + 1.0
    cat._yuna_menu_wait = { player = owner, until_time = now + 5 }
    cat.IsNear = no
    Companion.Command(owner, cat.GUID, "hunt")
    assert(#synced == 3 and synced[3].mode == "close", "rejected stance command must send close sync")
    assert(cat._yuna_menu_wait == nil, "server-initiated close must clear _yuna_menu_wait")
    cat.IsNear = yes
    cat._yuna_menu_wait = { player = owner, until_time = now + 5 }
    Companion.Command(owner, cat.GUID, "close")
    assert(cat._yuna_menu_wait == nil, "close must clear _yuna_menu_wait")

    package.loaded["widgets/yuna_catcoon_panel"] = nil
    package.loaded["widgets/screen"], package.loaded["widgets/redux/templates"], package.loaded["widgets/text"], UICOLOURS =
        old_screen, old_tpl, old_text, old_colors
    GetModRPC, SendModRPCToServer, GetClientModRPC, SendModRPCToClient, TheFrontEnd, GetTime, Ents, AllPlayers =
        old_rpc, old_send, old_crpc, old_csend, old_front, old_time, old_ents, old_players
end
print("OK: collar panel stance anti-spam (client 0.2s / server 0.15s) and menu_sync resync/close")

do
    local Companion = require("yuna_catcoon_companion")
    local prev_time, prev_find, prev_players, prev_ents = GetTime, FindEntity, AllPlayers, Ents
    local prev_while, prev_action, prev_face, prev_runaway, prev_wander = WhileNode, ActionNode, FaceEntity, RunAway, Wander
    local now = 800
    GetTime = function() return now end

    local owner = entity("yuna")
    owner.userid = "KU_PROJ_HUNT"
    owner.prefab = "yuna"
    owner:AddTag("player")
    owner.IsValid = yes
    owner.components.health = { currenthealth = 150, maxhealth = 150, IsDead = no }

    local crow = entity("crow")
    crow.prefab = "crow"
    crow.IsValid = yes
    crow:AddTag("smallcreature")
    crow:AddTag("bird")
    crow:AddTag("yuna_possessed")
    crow.components.health = { IsDead = no }
    crow.components.combat = { defaultdamage = 0 }
    owner._projection = { animal = crow } -- Bond.IsYuna(owner) is now false

    local cat = entity("catcoon")
    cat.prefab = "catcoon"
    cat.IsValid = yes
    cat.AddComponent = noop
    cat.components.sanityaura = {}
    cat.components.health = { currenthealth = 200, maxhealth = 200, IsDead = no }
    cat.components.combat = {
        target = nil, defaultdamage = 25,
        CalcDamage = function() return 25 end,
        SetTarget = function(self, t) self.target = t end,
        DoAttack = noop, DropTarget = function(self) self.target = nil end,
        CanTarget = yes,
    }
    cat.components.sleeper = { IsAsleep = no, WakeUp = noop, SetSleepTest = noop }
    cat.components.follower = { GetLeader = noop, StopFollowing = noop }
    cat.components.named = { SetName = noop }
    local inv_full = true
    cat.components.inventory = { IsFull = function() return inv_full end }
    cat.sg = { HasStateTag = no, HasAnyStateTag = no }
    cat._yuna_bond = { owner = owner.userid, collar = { order = "follow", hunt = true } }
    AllPlayers = { owner }
    Ents = { [owner.GUID] = owner, [cat.GUID] = cat, [crow.GUID] = crow }

    local owner_near = true
    local crow_near = true
    cat.IsNear = function(_, other, _)
        if other == owner then return owner_near end
        if other == crow then return crow_near end
        return false
    end
    crow.IsNear = function(_, other, _)
        if other == owner then return owner_near end
        if other == cat then return crow_near end
        return false
    end
    FindEntity = function(_, _, fn)
        if fn(crow) then return crow end
    end

    -- 1. Follow + Hunt still targets Yuna's possessed crow while owner._projection ~= nil.
    Companion.Attach(cat)
    assert(cat.components.combat.targetfn(cat) == crow, "Follow+Hunt must still target possessed crow during projection")
    assert(cat.components.combat.keeptargetfn(cat, crow) ~= false, "Follow+Hunt must keep targeting possessed crow during projection")
    -- If owner body is far, still tracks possessed crow if Catcoon is near the host.
    owner_near = false
    assert(cat.components.combat.targetfn(cat) == crow, "Follow+Hunt must track near possessed host even when owner body is far")
    -- If both owner body and host are far, keeptargetfn drops the prey and droppedtarget keeps the 5s skip cooldown.
    crow_near = false
    crow._yuna_hunt_skip_until = nil
    assert(cat.components.combat.keeptargetfn(cat, crow) == false, "keeptargetfn must drop prey when both body and host are >14u away")
    assert(crow._yuna_hunt_skip_until == now + 5, "keeptargetfn must set 5s skip cooldown")
    cat:PushEvent("droppedtarget", { target = crow })
    assert(crow._yuna_hunt_skip_until == now + 5, "droppedtarget must preserve the longer 5s leash cooldown")
    -- If owner dies/ghosts/disconnects in Follow+Hunt, keeptargetfn drops prey.
    owner_near = true
    crow_near = true
    crow._yuna_hunt_skip_until = nil
    assert(cat.components.combat.keeptargetfn(cat, crow) ~= false, "alive near owner keeps prey")
    owner:AddTag("dead")
    assert(cat.components.combat.keeptargetfn(cat, crow) == false, "dead owner must drop prey in Follow+Hunt")
    assert(crow._yuna_hunt_skip_until == now + 5)
    owner:RemoveTag("dead")
    owner:AddTag("playerghost")
    crow._yuna_hunt_skip_until = nil
    assert(cat.components.combat.keeptargetfn(cat, crow) == false, "ghost owner must drop prey in Follow+Hunt")
    owner:RemoveTag("playerghost")
    AllPlayers = {}
    crow._yuna_hunt_skip_until = nil
    assert(cat.components.combat.keeptargetfn(cat, crow) == false, "offline owner must drop prey in Follow+Hunt")
    AllPlayers = { owner }

    -- 2. PlayAction paused in Follow/Stay when inventory is full; active in Free and for wild Catcoons.
    local fake_action = { target = entity("twigs") }
    local play_node = { name = "play", getactionfn = function() return fake_action end }
    local brain = { inst = cat, bt = { root = { children = { play_node } } } }
    WhileNode = function(fn, name, child) return { name = name, children = { { name = name, fn = fn }, child } } end
    ActionNode = function(fn) return { fn = fn } end
    FaceEntity = function() return {} end
    RunAway = function() return {} end
    Wander = function() return {} end
    Companion.ConfigureBrain(brain)

    inv_full = true
    cat._yuna_bond.collar.order = "follow"
    assert(play_node.getactionfn(cat) == nil, "full inventory in Follow must suppress PlayAction")
    cat._yuna_bond.collar.order = "stay"
    assert(play_node.getactionfn(cat) == nil, "full inventory in Stay must suppress PlayAction")
    inv_full = false
    cat._yuna_bond.collar.order = "follow"
    assert(play_node.getactionfn(cat) == fake_action, "non-full inventory in Follow keeps PlayAction")
    inv_full = true
    cat._yuna_bond.collar.order = "free"
    assert(play_node.getactionfn(cat) == fake_action, "full inventory in Free keeps PlayAction")
    cat._yuna_bond = nil
    assert(play_node.getactionfn(cat) == fake_action, "wild Catcoon keeps PlayAction")

    -- 3. AvoidEnemyOnRoute in strict mode must reject lateral dodge violating DrySegment coastal margin.
    local FollowRoute = require("yuna_catcoon_follow_route")
    local prev_long = TUNING.YUNA_CATCOON_LONG_FOLLOW
    local prev_dry, prev_step = FollowRoute.DrySegment, FollowRoute.Step
    local prev_map, prev_pf, prev_sim, prev_vec3 = TheWorld.Map, TheWorld.Pathfinder, TheSim, Vector3
    TUNING.YUNA_CATCOON_LONG_FOLLOW = true
    local function vec3(x, y, z)
        local v = { x = x, y = y, z = z }
        v.Get = function(s) return s.x, s.y, s.z end
        v.DistSq = function(a, b) return (a.x - b.x)^2 + (a.z - b.z)^2 end
        return v
    end
    Vector3 = vec3
    local moved_to
    local rcat = entity("catcoon")
    rcat.prefab = "catcoon"
    rcat.IsValid = yes
    rcat.sg = { HasStateTag = no }
    rcat.GetPosition = function() return vec3(0, 0, 0) end
    rcat.GetDistanceSqToPoint = function(_, p) return p.x * p.x + p.z * p.z end
    rcat.IsNear = yes
    rcat.components.locomotor = {
        pathcaps = { allowocean = false, ignorecreep = true },
        allow_platform_hopping = true,
        SetAllowPlatformHopping = function(self, v) self.allow_platform_hopping = v end,
        GoToPoint = function(_, p) moved_to = p end,
        Stop = noop,
    }
    rcat._yuna_travel = { kind = "spawn", point = vec3(10, 0, 0) }
    local threat = entity("spider")
    threat.IsValid = yes
    threat:AddTag("hostile")
    threat.components.health = { IsDead = no }
    threat.components.combat = { target = rcat }
    threat.GetPosition = function() return vec3(4, 0, 0.2) end
    TheSim = { FindEntities = function() return { threat } end }
    TheWorld.Map = {
        IsPassableAtPoint = yes,
        IsLandTileAtPoint = yes, -- endpoint is land tile; DrySegment rejects z < 0 side
    }
    TheWorld.Pathfinder = { IsClear = yes }
    FollowRoute.Step = function() return vec3(10, 0, 0) end
    FollowRoute.DrySegment = function(_, to)
        -- Preferred dodge side (sign = -1 -> z < 0) grazes water; opposite side (z > 0) is dry.
        return to.z >= 0
    end
    Companion._StepTravel(rcat)
    assert(moved_to and moved_to.z > 0, "strict AvoidEnemyOnRoute must reject side failing DrySegment (picked z=" .. tostring(moved_to and moved_to.z) .. ")")
    -- If both sides fail DrySegment, it falls back to the validated route point.
    moved_to = nil
    FollowRoute.DrySegment = no
    Companion._StepTravel(rcat)
    assert(moved_to and moved_to.x == 10 and moved_to.z == 0, "strict AvoidEnemyOnRoute must keep route point when both sides fail DrySegment")

    TUNING.YUNA_CATCOON_LONG_FOLLOW = prev_long
    FollowRoute.DrySegment, FollowRoute.Step = prev_dry, prev_step
    TheWorld.Map, TheWorld.Pathfinder, TheSim, Vector3 = prev_map, prev_pf, prev_sim, prev_vec3
    GetTime, FindEntity, AllPlayers, Ents = prev_time, prev_find, prev_players, prev_ents
    WhileNode, ActionNode, FaceEntity, RunAway, Wander = prev_while, prev_action, prev_face, prev_runaway, prev_wander
end
do
    -- 2-Yuna client hover checks use net_entity (_yuna_owner_ent), never replicating userid.
    local Companion = require("yuna_catcoon_companion")
    local Bond = require("yuna_catcoon_bond")
    local prev_master = TheWorld.ismastersim
    local prev_net_entity = net_entity
    local net_entity_names = {}
    net_entity = function(_, name)
        table.insert(net_entity_names, name)
        return net()
    end
    local c = entity("catcoon")
    c.prefab = "catcoon"
    c.IsValid = yes
    TheWorld.ismastersim = false
    Companion.InitNameplate(c)
    assert(c._yuna_owner_ent ~= nil and net_entity_names[1] == "yuna_catcoon.owner", "InitNameplate must create net_entity _yuna_owner_ent")
    c:AddTag("yuna_collared")

    local yA, yB = entity("yuna"), entity("yuna")
    yA.prefab, yB.prefab = "yuna", "yuna"
    yA.userid, yB.userid = "KU_YUNA_A", "KU_YUNA_B"
    yA:AddTag("player") yA:AddTag("yuna") yA:AddTag("yuna_catcoon_owner")
    yB:AddTag("player") yB:AddTag("yuna") yB:AddTag("yuna_catcoon_owner")
    yA.IsValid, yB.IsValid = yes, yes

    local function Collect(fn, p, right)
        local acts = {}
        fn(c, p, acts, right)
        return #acts
    end

    for _, owner_val in ipairs({ yA, nil }) do
        c._yuna_owner_ent:set(owner_val)
        c._yuna_bond = nil
        -- Menu action: only online owner sees it; other Yuna with her own Catcoon never does.
        assert(Collect(Companion.CollectMenu, yB, true) == 0, "yB must not see menu on yA's catcoon")
        assert(Collect(Companion.CollectMenu, yA, true) == (owner_val == yA and 1 or 0))
        -- Guest cap 3/3 (only yuna_pettable set, yuna_guest_pettable cleared).
        c:RemoveTag("sleeping") c:AddTag("yuna_pettable") c:RemoveTag("yuna_guest_pettable")
        assert(Collect(Bond.Collect, yB, false) == 0, "yB must not see owner pet prompt when guest cap reached")
        assert(Collect(Bond.Collect, yA, false) == (owner_val == yA and 1 or 0))
        -- Owner cap 3/3 (only yuna_guest_pettable set, yuna_pettable cleared).
        c:RemoveTag("yuna_pettable") c:AddTag("yuna_guest_pettable")
        assert(Collect(Bond.Collect, yB, false) == 1, "yB must see guest pet prompt when owner cap reached")
        assert(Collect(Bond.Collect, yA, false) == (owner_val == yA and 0 or 1))
        -- Sleeping catcoon: yB cannot see Wake prompt; online owner yA can.
        c:AddTag("sleeping") c:RemoveTag("yuna_pettable") c:RemoveTag("yuna_guest_pettable")
        assert(Collect(Bond.Collect, yB, false) == 0, "yB must not see Wake prompt on yA's sleeping catcoon")
        assert(Collect(Bond.Collect, yA, false) == (owner_val == yA and 1 or 0))
    end

    TheWorld.ismastersim = prev_master
    c._yuna_owner_ent:set(yA)
    c._yuna_bond = { owner = yA.userid, players = {} }
    Bond.Forget(c)
    assert(c._yuna_owner_ent:value() == nil, "Bond.Forget must clear _yuna_owner_ent")
    net_entity = prev_net_entity
end
print("OK: 2.2.2-rc.2 Follow+Hunt works during projection (incl. possessed host), PlayAction pauses on full inv, and net_entity owner hover isolation")

-- 2.2.2-rc.3 regression tests: Critical #1 + Majors #2-#6 and 2.2.1 save compatibility.
do
    -- Major #2: CraftingMenuWidget:UpdateFilterButtons preserves return value for Yuna and non-Yuna.
    local hook = assert(widget_hooks["widgets/redux/craftingmenu_widget"])
    local prev_res, prev_atlas = GLOBAL.resolvefilepath, GLOBAL.CRAFTING_ATLAS
    GLOBAL.resolvefilepath = function(x) return x end
    GLOBAL.CRAFTING_ATLAS = "atlas"
    for _, prefab in ipairs({ "yuna", "wilson" }) do
        for _, ret in ipairs({ true, false }) do
            local w = {
                owner = { prefab = prefab },
                current_filter_name = "CHARACTER",
                filtered_recipes = {},
                crafting_hud = {
                    valid_recipes = {
                        fishingrod = { recipe = { name = "fishingrod" }, meta = { build_state = "no_ingredients", can_build = false } },
                    },
                    IsCraftingOpen = yes,
                },
                filter_buttons = {
                    CHARACTER = { num_can_build = 0, has_unlocked = false, bg = { SetTexture = noop } },
                },
                UpdateRecipeGrid = noop,
                ApplyFilters = noop,
                UpdateFilterButtons = function() return ret end,
            }
            hook(w)
            assert(w:UpdateFilterButtons() == ret, "UpdateFilterButtons must preserve return=" .. tostring(ret) .. " for " .. prefab)
        end
    end
    GLOBAL.resolvefilepath, GLOBAL.CRAFTING_ATLAS = prev_res, prev_atlas

    -- Major #3: worm (invisible) and possessed grassgator (diving + invisible + hidden) allowed; birchnutdrake (invisible) blocked.
    local Controls = require("yuna_spirit_controls")
    local prev_input, prev_sim, prev_player, prev_hud, prev_paused = TheInput, TheSim, ThePlayer, TheWorld.ismastersim, IsPaused
    IsPaused = no
    local function make_mob(prefab, tags, visible, sg_name, sg_tags)
        local m = entity(prefab)
        m.prefab = prefab
        m.Network = {}
        m.Physics = {}
        m.AnimState = { SetHighlightColour = noop }
        m.IsValid = yes
        m.IsInLimbo = no
        m.entity = { GetParent = noop, IsVisible = function() return visible end }
        m.components.locomotor = {}
        m.components.health = { currenthealth = 100, maxhealth = 100, IsDead = no }
        m.sg = {
            sg = { name = sg_name, states = {} },
            currentstate = { name = "idle" },
            HasStateTag = function(_, t) return sg_tags[t] == true end,
        }
        for _, t in ipairs(tags) do m:AddTag(t) end
        return m
    end
    local worm = make_mob("worm", { "monster", "worm", "invisible" }, true, "worm", { idle = true, invisible = true })
    local drake = make_mob("birchnutdrake", { "birchnutdrake", "invisible" }, true, "birchnutdrake", { idle = true, invisible = true })
    local probe_p = create()
    probe_p.HUD = { HasInputFocus = no }
    probe_p._yuna_skeleton = net()
    ThePlayer = probe_p
    TheInput = {
        GetHUDEntityUnderMouse = noop,
        GetWorldEntityUnderMouse = function() return worm end,
        GetWorldPosition = noop,
    }
    assert(Controls.ShouldSuppressGhostRMB(probe_p) == true, "client must treat invisible worm as possessable")
    TheInput.GetWorldEntityUnderMouse = function() return drake end
    assert(Controls.ShouldSuppressGhostRMB(probe_p) == false, "client must keep invisible birchnutdrake excluded")
    TheInput, TheSim, ThePlayer, TheWorld.ismastersim, IsPaused = prev_input, prev_sim, prev_player, prev_hud, prev_paused

    -- Major #4: Home.CatDied clears shelter/called, and Companion.Refresh heals orphaned 2.2.1 shelter flags.
    local Home = require("yuna_catcoon_home")
    local Companion = require("yuna_catcoon_companion")
    local hcat = entity("catcoon")
    hcat.prefab = "catcoon"
    hcat.IsValid = yes
    hcat.entity = { SetCanSleep = noop }
    hcat.components.named = { SetName = noop }
    hcat.components.health = { currenthealth = 200, maxhealth = 200, IsDead = no }
    hcat._yuna_bond = {
        schema = 2,
        owner = "KU_SHELTER_FIX",
        level = 3,
        xp = 15,
        collar = { name = "Mittens", order = "stay", shelter = true, called = true, x = 5, z = 6 },
        players = { KU_SHELTER_FIX = { trust = 90 } },
    }
    hcat.components.homeseeker = {}
    hcat.Transform = { GetWorldPosition = function() return 0, 0, 0 end }
    local prev_wstate, prev_spawn, prev_all = TheWorld.state, SpawnPrefab, AllPlayers
    TheWorld.state = { cycles = 1, time = 0 }
    AllPlayers = {}
    local saved_hbond = hcat._yuna_bond
    SpawnPrefab = function(name)
        local s = entity(name)
        s.Transform = { SetPosition = noop }
        s.AnimState = { SetMultColour = noop, PlayAnimation = noop }
        s.components.named = { SetName = noop }
        s.FadeOut = noop
        return s
    end
    Home.CatDied(hcat)
    TheWorld.state, SpawnPrefab, AllPlayers = prev_wstate, prev_spawn, prev_all
    assert(saved_hbond.collar.shelter == nil and saved_hbond.collar.called == nil,
        "Home.CatDied must clear collar.shelter and collar.called")
    assert(saved_hbond.collar.order == "follow")
    -- Simulated 2.2.1 save with orphaned shelter=true and no x/z heals cleanly.
    local orphan = entity("catcoon")
    orphan.prefab = "catcoon"
    orphan.IsValid = yes
    orphan.entity = { SetCanSleep = noop }
    orphan.components.named = { SetName = noop }
    orphan.components.health = { currenthealth = 200, maxhealth = 200, IsDead = no }
    orphan.components.combat = { defaultdamage = 27 }
    orphan.components.locomotor = { SetExternalSpeedMultiplier = noop, RemoveExternalSpeedMultiplier = noop }
    orphan.components.follower = { StopFollowing = noop }
    orphan._yuna_show_name = net()
    orphan._yuna_owner_ent = net()
    orphan._yuna_bond = {
        schema = 1,
        owner = "KU_OLD_221",
        level = 4,
        xp = 10,
        collar = { name = "Old", order = "follow", shelter = true },
        players = { KU_OLD_221 = { trust = 95 } },
    }
    Companion.Refresh(orphan)
    assert(orphan._yuna_bond.collar.shelter == nil, "Refresh must heal orphaned 2.2.1 shelter=true without x/z")
    assert(orphan._yuna_bond.level == 4 and orphan._yuna_bond.players.KU_OLD_221.trust == 95)

    -- Major #5 (2.2.2-rc.4 equipped-only policy): pocket bells never activate revival or recharging,
    -- while still blocking duplicate crafting via CraftLimit.
    local ybell = create({ yuna_bell = true })
    local eq_bell = inv_bell(ybell)
    eq_bell.components.finiteuses:SetUses(0)
    local pkt_bell = make_bell()
    pkt_bell.components.finiteuses:SetUses(1)
    ybell.components.inventory:GiveItem(pkt_bell)
    Bell.Tick(ybell)
    assert(Bell.Status(ybell) == "emergency", "pocket charged bell must not mark status as charged")
    assert(Bell.CanCharge(ybell) == eq_bell, "CanCharge must target the equipped empty bell, not the pocket bell")
    local skel = die(ybell)
    assert(Bell.TryReturn(ybell, skel) == true and ybell._yuna_return.emergency,
        "TryReturn must use emergency revival when equipped bell is empty even with charged pocket bell")
    confirm(ybell)
    assert(pkt_bell.components.finiteuses:GetUses() == 1 and eq_bell.components.finiteuses:GetUses() == 0)
    assert(ybell._yuna_exhaustion:value() == 300)

    -- No equipped bell + charged pocket bell -> CraftLimit=0, Status=emergency/blocked, CanCharge=nil, pocket untouched.
    local ypocket = create({ yuna_bell_item = true })
    local only_pkt = make_bell()
    only_pkt.components.finiteuses:SetUses(1)
    ypocket.components.inventory:GiveItem(only_pkt)
    Bell.Tick(ypocket)
    assert(Bell.CraftLimit(nil, ypocket) == 0, "pocket bell must still block duplicate crafting")
    assert(Bell.Status(ypocket) == "emergency", "unequipped pocket bell must not mark status as charged")
    assert(Bell.CanCharge(ypocket) == nil, "unequipped pocket bell must not be chargeable")
    local skel2 = die(ypocket)
    assert(Bell.TryReturn(ypocket, skel2) == true and ypocket._yuna_return.emergency)
    confirm(ypocket)
    assert(only_pkt.components.finiteuses:GetUses() == 1, "pocket bell must remain untouched on emergency revival")

    -- Major #6: yuna -> wonkey -> yuna preserves timers/stats/hood/death_id/bell equip; 2.2.1 wonkey save (nil) is safe.
    local prev_now = now
    local y_orig = create({ yuna_bell = true, yuna_exhaustion = 300, yuna_fixed_base = true, yuna_mana = 12, yuna_stamina = 34, yuna_hood_up = true })
    y_orig._yuna_death_id = "DEATH_SWAP_1"
    y_orig._yuna_hairball_ready_at = now + 60
    local orig_bell = inv_bell(y_orig)
    orig_bell.components.finiteuses:SetUses(1)
    local w_inst = entity("wonkey")
    w_inst.prefab = "wonkey"
    w_inst.components.seamlessplayerswapper = { OnSeamlessCharacterSwap = noop }
    hooks.wonkey(w_inst)
    w_inst.components.seamlessplayerswapper:OnSeamlessCharacterSwap(y_orig)
    now = now + 10
    local w_save = {}
    w_inst:OnSave(w_save)
    assert(type(w_save.yuna_swap_state) == "table", "wonkey.OnSave must persist yuna_swap_state")
    assert(math.abs(w_save.yuna_swap_state.exhaustion - 290) < 0.01, "OnSave must deduct elapsed time while Wonkey")
    local w_loaded = entity("wonkey")
    w_loaded.prefab = "wonkey"
    w_loaded.components.seamlessplayerswapper = { OnSeamlessCharacterSwap = noop }
    hooks.wonkey(w_loaded)
    w_loaded:OnLoad(w_save)
    now = now + 5
    local y_back = create({ yuna_bell_item = true })
    y_back.components.inventory.equipslots[EQUIPSLOTS.YUNA_SPIRIT_BELL] = nil
    y_back.components.inventory:GiveItem(orig_bell)
    y_back.components.seamlessplayerswapper = { OnSeamlessCharacterSwap = noop }
    hooks.yuna(y_back)
    y_back.components.seamlessplayerswapper:OnSeamlessCharacterSwap(w_loaded)
    assert(math.abs(Bell.GetRemaining(y_back) - 285) < 0.01, "exhaustion timer must survive wonkey save/load with elapsed time")
    assert(math.abs((y_back._yuna_hairball_ready_at - now) - 45) < 0.01, "hairball timer must survive wonkey save/load")
    assert(y_back:GetYunaMana() == 12 and y_back:GetYunaStamina() == 34 and y_back._yuna_hood_up == true)
    assert(y_back._yuna_death_id == "DEATH_SWAP_1")
    assert(y_back.components.inventory:GetEquippedItem(EQUIPSLOTS.YUNA_SPIRIT_BELL) == orig_bell, "bell must re-equip on return")
    -- 2.2.1 wonkey save without yuna_swap_state swaps back cleanly without error.
    local w_old = entity("wonkey")
    w_old.prefab = "wonkey"
    w_old.components.seamlessplayerswapper = { OnSeamlessCharacterSwap = noop }
    hooks.wonkey(w_old)
    w_old:OnLoad({})
    local y_old = create({ yuna_bell_item = true })
    y_old.components.seamlessplayerswapper = { OnSeamlessCharacterSwap = noop }
    hooks.yuna(y_old)
    y_old.components.seamlessplayerswapper:OnSeamlessCharacterSwap(w_old)
    now = prev_now
end
print("OK: 2.2.2-rc.3 Critical #1 + Majors #2-#6 and 2.2.1 save compatibility")

-- 2.2.2-rc.5 Minor fixes #7-#12 regression tests.
do
    -- Minor #7: toggle_quadruped RPC blocked during yuna_meditate and active Spirit Bell ritual, allowed when idle.
    local toggles = 0
    local qp = create()
    qp.prefab = "yuna"
    qp.sg = {
        currentstate = { name = "idle" },
        HasStateTag = function(self, tag)
            return self._tags ~= nil and self._tags[tag] == true
        end,
        _tags = {},
    }
    qp.SetYunaQuadruped = function(self, on)
        toggles = toggles + 1
        if on then self:AddTag("yuna_quadruped") else self:RemoveTag("yuna_quadruped") end
    end
    qp._yuna_meditating = true
    qp.sg._tags = { idle = true, canrotate = true, yuna_meditating = true }
    rpc.toggle_quadruped(qp)
    assert(toggles == 0 and not qp:HasTag("yuna_quadruped"), "toggle_quadruped must be blocked during meditation")
    qp._yuna_meditating = false
    qp.sg._tags = { idle = true }
    qp._yuna_ritual = { active = true }
    rpc.toggle_quadruped(qp)
    assert(toggles == 0 and not qp:HasTag("yuna_quadruped"), "toggle_quadruped must be blocked during Spirit Bell ritual")
    qp._yuna_ritual = nil
    qp.sg._tags = { idle = true, canrotate = true, yuna_meditating = true }
    rpc.toggle_quadruped(qp)
    assert(toggles == 0 and not qp:HasTag("yuna_quadruped"), "toggle_quadruped must respect yuna_meditating state tag")
    qp.sg._tags = { idle = true }
    rpc.toggle_quadruped(qp)
    assert(toggles == 1 and qp:HasTag("yuna_quadruped"), "toggle_quadruped must still work when idle")

    -- Minor #8: YunaStaminaBadge does not flash warning on rate == 5 (rapid regen), warns on rate == 2..4.
    local old_image = package.loaded["widgets/image"]
    local old_stam_mod = package.loaded["widgets/yuna_stamina_badge"]
    package.loaded["widgets/image"] = function(atlas, image)
        local icon = widget()
        icon.atlas, icon.image = atlas, image
        return icon
    end
    package.loaded["widgets/yuna_stamina_badge"] = nil
    local StaminaBadge = require("widgets/yuna_stamina_badge")
    local sb = setmetatable(widget(), { __index = StaminaBadge })
    sb.StartUpdating = noop
    local warnings, stops = 0, 0
    sb.StartWarning = function() warnings = warnings + 1 end
    sb.StopWarning = function() stops = stops + 1 end
    local sb_owner = create()
    sb_owner._yuna_stamina:set(0)
    sb_owner._yuna_stamina_rate:set(5)
    sb:ctor(sb_owner)
    assert(sb.arrowdir == "arrow_loop_increase_more", "expected rate 5 rapid regen arrow")
    assert(warnings == 0 and stops >= 1, "stamina badge must NOT warn during rate==5 rapid regen")
    for _, drain_rate in ipairs({ 2, 3, 4 }) do
        warnings = 0
        sb_owner._yuna_stamina_rate:set(drain_rate)
        sb:RefreshStamina()
        assert(warnings == 1, "stamina badge must warn at 0% for drain rate=" .. tostring(drain_rate))
    end
    package.loaded["widgets/image"] = old_image
    package.loaded["widgets/yuna_stamina_badge"] = old_stam_mod

    -- Minor #9: speech_yuna.lua defines DESCRIBE.PONDFISH == L.inspect_fish.
    local L_cur = require("yuna_strings")
    local speech_cur = require("speech_yuna")
    assert(speech_cur.DESCRIBE.FISH == L_cur.inspect_fish)
    assert(speech_cur.DESCRIBE.PONDFISH == L_cur.inspect_fish, "DESCRIBE.PONDFISH must match L.inspect_fish")

    -- Minor #10: collar inspection strings defined for GENERIC and YUNA in both languages.
    assert(type(L_cur.collar_inspect) == "string" and #L_cur.collar_inspect > 0)
    assert(type(L_cur.collar_inspect_yuna) == "string" and #L_cur.collar_inspect_yuna > 0)
    assert(STRINGS.CHARACTERS.GENERIC.DESCRIBE.YUNA_CATCOON_COLLAR == L_cur.collar_inspect)
    assert(STRINGS.CHARACTERS.YUNA.DESCRIBE.YUNA_CATCOON_COLLAR == L_cur.collar_inspect_yuna)
    assert(L_cur.collar_inspect == pick("A sturdy collar with a tiny charm.", "Uma coleira resistente com um pequeno pingente.", "一个结实的项圈，挂着精致的小吊坠。"))
    assert(L_cur.collar_inspect_yuna == pick("So my little buddy never gets lost, nya.", "Assim meu amiguinho nunca se perde, nya.", "这样我的小伙伴就不会走丢啦，喵~"))

    -- Minor #11: quick RMB drag (<0.35s) must NOT trigger double-RMB reset; stationary double-RMB still resets.
    local old_time, old_input, old_sec, old_sim = GetTime, TheInput, CONTROL_SECONDARY, TheSim
    local old_drag = package.loaded["widgets/yuna_hud_drag"]
    local dnow = 200
    GetTime = function() return dnow end
    CONTROL_SECONDARY = 2
    local dstore = {}
    TheSim = {
        GetPersistentString = function(_, k, cb) cb(dstore[k] ~= nil, dstore[k]) end,
        SetPersistentString = function(_, k, v) dstore[k] = v end,
        GetScreenSize = function() return 1280, 720 end,
    }
    local function dvec(x, y) return { x = x, y = y, z = 0, Get = function(s) return s.x, s.y, s.z end } end
    local dmx, dmy = 300, 300
    local dmove_cb, dctrl_cb
    TheInput = {
        GetScreenPosition = function() return dvec(dmx, dmy) end,
        AddMoveHandler = function(_, fn) dmove_cb = fn; return { Remove = function() dmove_cb = nil end } end,
        AddControlHandler = function(_, _, fn) dctrl_cb = fn; return { Remove = function() dctrl_cb = nil end } end,
    }
    package.loaded["widgets/yuna_hud_drag"] = nil
    local HudDrag = require("widgets/yuna_hud_drag")
    HudDrag._ResetCacheForTests()
    local dw = widget()
    dw.pos = { x = 0, y = 0 }
    dw.SetPosition = function(self, x, y, z) self.pos = { x = x, y = y, z = z or 0 } end
    dw.GetPosition = function(self) return dvec(self.pos.x, self.pos.y) end
    dw.GetWorldPosition = function(self) return dvec(640 + self.pos.x, 360 + self.pos.y) end
    HudDrag.ApplyDefault(dw, 0, 0)
    HudDrag.Attach(dw, "quick_drag_test")
    assert(dw:OnControl(CONTROL_SECONDARY, true) == true)
    dmx, dmy = 340, 320
    dmove_cb(dmx, dmy)
    dnow = dnow + 0.1
    dctrl_cb(false)
    assert(dw._yuna_custom_pos ~= nil and dw._yuna_custom_pos.x == 40 and dw._yuna_custom_pos.y == 20)
    assert(dw._yuna_last_rmb == nil, "moving during drag must clear _yuna_last_rmb")
    dnow = dnow + 0.05
    assert(dw:OnControl(CONTROL_SECONDARY, true) == true)
    dctrl_cb(false)
    assert(dw._yuna_custom_pos ~= nil and dw.pos.x == 40 and dw.pos.y == 20, "quick drag + RMB must NOT reset position")
    -- Now a true stationary double-RMB within 0.35s resets cleanly.
    dnow = dnow + 1.0
    assert(dw:OnControl(CONTROL_SECONDARY, true) == true)
    dctrl_cb(false)
    dnow = dnow + 0.1
    assert(dw:OnControl(CONTROL_SECONDARY, true) == true)
    assert(dw._yuna_custom_pos == nil and dw.pos.x == 0 and dw.pos.y == 0, "stationary double-RMB must still reset")
    GetTime, TheInput, CONTROL_SECONDARY, TheSim = old_time, old_input, old_sec, old_sim
    package.loaded["widgets/yuna_hud_drag"] = old_drag

    -- Minor #12: KEY_QUADRUPED == KEY_HOOD resolves cleanly with all 5 hotkeys distinct, while NONE stays NONE.
    local function probe_config(overrides, locale, dedicated, remote, cluster_language, hosting_caves)
        local local_tuning = {}
        local mcfg = {}
        for k, v in pairs(cfg) do mcfg[k] = v end
        for k, v in pairs(overrides) do mcfg[k] = v end
        local local_strings = setmetatable({}, { __index = function(t, k) t[k] = {}; return t[k] end })
        local_strings.CHARACTERS.GENERIC = { DESCRIBE = {} }
        local env_m = setmetatable({
            TUNING = local_tuning,
            STRINGS = local_strings,
            GLOBAL = setmetatable({
                TUNING = local_tuning, STRINGS = local_strings,
                LOC = { GetLocaleCode = function() return locale end },
                TheNet = {
                    IsDedicated = function() return dedicated end,
                    GetIsServer = function() return not remote end,
                    GetIsHosting = function() return hosting_caves == true end,
                    GetDefaultServerLanguage = function()
                        assert(dedicated and (mcfg.YUNA_LANGUAGE==nil or mcfg.YUNA_LANGUAGE=="auto"))
                        return cluster_language
                    end,
                },
            }, { __index = _G }),
            GetModConfigData = function(name, local_config)
                if name=="YUNA_LANGUAGE" and hosting_caves and local_config==true then
                    -- DST reads client defaults when force_local_options is true, skipping temp_config_options.
                    return "auto"
                end
                return mcfg[name]
            end,
            require = function(name)
                if name=="speech_yuna" then return { DESCRIBE = {} } end
                return require(name)
            end,
            AddModCharacter = noop,
            AddMinimapAtlas = noop,
            modimport = noop,
            AddComponentPostInit = noop,
            AddStategraphState = noop,
            AddStategraphPostInit = noop,
            AddClassPostConstruct = noop,
            AddBrainPostInit = noop,
            AddClientModRPCHandler = noop,
            AddModRPCHandler = noop,
            AddPrefabPostInit = noop,
            AddPrefabPostInitAny = noop,
            AddSimPostInit = noop,
            AddPlayerPostInit = noop,
            AddComponentAction = noop,
            AddCharacterRecipe = noop,
            RegisterInventoryItemAtlas = noop,
            Ingredient = function(t, a) return { type = t, amount = a } end,
            MOD_RPC = { yuna = {} },
            TECH = { NONE = { ORPHANAGE = 0 } },
        }, { __index = _G })
        local fn = assert(loadfile("yuna_nekomimi/modmain.lua"))
        setfenv(fn, env_m)()
        return local_tuning, local_strings
    end
    local prev_lang, prev_speech = L_cur.language, L_cur.speech.language
    local t_col = probe_config({ KEY_QUADRUPED = "KEY_H", KEY_HOOD = "KEY_H" })
    assert(t_col.YUNA_QUADRUPED_KEY == "KEY_H", "quadruped key stays KEY_H")
    assert(t_col.YUNA_HOOD_KEY == "KEY_C", "colliding hood key must fallback to KEY_C, got " .. tostring(t_col.YUNA_HOOD_KEY))
    local seen = {}
    for _, kname in ipairs({ "YUNA_QUADRUPED_KEY", "YUNA_HOOD_KEY", "YUNA_SPIRIT_KEY", "YUNA_DODGE_KEY", "YUNA_MEDITATE_KEY" }) do
        local kv = t_col[kname]
        assert(kv ~= nil and not seen[kv], "duplicate resolved hotkey for " .. kname .. ": " .. tostring(kv))
        seen[kv] = true
    end
    local t_none = probe_config({ KEY_QUADRUPED = "KEY_H", KEY_HOOD = "NONE" })
    assert(t_none.YUNA_HOOD_KEY == "NONE", "disabled KEY_HOOD must stay NONE")
    local function check_languages()
        -- A host must see local UI while emitting the server's selected speech.
        -- Exercise the actual prefab and bell modules, including cached references.
        local y = create(nil, nil, 1)
        local said
        y.components.talker = { Say = function(_, text) said = text end }
        local bells = { en="Spirit Bell", pt_BR="Guizo Espiritual", zh="灵铃" }
        local hoods = { en="Kitty hood up! :3", pt_BR="Capuz de gatinho colocado! :3", zh="猫耳兜帽戴好啦！:3" }
        local homes = { en="Pudim's Home", pt_BR="Casa de Pudim", zh="Pudim的家" }
        for _, role in ipairs({"client","host","dedicated"}) do
            for _, config in ipairs({"auto","en","pt_BR","zh"}) do
                for locale, local_lang in pairs({pt="pt_BR", zh="zh", zhr="zh", en="en", fr="en"}) do
                    local _, strings = probe_config({YUNA_LANGUAGE=config}, locale, role=="dedicated", role=="client", locale)
                    local ui = role=="dedicated" and "en" or (role=="host" and config~="auto" and config or local_lang)
                    local voice = (role=="client" or config=="auto") and local_lang or config
                    assert(L_cur.language==ui and strings.NAMES.YUNA_SPIRIT_BELL==bells[ui])
                    assert(L_cur.home_label_named:format("Pudim")==homes[ui])
                    assert(L_cur.speech.language==voice)
                    assert(strings.CHARACTERS.YUNA.DESCRIBE.YUNA_SPIRIT_BELL==L_cur.speech.bell_yuna)
                    if role~="client" then
                        said=nil
                        y:SetYunaHood(true)
                        assert(said==hoods[voice])
                        Bell.CanCharge(y)
                        assert(said==L_cur.speech.full_bell)
                    end
                end
            end
        end
    end
    check_languages()
    probe_config({YUNA_LANGUAGE="zh"}, "en", false, true, nil, true)
    assert(L_cur.language=="zh" and L_cur.collar_follow=="跟随" and L_cur.guide_item=="如何驯服浣猫"
        and L_cur.home_label_named:format("Pudim")=="Pudim的家")
    -- Simulate different OS/client and cluster languages, including legacy worlds.
    probe_config({YUNA_LANGUAGE="auto"}, "en", true, false, "zh")
    assert(L_cur.speech.language=="zh")
    probe_config({YUNA_LANGUAGE="auto"}, "zh", true, false, nil)
    assert(L_cur.speech.language=="en")
    local saved_dialogue = cfg.YUNA_LANGUAGE
    cfg.YUNA_LANGUAGE = nil
    probe_config({}, "zh", true, false, "pt")
    assert(L_cur.speech.language=="pt_BR")
    cfg.YUNA_LANGUAGE = saved_dialogue
    L_cur.SetLanguage(prev_lang, prev_speech)
    print("OK: client, host and dedicated dialogue follow the local UI, cluster language and manual overrides")
end
print("OK: 2.2.2-rc.5 Minor #7-#12 regression tests")

-- 2.2.2-rc.6 Minor fixes #13, #15-#19 regression tests.
do
    local L_cur = require("yuna_strings")

    -- Minor #13: feral reload preserves stance silently when 0 < stamina < 15; stays bipedal silently at 0; manual toggle still blocks <15.
    local function attach_talker(p)
        local msgs = {}
        p.components.talker = { Say = function(_, msg) table.insert(msgs, msg) end }
        return msgs
    end
    local f_low = create({ yuna_quad_up = true, yuna_stamina = 8 })
    assert(f_low:HasTag("yuna_quadruped") == true and f_low._yuna_quad_up == true, "reload with 0<stamina<15 must keep feral stance")
    assert(f_low.last_said == nil, "reload with 0<stamina<15 must not emit need_stamina speech")
    local f_low2 = create()
    local m_low = attach_talker(f_low2)
    f_low2:OnLoad({ yuna_quad_up = true, yuna_stamina = 8 })
    assert(f_low2:HasTag("yuna_quadruped") == true and #m_low == 0, "OnLoad with 0<stamina<15 must stay feral silently")

    local f_zero = create()
    local m_zero = attach_talker(f_zero)
    f_zero:OnLoad({ yuna_quad_up = true, yuna_stamina = 0 })
    assert(f_zero:HasTag("yuna_quadruped") == false and f_zero._yuna_quad_up == false and #m_zero == 0,
        "OnLoad with stamina==0 must stay bipedal silently")

    local f_man = create({ yuna_stamina = 8 })
    local m_man = attach_talker(f_man)
    f_man:SetYunaQuadruped(true, true)
    assert(f_man:HasTag("yuna_quadruped") == false and m_man[1] == L_cur.need_stamina,
        "manual feral toggle with stamina<15 must still block and speak need_stamina")

    -- Minor #15: IsEntrance rejects burning catcoonden ("fire" tag) so Burrow.Collect returns 0 actions.
    local Burrow = require("yuna_burrow")
    local den = entity("catcoonden")
    den.prefab = "catcoonden"
    den.IsValid = yes
    local y_bur = create()
    local actions = {}
    Burrow.Collect(den, y_bur, actions, true)
    assert(#actions == 1 and actions[1] == ACTIONS.YUNA_ENTER_STUMP, "non-burning catcoonden must offer YUNA_ENTER_STUMP")
    den:AddTag("fire")
    actions = {}
    Burrow.Collect(den, y_bur, actions, true)
    assert(#actions == 0, "burning catcoonden (fire tag) must offer 0 actions")

    -- Minor #16: Follow order while Yuna is inside the stump sets _yuna_den_follow so dry-weather CanLeave returns false.
    local Companion = require("yuna_catcoon_companion")
    local CatcoonBurrow = require("yuna_catcoon_burrow")
    local prev_ents = Ents
    local y_own = create()
    y_own.userid = "KU_DEN_FOLLOW"
    y_own.entity = { SetCanSleep = noop }
    y_own.GetDistanceSqToInst = function() return 1 end
    y_own.components.leader = { followers = {}, AddFollower = noop }
    local dcat = entity("catcoon")
    dcat.prefab = "catcoon"
    dcat.GUID = 9916
    dcat.IsValid = yes
    dcat.IsNear = yes
    dcat.IsInLimbo = no
    dcat.entity = { SetCanSleep = noop }
    dcat.Transform = { GetWorldPosition = function() return 0, 0, 0 end }
    dcat.GetDistanceSqToInst = function() return 1 end
    dcat.components.health = { currenthealth = 200, maxhealth = 200, IsDead = no, IsHurt = no }
    dcat.components.combat = { defaultdamage = 27, DropTarget = noop }
    dcat.components.named = { SetName = noop }
    dcat.components.sleeper = { IsAsleep = no, WakeUp = noop }
    dcat.components.locomotor = { SetExternalSpeedMultiplier = noop, RemoveExternalSpeedMultiplier = noop, Stop = noop }
    dcat.components.follower = { StopFollowing = noop, SetLeader = noop, GetLeader = function() return y_own end, AddLoyaltyTime = noop, StartLeashing = noop, StopLeashing = noop, leader = y_own }
    dcat._yuna_show_name = net()
    dcat._yuna_owner_ent = net()
    dcat._yuna_bond = {
        schema = 2,
        owner = y_own.userid,
        level = 3,
        xp = 0,
        collar = { name = "DenCat", order = "stay", x = 0, z = 0 },
        players = { [y_own.userid] = { trust = 80 } },
    }
    local hole_mock = entity("catcoonden")
    hole_mock.lives_left = 9
    hole_mock.components.childspawner = { spawning = true, childrenoutside = { [dcat] = true }, canspawnfn = yes }
    local exit_mock = { hole = hole_mock, cx = 0, cz = 0, visitors = { [y_own] = true } }
    y_own._yuna_burrow = exit_mock
    dcat._yuna_den_home = exit_mock
    dcat.components.homeseeker = { home = hole_mock }
    Ents = { [dcat.GUID] = dcat }
    Companion.Command(y_own, dcat.GUID, "follow")
    Ents = prev_ents
    assert(dcat._yuna_den_follow == y_own, "follow order inside stump must set _yuna_den_follow = player")
    assert(CatcoonBurrow.CanLeave(exit_mock, dcat) == false, "Catcoon must wait for Yuna inside stump in dry weather")
    exit_mock.visitors[y_own] = nil
    assert(CatcoonBurrow.CanLeave(exit_mock, dcat) == true, "Catcoon may leave once Yuna exits the stump")

    -- Minor #17 & #18: BlinkAnimal amphibious domain (in_water) + IsGroundTargetBlocked + IsTeleportingPermittedFromPointToPoint.
    local old_map, old_spawn, old_deg, old_tp, old_vec = TheWorld.Map, SpawnPrefab, DEGREES, IsTeleportingPermittedFromPointToPoint, Vector3
    DEGREES = math.pi / 180
    Vector3 = function(x, y, z) return { x = x, y = y, z = z } end
    local function make_amp_host(prefab, in_water)
        local h = fighting_animal(1, 0)
        h.prefab = prefab
        h.components.amphibiouscreature = { in_water = in_water }
        h.components.health.IsInvincible = function(s) return s.invincible end
        h.components.health.SetInvincible = function(s, v) s.invincible = v end
        h.Physics.Teleport = function(_, x, _, z) h.worldx, h.worldz = x, z end
        return h
    end
    local p_blink = create()
    place(p_blink, 0, 0)
    p_blink.sg:GoToState("yuna_projection")
    local s_blink = p_blink._projection
    place(s_blink.vessel, 0, 0)
    SpawnPrefab = function(name)
        if name == "yuna_blink_fx" then return { DoBlink = noop } end
        return old_spawn(name)
    end
    -- shark/squid on land must blink onto passable land, NOT ocean
    for _, sp in ipairs({ "shark", "squid" }) do
        local h_land = make_amp_host(sp, false)
        place(h_land, 0, 0)
        s_blink.animal = h_land
        TheWorld.Map = { IsPassableAtPoint = yes, IsOceanAtPoint = no, IsValidTileAtPoint = yes, IsGroundTargetBlocked = no }
        IsTeleportingPermittedFromPointToPoint = yes
        assert(Spirit.BlinkAnimal(p_blink, 0) == true and h_land.worldx > 0, sp .. " on land must blink onto land")
        -- now blocked by IsGroundTargetBlocked
        place(h_land, 0, 0)
        TheWorld.Map.IsGroundTargetBlocked = yes
        assert(Spirit.BlinkAnimal(p_blink, 0) == false, sp .. " on land must respect IsGroundTargetBlocked")
        -- now blocked by IsTeleportingPermittedFromPointToPoint
        TheWorld.Map.IsGroundTargetBlocked = no
        IsTeleportingPermittedFromPointToPoint = no
        assert(Spirit.BlinkAnimal(p_blink, 0) == false, sp .. " on land must respect IsTeleportingPermittedFromPointToPoint")
        -- now in_water == true -> requires ocean, rejects land
        h_land.components.amphibiouscreature.in_water = true
        IsTeleportingPermittedFromPointToPoint = yes
        TheWorld.Map = { IsPassableAtPoint = yes, IsOceanAtPoint = no, IsValidTileAtPoint = yes, IsGroundTargetBlocked = no }
        assert(Spirit.BlinkAnimal(p_blink, 0) == false, sp .. " in water must reject land tile")
        TheWorld.Map.IsOceanAtPoint = yes
        assert(Spirit.BlinkAnimal(p_blink, 0) == true and h_land.worldx > 0, sp .. " in water must blink onto ocean")
        IsTeleportingPermittedFromPointToPoint = no
        assert(Spirit.BlinkAnimal(p_blink, 0) == false, sp .. " in water must respect IsTeleportingPermittedFromPointToPoint")
    end
    -- flying bird also respects IsTeleportingPermittedFromPointToPoint
    local f_bird = animal(25, 25)
    f_bird.prefab = "crow"
    f_bird:AddTag("bird")
    f_bird.Transform.SetRotation = noop
    f_bird.components.health.IsInvincible = function(s) return s.invincible end
    f_bird.components.health.SetInvincible = function(s, v) s.invincible = v end
    f_bird.sg.sg = { name = "bird", states = { glide = {} } }
    f_bird.sg.currentstate = { name = "yuna_bird_fly" }
    f_bird.Physics.Teleport = function(_, x, _, z) f_bird.worldx, f_bird.worldz = x, z end
    s_blink.animal = f_bird
    TheWorld.Map = { IsPassableAtPoint = no, IsOceanAtPoint = yes, IsValidTileAtPoint = yes, IsGroundTargetBlocked = no }
    IsTeleportingPermittedFromPointToPoint = no
    assert(Spirit.BlinkAnimal(p_blink, 0) == false, "flying bird must respect IsTeleportingPermittedFromPointToPoint")
    IsTeleportingPermittedFromPointToPoint = yes
    assert(Spirit.BlinkAnimal(p_blink, 0) == true, "flying bird may blink over valid tile when permitted")

    -- Minor #19: non-floating birds cannot land on ocean or void; floating birds (puffin) can land on ocean, not void.
    f_bird.sg.GoToState = function(self, name) self.currentstate.name = name end
    f_bird.components.floater = nil
    TheWorld.Map = { IsPassableAtPoint = no, IsOceanAtPoint = yes, IsValidTileAtPoint = yes }
    Spirit.Special(p_blink, s_blink.seq)
    assert(f_bird.sg.currentstate.name == "yuna_bird_fly", "crow without floater must NOT land over ocean")
    TheWorld.Map = { IsPassableAtPoint = yes, IsOceanAtPoint = no, IsValidTileAtPoint = yes }
    Spirit.Special(p_blink, s_blink.seq)
    assert(f_bird.sg.currentstate.name == "glide", "crow must land over passable land/boat")
    -- puffin with floater
    f_bird.prefab = "puffin"
    f_bird.sg.currentstate.name = "yuna_bird_fly"
    f_bird.components.floater = {}
    TheWorld.Map = { IsPassableAtPoint = no, IsOceanAtPoint = yes, IsValidTileAtPoint = yes }
    Spirit.Special(p_blink, s_blink.seq)
    assert(f_bird.sg.currentstate.name == "glide", "puffin with floater must land over ocean")
    f_bird.sg.currentstate.name = "yuna_bird_fly"
    TheWorld.Map = { IsPassableAtPoint = no, IsOceanAtPoint = no, IsValidTileAtPoint = no }
    Spirit.Special(p_blink, s_blink.seq)
    assert(f_bird.sg.currentstate.name == "yuna_bird_fly", "puffin must NOT land over void")

    s_blink.animal = nil
    Spirit.Return(p_blink, false)
    TheWorld.Map, SpawnPrefab, DEGREES, IsTeleportingPermittedFromPointToPoint, Vector3 = old_map, old_spawn, old_deg, old_tp, old_vec
end
print("OK: 2.2.2-rc.6 Minor #13, #15-#19 regression tests")

-- 2.2.2-rc.7 Puffin water <-> land floater transition fix regression tests.
do
    local old_map, old_spawn, old_deg, old_tp, old_vec = TheWorld.Map, SpawnPrefab, DEGREES, IsTeleportingPermittedFromPointToPoint, Vector3
    DEGREES = math.pi / 180
    Vector3 = function(x, y, z) return { x = x, y = y, z = z } end
    IsTeleportingPermittedFromPointToPoint = yes

    local pf = animal(25, 25)
    pf.prefab = "puffin"
    pf:AddTag("bird")
    pf.Transform.SetRotation = noop
    pf.components.health.IsInvincible = function(s) return s.invincible end
    pf.components.health.SetInvincible = function(s, v) s.invincible = v end
    pf.Physics.Teleport = function(_, x, _, z) pf.worldx, pf.worldz = x, z end
    pf.sg.sg = { name = "bird", states = { hop = {}, glide = {}, idle = {} } }
    pf.sg.currentstate = { name = "hop" }
    pf.sg.HasStateTag = function(self, tag) return self.currentstate.name == tag end
    pf.sg.GoToState = function(self, name) self.currentstate.name = name end

    local floating = true
    local wants_ocean = false
    local landed_events, unlanded_events = 0, 0
    pf.components.floater = {
        IsFloating = function() return floating end,
        ShouldShowEffect = function() return wants_ocean end,
    }
    pf:ListenForEvent("on_landed", function()
        landed_events = landed_events + 1
        floating = true
    end)
    pf:ListenForEvent("on_no_longer_landed", function()
        unlanded_events = unlanded_events + 1
        floating = false
    end)

    local p_pf = create()
    place(p_pf, 0, 0)
    p_pf.sg:GoToState("yuna_projection")
    local s_pf = p_pf._projection
    place(s_pf.vessel, 0, 0)
    SpawnPrefab = function(name)
        if name == "yuna_blink_fx" then return { DoBlink = noop } end
        return old_spawn(name)
    end
    pf:RemoveTag("yuna_can_attack")
    place(pf, 0, 0)
    Spirit.Possess(p_pf, s_pf.seq, pf)
    assert(s_pf.animal == pf, "failed to possess puffin mock")
    pf.sg.currentstate = { name = "hop" }

    -- 1) Moving onto land while floating triggers on_no_longer_landed immediately (during hop/idle)
    TheWorld.Map = { IsPassableAtPoint = yes, IsOceanAtPoint = no, IsValidTileAtPoint = yes, IsGroundTargetBlocked = no }
    s_pf.task.fn(p_pf)
    assert(unlanded_events == 1 and not floating, "puffin moving ocean->land must emit on_no_longer_landed")

    -- 2) Moving back onto ocean while not floating triggers on_landed immediately
    wants_ocean = true
    TheWorld.Map = { IsPassableAtPoint = no, IsOceanAtPoint = yes, IsValidTileAtPoint = yes, IsGroundTargetBlocked = no }
    s_pf.task.fn(p_pf)
    assert(landed_events == 1 and floating, "puffin moving land->ocean must emit on_landed")

    -- 3) Grounded/swimming puffin BlinkAnimal works ocean -> land and land -> ocean and updates floater immediately
    wants_ocean = false
    TheWorld.Map = { IsPassableAtPoint = yes, IsOceanAtPoint = no, IsValidTileAtPoint = yes, IsGroundTargetBlocked = no }
    assert(Spirit.BlinkAnimal(p_pf, 0) == true and pf.worldx > 0, "swimming puffin must blink onto land")
    assert(unlanded_events == 2 and not floating, "puffin blink ocean->land must clear floating immediately")

    wants_ocean = true
    TheWorld.Map = { IsPassableAtPoint = no, IsOceanAtPoint = yes, IsValidTileAtPoint = yes, IsGroundTargetBlocked = no }
    assert(Spirit.BlinkAnimal(p_pf, 180) == true, "grounded puffin must blink onto ocean")
    assert(landed_events == 2 and floating, "puffin blink land->ocean must start floating immediately")

    s_pf.animal = nil
    Spirit.Return(p_pf, false)

    -- 4) Land shark (Option 1): WASD turns in place in idle (never RunInDirection), Space leaps without target, Blink enters ocean.
    local sh = fighting_animal(1, 0)
    sh.prefab = "shark"
    sh.sg.sg = { name = "shark", states = { idle = {}, leap = {}, bite = {} } }
    sh.sg.currentstate = { name = "idle" }
    sh.sg.HasStateTag = function(self, tag) return self.currentstate.name == tag end
    sh.sg.GoToState = function(self, name) self.currentstate.name = name end
    place(sh, 0, 0)
    local sh_rot, sh_runs, sh_entered_water = 0, 0, 0
    sh.Transform.SetRotation = function(_, r) sh_rot = r end
    sh.Transform.GetRotation = function() return sh_rot end
    sh.components.locomotor.RunInDirection = function() sh_runs = sh_runs + 1 end
    sh.components.locomotor.Stop = noop
    sh.components.health.IsInvincible = function(s) return s.invincible end
    sh.components.health.SetInvincible = function(s, v) s.invincible = v end
    sh.Physics.Teleport = function(_, x, _, z) sh.worldx, sh.worldz = x, z end
    sh.components.amphibiouscreature = {
        in_water = false,
        OnEnterOcean = function(self) self.in_water = true; sh_entered_water = sh_entered_water + 1 end,
    }
    local p_sh = create()
    place(p_sh, 0, 0)
    p_sh.sg:GoToState("yuna_projection")
    local s_sh = p_sh._projection
    place(s_sh.vessel, 0, 0)
    Spirit.Possess(p_sh, s_sh.seq, sh)
    assert(s_sh.animal == sh, "failed to possess land shark mock")
    Spirit.Drive(p_sh, s_sh.seq, 90, false, nil, false)
    s_sh.task.fn(p_sh)
    assert(sh_runs == 0 and sh.sg.currentstate.name == "idle" and sh_rot == 90,
        string.format("land shark must turn in place in idle (runs=%s sg=%s rot=%s moving=%s dir=%s)",
            tostring(sh_runs), tostring(sh.sg.currentstate.name), tostring(sh_rot), tostring(s_sh.moving), tostring(s_sh.direction)))
    -- Also exits active moving state cleanly back to idle.
    sh.sg.currentstate.name = "moving"
    s_sh.moving = true
    Spirit.Drive(p_sh, s_sh.seq, 90, false, nil, false)
    s_sh.task.fn(p_sh)
    assert(sh_runs == 0 and sh.sg.currentstate.name == "idle" and not s_sh.moving,
        "land shark must leave moving state back to idle")
    -- Space on land leaps even with no combat target.
    Spirit.Special(p_sh, s_sh.seq)
    assert(sh.sg.currentstate.name == "leap", "land shark Space must leap without target")
    -- Blink onto ocean calls OnEnterOcean.
    TheWorld.Map = { IsPassableAtPoint = no, IsOceanAtPoint = yes, IsValidTileAtPoint = yes, IsGroundTargetBlocked = no }
    assert(Spirit.BlinkAnimal(p_sh, 0) == true and sh.components.amphibiouscreature.in_water == true and sh_entered_water == 1,
        "land shark must blink onto ocean and call OnEnterOcean")
    s_sh.animal = nil
    Spirit.Return(p_sh, false)

    TheWorld.Map, SpawnPrefab, DEGREES, IsTeleportingPermittedFromPointToPoint, Vector3 = old_map, old_spawn, old_deg, old_tp, old_vec
end
print("OK: 2.2.2-rc.7 Puffin water <-> land floater transition fix & land shark Option 1")

-- 2.2.2-rc.10 HUD front-layer ordering (MoveToFront), unrestricted drop, ResetAll & KEY_HUD_RESET (no /yunahud command).
do
    local old_time, old_input, old_sec, old_sim, old_player = GetTime, TheInput, CONTROL_SECONDARY, TheSim, ThePlayer
    local dnow = 900
    GetTime = function() return dnow end
    CONTROL_SECONDARY = 2
    local store = {}
    TheSim = {
        GetPersistentString = function(_, k, cb) cb(store[k] ~= nil, store[k]) end,
        SetPersistentString = function(_, k, v) store[k] = v end,
        GetScreenSize = function() return 1280, 720 end,
    }
    local function v(x, y) return { x = x, y = y, z = 0, Get = function(s) return s.x, s.y, s.z end } end
    local mx, my = 300, 300
    local move_cb, ctrl_cb
    TheInput = {
        GetScreenPosition = function() return v(mx, my) end,
        AddMoveHandler = function(_, fn) move_cb = fn; return { Remove = function() move_cb = nil end } end,
        AddControlHandler = function(_, _, fn) ctrl_cb = fn; return { Remove = function() ctrl_cb = nil end } end,
    }
    package.loaded["widgets/yuna_hud_drag"] = nil
    local HD = require("widgets/yuna_hud_drag")
    HD._ResetCacheForTests()
    local function badge(key, x, y)
        local parent_front, self_front = 0, 0
        local parent = { MoveToFront = function() parent_front = parent_front + 1 end }
        local w = widget()
        w.parent = parent
        w.MoveToFront = function() self_front = self_front + 1 end
        w.pos = { x = x, y = y }
        w.SetPosition = function(self, nx, ny, nz) self.pos = { x = nx, y = ny, z = nz or 0 } end
        w.GetPosition = function(self) return v(self.pos.x, self.pos.y) end
        w.GetWorldPosition = function(self) return v(640 + self.pos.x, 360 + self.pos.y) end
        w._counts = function() return parent_front, self_front end
        HD.ApplyDefault(w, x, y)
        HD.Attach(w, key)
        return w
    end
    local function drag(w, dx, dy)
        assert(w:OnControl(CONTROL_SECONDARY, true) == true)
        mx, my = 300 + dx, 300 + dy
        move_cb(mx, my)
        dnow = dnow + 1
        ctrl_cb(false)
        mx, my = 300, 300
    end
    local a = badge("rc10_a", -120, -150)
    local pf, sf = a._counts()
    assert(pf >= 1 and sf >= 1, "Attach must bring widget and parent to front")
    -- StartDrag also refreshes front ordering.
    local pf0, sf0 = pf, sf
    drag(a, 280, 390) -- lands right on clock area (world 800,600 -> local 160,240)
    pf, sf = a._counts()
    assert(pf > pf0 and sf > sf0, "StartDrag must bring widget and parent to front")
    assert(a._yuna_custom_pos ~= nil and a._yuna_custom_pos.x == 160 and a._yuna_custom_pos.y == 240,
        "drag over clock area must persist freely now that meters sit in front")
    -- OnShow also brings widget to front.
    local pf1, sf1 = pf, sf
    a:OnShow()
    pf, sf = a._counts()
    assert(pf > pf1 and sf > sf1, "OnShow must bring widget and parent to front")

    -- ResetAll restores every live widget and clears the persisted file.
    local c = badge("rc10_c", -120, -200)
    drag(c, -30, 0)
    assert(c._yuna_custom_pos ~= nil)
    local done = 0
    HD.ResetAll(function() done = done + 1 end)
    assert(done == 1 and a._yuna_custom_pos == nil and c._yuna_custom_pos == nil, "ResetAll must clear custom positions")
    assert(a.pos.x == -120 and a.pos.y == -150 and c.pos.x == -120 and c.pos.y == -200, "ResetAll must restore default positions")
    assert(store.yuna_hud_positions_v1 == "", "ResetAll must empty the persisted layout")

    -- KEY_HUD_RESET defaults to KEY_F7 and hud_reset_desc was removed with /yunahud.
    assert(TUNING.YUNA_HUD_RESET_KEY == "KEY_F7", "HUD reset key must default to KEY_F7")
    local reset_opt
    for _, o in ipairs(env.configuration_options) do if o.name == "KEY_HUD_RESET" then reset_opt = o end end
    assert(reset_opt ~= nil and reset_opt.default == "KEY_F7" and reset_opt.options[1].data == "NONE" and reset_opt.options[2].data == "KEY_F7")
    local L_h = require("yuna_strings")
    assert(type(L_h.hud_reset_done) == "string" and #L_h.hud_reset_done > 0)
    assert(L_h.hud_reset_desc == nil, "hud_reset_desc must be removed along with /yunahud")

    GetTime, TheInput, CONTROL_SECONDARY, TheSim, ThePlayer = old_time, old_input, old_sec, old_sim, old_player
    package.loaded["widgets/yuna_hud_drag"] = nil
end
print("OK: 2.2.2-rc.10 HUD front-layer MoveToFront, free drag, ResetAll & KEY_HUD_RESET")

-- 2.2.2-rc.11 regression tests: auto-retreat Flee activates long-distance "home" travel & StopRetreat cancels it.
do
    local Companion = require("yuna_catcoon_companion")
    local prev_time, prev_long, prev_players, prev_ents = GetTime, TUNING.YUNA_CATCOON_LONG_FOLLOW, AllPlayers, Ents
    local prev_cave = TheWorld.HasTag
    local now = 1200
    GetTime = function() return now end
    TheWorld.HasTag = function(_, tag) return false end

    local function make_case(long_follow, owner_ghost, manual_cancel)
        TUNING.YUNA_CATCOON_LONG_FOLLOW = long_follow
        local owner = entity("yuna")
        owner.userid = "KU_RC11_OWNER"
        owner.prefab = "yuna"
        owner:AddTag("player")
        if owner_ghost then owner:AddTag("playerghost") end
        owner.IsValid = yes
        owner.components.health = { currenthealth = owner_ghost and 0 or 150, maxhealth = 150, IsDead = function() return owner_ghost end }
        owner.components.talker = { Say = noop }

        local home = entity("catcoonden")
        home.prefab = "catcoonden"
        home.IsValid = yes
        home.HasAnyTag = no

        local boss = entity("deerclops")
        boss.prefab = "deerclops"
        boss:AddTag("epic")
        boss.IsValid = yes
        boss.components.health = { currenthealth = 4000, maxhealth = 4000, IsDead = no }
        boss.components.combat = { defaultdamage = 75, target = owner }

        local cat = entity("catcoon")
        cat.prefab = "catcoon"
        cat.IsValid = yes
        cat.AddComponent = noop
        cat.components.sanityaura = {}
        cat.components.health = { currenthealth = 200, maxhealth = 200, IsDead = no, GetPercent = function() return 1 end }
        cat.components.combat = {
            target = nil, defaultdamage = 25,
            CalcDamage = function() return 25 end,
            SetTarget = function(self, t) self.target = t end,
            DropTarget = function(self) self.target = nil end,
            CanTarget = yes,
        }
        cat.components.sleeper = { IsAsleep = no, WakeUp = noop, SetSleepTest = noop }
        cat.components.follower = { GetLeader = noop, StopFollowing = noop }
        cat.components.named = { SetName = noop }
        cat.components.homeseeker = { home = home }
        cat.components.locomotor = { Stop = noop, GoToPoint = noop, run = 6, SetExternalSpeedMultiplier = noop, RemoveExternalSpeedMultiplier = noop }
        cat.sg = { currentstate = { name = "idle" }, GoToState = noop, HasStateTag = no, HasAnyStateTag = no }
        cat._yuna_bond = {
            owner = owner.userid,
            players = { [owner.userid] = { trust = 100 } },
            collar = { order = "follow", hunt = true, name = "Pudim" },
        }
        cat.IsNear = function(_, other, dist) return true end
        AllPlayers = { owner }
        Ents = { [owner.GUID] = owner, [cat.GUID] = cat, [home.GUID] = home, [boss.GUID] = boss }
        TheWorld._yuna_companions = { [owner.userid] = cat }

        Companion.Attach(cat)
        cat:PushEvent("attacked", { attacker = boss, damage = 75 })
        return cat, owner, home, boss
    end

    -- With long follow enabled and dead/ghost owner, auto-retreat Flee starts "home" travel.
    local c1, o1 = make_case(true, true)
    assert(c1._yuna_bond.retreating == true and c1._yuna_homebound == true, "auto Flee must mark retreating/homebound")
    assert(c1._yuna_travel ~= nil and c1._yuna_travel.kind == "home", "auto Flee with long follow must start home travel even when owner is ghost")

    -- With long follow disabled, auto-retreat Flee must leave _yuna_travel nil (exact legacy behavior).
    local c2 = make_case(false, true)
    assert(c2._yuna_bond.retreating == true and c2._yuna_homebound == true)
    assert(c2._yuna_travel == nil, "auto Flee without long follow must not start home travel")

    -- StopRetreat cancels "home" travel (via SurfaceOrder free).
    local c3, o3 = make_case(true, false)
    assert(c3._yuna_travel ~= nil and c3._yuna_travel.kind == "home")
    now = now + 2
    assert(Companion.SurfaceOrder(o3, "free") == true)
    assert(c3._yuna_travel == nil and not c3._yuna_bond.retreating, "StopRetreat/free must clear home travel")

    -- StopRetreat inside Flee opportunity path also clears "home" travel.
    local c4 = make_case(true, false)
    c4._yuna_bond.collar = { order = "follow", hunt = false, mode = "support", name = "Pudim" }
    c4._yuna_travel = nil
    c4._yuna_bond.retreating = nil
    c4._yuna_homebound = nil
    local delayed_tasks = {}
    c4.DoTaskInTime = function(_, secs, fn) table.insert(delayed_tasks, { secs = secs, fn = fn }); return { Cancel = noop } end
    local weak = entity("spider")
    weak.prefab = "spider"
    weak.IsValid = yes
    weak.components.health = { currenthealth = 100, maxhealth = 100, IsDead = no }
    weak.components.combat = { defaultdamage = 20, target = c4._yuna_duel_owner }
    c4._yuna_bond.collar.mode = "peace"
    c4:PushEvent("attacked", { attacker = weak, damage = 20 })
    assert(c4._yuna_travel ~= nil and c4._yuna_travel.kind == "home")

    GetTime, TUNING.YUNA_CATCOON_LONG_FOLLOW, AllPlayers, Ents = prev_time, prev_long, prev_players, prev_ents
    TheWorld.HasTag = prev_cave
    TheWorld._yuna_companions = nil
end
print("OK: 2.2.2-rc.11 auto-retreat Flee activates long-distance home travel and StopRetreat cancels it")

-- 2.2.2-rc.12 defaults: CATCOON_LONG_FOLLOW="medium" and KEY_HUD_RESET="KEY_F7" (including nil upgrade fallback).
do
    assert(TUNING.YUNA_CATCOON_LONG_FOLLOW == true and TUNING.YUNA_CATCOON_ROUTE_SPEED == "medium",
        "default config must enable medium long-distance routes")
    assert(TUNING.YUNA_HUD_RESET_KEY == "KEY_F7", "default HUD reset key must be KEY_F7")
    -- Verify modmain.lua fallback logic treats nil as medium/KEY_F7 and respects explicit false/NONE.
    local src = assert(io.open("yuna_nekomimi/modmain.lua", "r")):read("*a")
    assert(src:find('if long_follow_cfg == nil then long_follow_cfg = "medium" end', 1, true),
        "modmain must default missing CATCOON_LONG_FOLLOW to medium")
    assert(src:find('if hud_reset_key == nil then hud_reset_key = "KEY_F7" end', 1, true),
        "modmain must default missing KEY_HUD_RESET to KEY_F7")
end
print("OK: 2.2.2-rc.12 defaults (medium long routes + KEY_F7 HUD reset)")

-- Simplified Chinese (zh-CN) parity & speech_yuna PO loader coverage.
do
    local L_z = require("yuna_strings")
    local prev_lang = L_z.language

    -- Verify every message and action key has non-empty strings across en, pt_BR, and zh,
    -- plus zh locale aliases normalize to "zh".
    L_z.SetLanguage("en")
    local en_msgs, en_acts = {}, {}
    for k, v in pairs(L_z) do if type(v) == "string" and k ~= "language" then en_msgs[k] = v end end
    for k, v in pairs(L_z.actions) do en_acts[k] = v end

    for _, alias in ipairs({ "zh", "zh_CN", "zh-cn", "zhr", "chs", "ZH_CN" }) do
        L_z.SetLanguage(alias)
        assert(L_z.language == "zh", "expected zh for alias " .. alias)
    end
    local msg_count, act_count = 0, 0
    for k, en_v in pairs(en_msgs) do
        local zh_v = L_z[k]
        assert(type(zh_v) == "string" and #zh_v > 0 and zh_v ~= en_v, "missing/untranslated zh message: " .. k)
        msg_count = msg_count + 1
    end
    for k, en_v in pairs(en_acts) do
        local zh_v = L_z.actions[k]
        assert(type(zh_v) == "string" and #zh_v > 0 and zh_v ~= en_v, "missing/untranslated zh action: " .. k)
        act_count = act_count + 1
    end
    assert(msg_count == 207 and act_count == 40, string.format("unexpected string counts: %d/%d", msg_count, act_count))

    -- Verify speech_yuna.lua in zh across all 3 paths: cached zh, cached zhr, and fresh Translator PO load.
    local old_lt, old_tr, old_lang_const, old_loc = LanguageTranslator, Translator, LANGUAGE, package.loaded["languages/loc"]
    local old_speech = package.loaded["speech_yuna"]
    local function reload_speech()
        package.loaded["speech_yuna"] = nil
        return require("speech_yuna")
    end

    -- 1) Cached zhr on LanguageTranslator
    LanguageTranslator = {
        languages = { zhr = true },
        GetTranslatedString = function(_, path, code)
            assert(code == "zhr")
            if path == "STRINGS.CHARACTERS.GENERIC.DESCRIBE.AXE" then return "rail斧头" end
            return ""
        end,
    }
    local sp_zhr = reload_speech()
    assert(sp_zhr.DESCRIBE.AXE == "rail斧头" and sp_zhr.ANNOUNCE_EAT.INVALID == "generic refusal")
    assert(sp_zhr.DESCRIBE.CATCOON == L_z.inspect_catcoon and sp_zhr.DESCRIBE.PONDFISH == L_z.inspect_fish)
    assert(sp_zhr.DESCRIBE_GENERIC == L_z.inspect_describe_generic)

    -- 2) Fresh Translator() loading LANGUAGE.CHINESE_S PO file
    local loaded_file, loaded_code
    LanguageTranslator = { languages = {} }
    LANGUAGE = { CHINESE_S = 22 }
    package.loaded["languages/loc"] = {
        GetStringFile = function(id)
            assert(id == 22)
            return "scripts/languages/chinese_s.po"
        end,
    }
    Translator = function()
        return {
            LoadPOFile = function(_, f, c) loaded_file, loaded_code = f, c end,
            GetTranslatedString = function(_, path, code)
                assert(code == "zh")
                if path == "STRINGS.CHARACTERS.GENERIC.DESCRIBE.AXE" then return "一把斧头。" end
                return nil
            end,
        }
    end
    local sp_fresh = reload_speech()
    assert(loaded_file == "scripts/languages/chinese_s.po" and loaded_code == "zh")
    assert(sp_fresh.DESCRIBE.AXE == "一把斧头。" and sp_fresh.ANNOUNCE_EAT.INVALID == "generic refusal")
    assert(sp_fresh.DESCRIBE.HOUND == L_z.inspect_hound and sp_fresh.DESCRIBE.MONSTERMEAT == L_z.inspect_monstermeat)

    LanguageTranslator, Translator, LANGUAGE, package.loaded["languages/loc"] = old_lt, old_tr, old_lang_const, old_loc
    package.loaded["speech_yuna"] = old_speech
    L_z.SetLanguage(prev_lang)
end
print("OK: Simplified Chinese (zh-CN) string parity and speech_yuna PO loader coverage")
