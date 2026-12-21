-- Register before the world initializes its map layers. The physical floor
-- has no surface art, snow, turf or minimap layer. Only visitors draw it.
if not GLOBAL.WORLD_TILES.YUNA_BURROW then
    AddTile("YUNA_BURROW", "LAND", { ground_name = "Yuna Burrow" }, {
        name = "dirt",
        noise_texture = "Ground_noise_dirt",
        runsound = "dontstarve/movement/run_dirt",
        walksound = "dontstarve/movement/walk_dirt",
        isinvisibletile = true,
        nogroundoverlays = true,
        cannotbedug = true,
    })
end
