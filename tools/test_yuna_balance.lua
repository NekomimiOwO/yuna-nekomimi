-- Run from the project root with Lua 5.1. No game files are modified.
package.path = "yuna_nekomimi/scripts/?.lua;" .. package.path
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
    return {value=function(self) return self.v end, set=function(self,v) self.v=v end}
end
net_bool, net_entity, net_tinybyte, net_ushortint = net, net, net, net
net_byte, net_string, net_uint = net, net, net
FRAMES=1/30
State, TimeEvent, FlattenTree, Vector3 = id, noop, id, noop
function EventHandler(name,fn) return {name=name,fn=fn} end
function Asset(kind,path) return {kind=kind,path=path} end
TheNet={ IsDedicated=yes, GetServerGameMode=function() return "survival" end }
TheWorld={ ismastersim=true, state={phase="day",isday=true}, HasTag=no }
EQUIPSLOTS={HEAD=1,HANDS=2,BODY=3,YUNA_SPIRIT_BELL="yuna_spirit_bell"}
TUNING={GAMEMODE_STARTING_ITEMS={DEFAULT={}},WILSON_HUNGER_RATE=75/480,
        YUNA_QUAD_SPEED_MULT=1.4,YUNA_QUAD_HUNGER_MULT=1.15}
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
        AnimState={OverrideSymbol=noop,ClearOverrideSymbol=noop,SetDeltaTimeMultiplier=noop,PlayAnimation=noop,PushAnimation=noop},
        IsInLimbo=no,watched={},ClearBufferedAction=noop,StopBrain=noop,RestartBrain=noop,Show=noop,
        GetDistanceSqToInst=function(self) return self.dist or 0 end}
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
local function create(data,ghost,item_charge)
    local p=entity("yuna")
    table.insert(AllPlayers,p)
    if ghost then p:AddTag("playerghost") end
    local c=p.components
    c.moisture={waterproofnessmodifiers=modifiers()}
    c.eater={SetOnEatFn=noop}
    c.combat={externaldamagemultipliers=modifiers(),externaldamagetakenmultipliers=modifiers(),
        SetDefaultDamage=function(self,n)self.damage=n end,SetAttackPeriod=noop}
    p.GetPosition=function() return { Get=function()return 0,0,0 end } end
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
near(c.combat.damage*c.combat.externaldamagemultipliers.v,40.8)
player:SetYunaQuadruped(false,false)
local dish=entity("fishsticks")
dish:AddTag("preparedfood")
local mod=c.eater.custom_stats_mod_fn
local h,f,s=mod(player,40,37.5,5,dish)
assert(h==50 and f==37.5 and s==5)
assert(mod(player,8,10,0,entity("fish"))==8)
assert(mod(player,-20,18,-15,entity("monstermeat"))==-20)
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
confirm(player)
assert(bones.removed and not charged(player) and c.health.currenthealth==1)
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
assert(c.health:GetMaxWithPenalty()==15 and c.sanity:GetMaxWithPenalty()==15)
assert(c.health.currenthealth==1 and c.hunger.current==45 and c.sanity.current==15)
assert(c.health.penalty==.25 and player._yuna_exhaustion:value()==300)
local blocked=die(player)
assert(not Bell.TryReturn(player,blocked))
now=150
tick(player,1)
assert(c.health.maxhealth==150 and c.sanity.max==150 and c.hunger.max==150)
assert(c.health:GetMaxWithPenalty()==83 and c.sanity:GetMaxWithPenalty()==83)
assert(Bell.Ceiling(150,150,true)==98)
assert(c.health.currenthealth==1 and c.hunger.current==45 and c.sanity.current==15)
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
local pet=animal(55,100)
reloaded:SetYunaMana(50)
Spirit.Possess(reloaded,0,pet)
assert(reloaded._projection.ghost_mode and reloaded._projection.animal==pet)
tick(reloaded,5)
near(reloaded:GetYunaMana(),46.5)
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
near(reloaded.components.sanity:GetMaxWithPenalty(),15)
print("OK: no mana emergency, fixed bases, 10/30/10% caps, 150 s save/load, ghost possession, retry at exactly 300 s")
local q=create()
local inv=q.components.inventory
spend_charge(q)
q:SetYunaMana(49)
Skills.ToggleMeditate(q,true)
assert(not q._yuna_ritual and inv.fuel==1)
q:SetYunaMana(100)
Skills.ToggleMeditate(q)
assert(q._yuna_meditating and not q._yuna_ritual)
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
assert(x.components.hunger.current==45 and x.components.sanity.current==15)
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
    assert(stats.health.currenthealth==15 and stats.hunger.current==45 and stats.sanity.current==15)
    stats.hunger:DoDelta(-5)
    stats.sanity:DoDelta(-2)
    now=now+150
    Bell.Tick(patient)
    assert(stats.health.currenthealth==15 and stats.hunger.current==40 and stats.sanity.current==13)
    stats.health.penalty=.25
    stats.sanity:DoDelta(200)
    stats.hunger:DoDelta(200)
    assert(stats.sanity.current==83 and stats.hunger.current==98)
    now=now+150
    Bell.Tick(patient)
    near(stats.health:GetMaxWithPenalty(),112.5)
    assert(stats.sanity.current==83 and stats.hunger.current==98)
    stats.hunger:DoDelta(200)
    stats.sanity:DoDelta(200)
    assert(stats.sanity.current==150 and stats.hunger.current==150)
end
print("OK: legacy hunger, recovery without refill, gain limits and existing penalties")
-- Exercise the same callbacks registered by modmain, with host input.
local pt = YUNA_TEST_PT == true
local env=setmetatable({locale=pt and "pt_BR" or "en"},{__index=_G})
setfenv(assert(loadfile("yuna_nekomimi/modinfo.lua")),env)()
local cfg={}
for _,v in ipairs(env.configuration_options) do cfg[v.name]=v.default end
assert(env.name==(pt and "Yuna - Gata Espiritual" or "Yuna - The Nekomimi"))
assert(env.version=="1.9.15" and cfg.YUNA_LANGUAGE=="en" and cfg.CLAW_DAMAGE==27.2 and cfg.NIGHT_VISION_MODE=="quad")
if pt then cfg.YUNA_LANGUAGE="pt_BR" end
GLOBAL=_G
STRINGS=setmetatable({}, {__index=function(t,k) t[k]={} return t[k] end})
AddMinimapAtlas,AddModCharacter,modimport,AddComponentPostInit,AddStategraphState=noop,noop,noop,noop,noop
local component_hooks={}
function AddComponentPostInit(name,fn) component_hooks[name]=fn end
function AddBrainPostInit(name,fn) assert((name=="rabbitbrain" or name=="molebrain" or name=="catcoonbrain") and type(fn)=="function") end
local widget_hooks,graph_hooks={},{}
function AddStategraphPostInit(name,fn) graph_hooks[name]=fn end
function AddClassPostConstruct(name,fn) widget_hooks[name]=fn end
STRINGS.CHARACTERS.GENERIC={DESCRIBE={}}
local rpc, hooks, inputs = {}, {}, {}
MOD_RPC={yuna={meditate="meditate"}}
function GetModConfigData(name) return cfg[name] end
function AddModRPCHandler(mod,name,fn) rpc[name]=fn end
function AddPrefabPostInit(prefab,fn) hooks[prefab]=fn end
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
    assert(name=="yuna_spirit_bell" and config.builder_tag=="yuna")
    assert(tech==TECH.NONE and filters[1]=="MAGIC" and config.image=="yuna_spirit_bell.tex")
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
function AddComponentAction(category,component,fn)
    assert(category=="SCENE" and component=="yuna_passage")
    scene_action=fn
end
function AddAction(name,label,fn)
    ACTIONS[name]={id=name,str=label,fn=fn}
    return ACTIONS[name]
end
ActionHandler,AddStategraphActionHandler=id,noop
dofile("yuna_nekomimi/modmain.lua")
assert(TUNING.YUNA_NIGHT_VISION_MODE=="quad")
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
    assert(rmb[1].str == (pt and "Entrar no tronco" or "Enter stump"))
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
    assert(ACTIONS.YUNA_OPEN_DEN.str == (pt and "Abrir para visitantes" or "Open for guests"))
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
    assert(ACTIONS.YUNA_ENTER_DEN.str == (pt and "Entrar" or "Enter"))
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
    assert(cam.dist==18 and not cam.ctrl and cam.gain==3)
    -- Native FocalPoint:StopFocusSource resets defaults after X or losing a vessel.
    for i=1,3 do
        cam.dist,cam.ctrl,cam.gain=30,true,1
        for _,fn in pairs(cam.listeners) do fn(0) end
        assert(cam.dist==18 and not cam.ctrl)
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
    assert(exit._scenery and exit._scenery~=props and cam.dist==16 and not cam.ctrl)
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
assert(lang.language==(pt and "pt_BR" or "en"))
assert(STRINGS.CHARACTER_TITLES.yuna==(pt and "Yuna - Gata Espiritual" or "Yuna - The Nimble Nekomimi"))
assert(STRINGS.CHARACTER_NAMES.yuna=="Yuna" and STRINGS.NAMES.YUNA=="Yuna")
assert(STRINGS.CHARACTERS.YUNA.DESCRIBE.FISH==lang.inspect_fish)
assert(STRINGS.CHARACTERS.YUNA.DESCRIBE.YUNA_SPIRIT_BELL==lang.bell_yuna)
assert(lang.actions.howl==(pt and "Uivo" or "Howl"))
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
    local torso
    y.AnimState.OverrideSymbol=function(_,symbol,build,value)
        if symbol=="torso" then torso=value end
    end
    y.AnimState.ClearOverrideSymbol=function(_,symbol)
        if symbol=="torso" then torso=nil end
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
end
spend_charge(ThePlayer)
inputs[KEY_V]()
assert(sent==1 and ThePlayer._yuna_meditating and not ThePlayer._yuna_ritual)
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
assert(hud.exhaustion.str==(pt and "Exaustão\n5:00" or "Exhaustion\n5:00"))
near(hud.frozen_health.fraction,.1)
near(hud.frozen_hunger.fraction,.3)
near(hud.frozen_sanity.fraction,.1)
assert(hud.frozen_hunger.visible)
ThePlayer._yuna_exhaustion:set(0)
hud:OnUpdate(.03)
assert(hud.exhaustion.str=="")
assert(not hud.frozen_health.visible and not hud.frozen_sanity.visible and not hud.frozen_hunger.visible)
print("OK: local HUD refresh and three exhaustion overlays without a net dirty event")

-- Validate the recipe and the inventory requirements through the normal controls.
local recipe=assert(bell_recipe)
assert(STRINGS.NAMES.YUNA_SPIRIT_BELL==(pt and "Guizo Espiritual" or "Spirit Bell"))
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
assert(speech==(pt and "Preciso do Guizo Espiritual no inventário." or "I need my Spirit Bell in my inventory."))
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
Skills.ToggleMeditate(missing,true)
assert(missing._yuna_ritual and speech==(pt and "Carregando o guizo..." or "Charging my bell..."))
-- Dropping the bell before the ritual ends spends neither mana nor ingredients.
missing.components.inventory.itemslots[1]=nil
missing._yuna_ritual.fn(missing)
assert(ground.components.finiteuses:GetUses()==0 and missing:GetYunaMana()==75)
assert(missing.components.inventory.fuel==1)

missing.components.inventory:GiveItem(ground)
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
y.sg.HasStateTag=function(_,tag)return tag=="attack" end
tick(y,5)
near(y:GetYunaStamina(),94.5)
assert(y._yuna_stamina_rate:value()==3)
y.sg.HasStateTag=function(_,tag)return tag=="moving" end
tick(y,5)
near(y:GetYunaStamina(),89)
assert(y._yuna_stamina_rate:value()==4)
y.sg.HasStateTag=no
y:SetYunaStamina(.1)
tick(y,1)
assert(y:GetYunaStamina()==0 and not eyes.on and not y:HasTag("yuna_quadruped"))
assert(damage_taken.v==nil and y.components.combat.externaldamagemultipliers.v==nil)
tick(y,1)
near(y:GetYunaStamina(),1.5)
TheWorld=original
print("OK: +15% combat damage taken only in feral stance, stamina drain while stationary and complete undo when depleted")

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

-- Only a guaxinim in an active possession skips the stock hiss.
local original_hisses=0
local cat_graph={states={hiss={onenter=function() original_hisses=original_hisses+1 end}}}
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
cat.sg:GoToState("hit")
assert(cat.sg.currentstate.name=="hit")
Spirit.Drive(pilot_cat,cs.seq,0)
cs.task.fn(pilot_cat)
assert(cat.components.locomotor.angle==0)
Spirit.Return(pilot_cat,false)
assert(cat._yuna_pilot==nil)
cat.sg:GoToState("hiss")
assert(original_hisses==2 and cat.sg.currentstate.name=="hiss")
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
end
print("OK: grounded bird, manual flight, landing, fright and release")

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
    pilot._yuna_dodge_cd=now+1.5
    dog.components.combat.next_hit=now+2
    trip.task.fn(pilot)
    assert(pilot._yuna_attack_time:value()==20 and pilot._yuna_blink_time:value()==15)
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
    assert(bar.special.number.str=="4.0" and bar.blink.number.str=="1.5")
    now=now+2
    trip.task.fn(pilot)
    bar:Refresh()
    assert(bar.special.shade.texture=="yuna_shade8.tex" and bar.blink.shade.hidden)
    now=now+2
    trip.task.fn(pilot)
    bar:Refresh()
    assert(bar.special.shade.hidden and bar.special.number.str=="")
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
    assert(bar.special.icon.texture=="yuna_generic.tex" and bar.special.label.str==(pt and "Especial" or "Special"))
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
    near(pilot:GetYunaMana(),mana-10)
    near(pilot._yuna_dodge_cd,now+1.5)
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
    yuna.components.playercontroller={RemotePausePrediction=function(_,frames)
        assert(frames==0)
        prediction_updates=prediction_updates+1
    end}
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
    assert(yuna._yuna_dodge_cd==nil and yuna:GetYunaMana()==mana and trails==0)
    blocked=false
    yuna:AddTag("yuna_quadruped")
    yuna.sg.currentstate.name="yuna_feral_run"
    Skills.Dodge(yuna,0)
    near(yuna.worldx,5.5)
    assert(yuna.sg.currentstate.name=="yuna_feral_run" and yuna:HasTag("yuna_quadruped"))
    assert(health.invincible and trails==1 and prediction_updates==1)
    near(yuna:GetYunaMana(),mana-10)
    near(yuna._yuna_dodge_cd,now+1.5)
    local protection=yuna._yuna_blink_protection
    near(protection.blink_iframe_task.delay,.4)
    protection.blink_iframe_task.fn(yuna)
    assert(health.invincible and protection.blink_iframe_task==nil)
    TheWorld.Map,SpawnPrefab,DEGREES=old_map,old_spawn,old_degrees
    IsTeleportingPermittedFromPointToPoint,Vector3=old_teleport,old_vector
end
print("OK: the player's blink keeps the feral run, checks obstructions and teleport limits, and retains existing invincibility")
