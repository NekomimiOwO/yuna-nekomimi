-- Shared between the authoritative floor and client-only scenery. No global RNG.
local Layout = {}

function Layout.Seed(x, z)
    -- Quantize so the save file's millimetre rounding cannot reshuffle a nest.
    local ix = math.floor(x * 10 + .5)
    local iz = math.floor(z * 10 + .5)
    return ((ix + 40000) * 65537 + iz + 40000) % 2147483646 + 1
end

function Layout.Random(seed)
    return function(limit)
        seed = (seed * 48271) % 2147483647
        if limit then return 1 + seed % limit end
        return seed / 2147483647
    end
end

local sides = { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 } }

local function MakeCatcoonLayout(seed)
    local quarter = Layout.Random(seed)(4)
    local dx, dz = sides[quarter][1], sides[quarter][2]
    local cells, grid = {}, {}
    -- A short three-tile trunk with a narrow, tapered sleeping end.
    for x = -1, 1 do
        for z = -1, 1 do
            if x ~= -1 or z == 0 then
                local u, v = dx*x - dz*z, dz*x + dx*z
                cells[#cells + 1] = { x = u, z = v, kind = "DIRT" }
                grid[u*10 + v] = true
            end
        end
    end
    return { cells = cells, grid = grid, sides = sides, floorbank = "yuna_catcoon_floor",
        flooranim = "stump_"..quarter, nx = -3.85*dx, nz = -3.85*dz }
end

function Layout.Make(seed, catcoonden)
    if catcoonden then return MakeCatcoonLayout(seed) end
    local pick = Layout.Random(seed)
    local theme = pick(3)
    local cells, grid = {}, {}
    local function add(x, z, kind)
        cells[#cells + 1] = { x = x, z = z, kind = kind }
        grid[x * 10 + z] = true
    end
    for x = -1, 1 do
        for z = -1, 1 do
            add(x, z, (x == 0 and z == 0 or pick(3) ~= 1) and "DIRT" or
                ({ "SAVANNA", "MUD", "CAVE" })[theme])
        end
    end
    -- The first alcove always holds the bed. Offset side passages leave a clear
    -- central patch for landing, chasing the resident and setting a trap.
    local first = pick(4)
    local count = 1 + pick(2)
    local nest = sides[first]
    -- The drawing is indexed by the first passage and the side of each spur.
    -- Consume exactly the same random values so old saves keep their shape.
    local flooranim = "den_"..first.."_"
    for i = 1, count do
        local d = sides[1 + (first + i - 2) % 4]
        local x, z = 2 * d[1], 2 * d[2]
        add(x, z, i == 1 and "SAVANNA" or "DIRT")
        if pick(2) == 1 then
            local sign = pick(2) == 1 and 1 or -1
            add(x + sign * d[2], z + sign * d[1], "CAVE")
            flooranim = flooranim..(sign < 0 and "1" or "2")
        else
            flooranim = flooranim.."0"
        end
    end
    -- Match bank_for in draw_yuna_burrow.py. Each build fits on one atlas.
    local bank = "yuna_burrow_floor"
    if count == 3 then
        bank = bank..(flooranim:sub(-2, -2) == "0" and "_b" or "_c")
    end
    return { cells = cells, grid = grid, theme = theme, flooranim = flooranim, floorbank = bank,
        nx = nest[1] * 7.2, nz = nest[2] * 7.2, sides = sides }
end

return Layout
