local MoleBurrow = {}

-- Event callbacks receive the source item as their first argument.
local function ItemTaken(item)
    local exit = item._yuna_mole_stock
    if exit and exit.mole_stock[item] then
        exit.mole_stock[item] = nil
        item._yuna_mole_stock = nil
        exit:RemoveEventCallback("onputininventory", ItemTaken, item)
        exit:RemoveEventCallback("onremove", ItemTaken, item)
    end
end

local function WatchItem(exit, item)
    exit.mole_stock[item] = true
    item._yuna_mole_stock = exit
    exit:ListenForEvent("onputininventory", ItemTaken, item)
    exit:ListenForEvent("onremove", ItemTaken, item)
end

local function RevealStock(exit)
    exit.mole_stock_task = nil
    if exit.closing or not exit.hole:IsValid() then return end
    local inventory = exit.hole.components.inventory
    for slot = 1, inventory.maxslots do
        local item = inventory.itemslots[slot]
        if item then
            local angle = slot * 2.39996
            local radius = .5 + (slot % 5) * .18
            local pt = Vector3(exit.cx + exit.plan.nx + math.cos(angle) * radius, 0,
                exit.cz + exit.plan.nz + math.sin(angle) * radius)
            local dropped = inventory:DropItem(item, true, false, pt, true)
            if dropped and dropped:IsValid() then WatchItem(exit, dropped) end
        end
    end
end

function MoleBurrow.Open(exit)
    exit.mole_stock = {}
    -- The mole can deposit ore on the surface while somebody is below.
    -- Wait for the native GiveItem call to finish before moving it.
    exit:ListenForEvent("itemget", function()
        if not exit.closing and not exit.mole_stock_task then
            exit.mole_stock_task = exit:DoTaskInTime(0, RevealStock)
        end
    end, exit.hole)
    RevealStock(exit)
end

local function IsLooseStock(exit, item, inside)
    return item:IsValid() and not item:IsInLimbo() and item.components.inventoryitem
        and not item.components.inventoryitem:IsHeld() and inside(exit, item)
end

function MoleBurrow.RestoreStock(exit, inside)
    if not exit.mole_stock then return end
    local hole = exit.hole
    local inventory = not exit.dug and hole and hole:IsValid() and hole.components.inventory
    for item in pairs(exit.mole_stock) do
        ItemTaken(item)
        if inventory and IsLooseStock(exit, item, inside) and inventory:CanAcceptCount(item) > 0 then
            inventory:GiveItem(item)
        end
    end
end

function MoleBurrow.SaveStock(exit, data, refs, inside)
    if not exit.mole_stock then return end
    data.mole_stock = {}
    for item in pairs(exit.mole_stock) do
        if IsLooseStock(exit, item, inside) then
            table.insert(data.mole_stock, item.GUID)
            table.insert(refs, item.GUID)
        end
    end
end

function MoleBurrow.LoadStock(exit, ents, stock)
    if not stock then return end
    exit.mole_stock = {}
    for _, guid in ipairs(stock) do
        local item = ents[guid] and ents[guid].entity
        if item then WatchItem(exit, item) end
    end
end

return MoleBurrow
