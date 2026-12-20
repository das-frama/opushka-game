Tile_Kind :: enum u8 {
    GRASS;
    DIRT;
    WATER;
    SAND;
    BRIDGE;
}

GRASS_COLOR  :: Color.{120, 140,  88, 255};
DIRT_COLOR   :: Color.{181, 154, 112, 255};
WATER_COLOR  :: Color.{ 80, 125, 137, 255};
SAND_COLOR   :: Color.{204, 184, 139, 255};
BRIDGE_COLOR :: Color.{140, 140, 140, 255};
ROCK_COLOR   :: Color.{180, 180, 180, 255};

World :: struct {
    width, height: int;

    terrain: []Tile_Kind;
    heights: []float;
    
    entities: [..]Entity;
    
    next_entity_id: u32 = 1;
}

tile_index :: inline (world: *World, x: int, y: int) -> int {
    return y * world.width + x;
}

world_to_tile :: inline (pos: Vector2) -> Vector2i {
    return .{ xx floor(pos.x / TILE_SIZE), xx floor(pos.y / TILE_SIZE) };
}

tile_to_world :: inline (tile: Vector2i) -> Vector2 {
    return .{ xx (tile.x * TILE_SIZE), xx (tile.y * TILE_SIZE) };
}

init_world :: (world: *World) {
    world.width = 64;
    world.height = 40;
    world.terrain = NewArray(world.width * world.height, Tile_Kind);
    world.heights = NewArray((world.width + 1) * (world.height + 1), float);
}

destroy_world :: (world: *World) {
    array_free(world.terrain);
    array_free(world.entities);
}

update_world :: (world: *World, dt: float) {
    for *world.entities {
        if (it.flags & .MOVABLE) != 0 {
            move_entity(world, it, dt);
        }
    }
}

build_village :: (world: *World) {
    for *world.terrain {
        it.* = .GRASS;
    }

    for y: 0 .. world.height - 1 {
        for x : 42 .. 45 {
            world.terrain[y * world.width + x] = .WATER;
        }
    }

    for y: 19 .. 21 {
        for x : 0 .. 41 {
            world.terrain[y * world.width + x] = .DIRT;
        }
        for x : 42 .. 45 {
            world.terrain[y * world.width + x] = .BRIDGE;
        }
        for x : 46 .. world.width-1 {
            world.terrain[y * world.width + x] = .DIRT;
        }
    }

    // Деревья.
    build_trees(world);

    // Камни.
    build_rocks(world);

    // Дома.
    spawn_entity(world, make_house(.{200,200}));

    // Переключатель и лампа
    lamp_a := spawn_entity(world, make_lamp(.{250, 300}));
    lamp_b := spawn_entity(world, make_lamp(.{350, 300}));
    
    spawn_entity(world, make_switch(.{300, 300}, lamp_a));
}

is_tile_walkable :: (world: *World, x: int, y: int) -> bool {
    if x < 0 || x >= world.width  return false;
    if y < 0 || y >= world.height return false;
    
    index := tile_index(world, x, y);
    return world.terrain[index] != .WATER;
}

is_terrain_walkable :: (world: *World, bounds: Rectangle) -> bool {
    x_min : s32 = xx floor(bounds.x / TILE_SIZE);
    x_max : s32 = xx (ceil((bounds.x + bounds.width) / TILE_SIZE) - 1);
    y_min : s32 = xx floor(bounds.y / TILE_SIZE);
    y_max : s32 = xx (ceil((bounds.y + bounds.height) / TILE_SIZE) - 1);

    for y : y_min .. y_max {
        for x : x_min .. x_max {
            if !is_tile_walkable(world, x, y) return false;
        }
    }

    return true;
}

can_move_to :: (world: *World, entity: *Entity, position: Vector2) -> bool {
    bounds := entity_bounds(entity.kind, position);
    
    if !is_terrain_walkable(world, bounds) return false;
    
    for *world.entities {
       if it.id == entity.id continue;
       if (it.flags & .COLLIDABLE) == 0 continue;

       other := entity_bounds(it.kind, it.position);
       if CheckCollisionRecs(bounds, other) return false;
    }

    return true;
}

build_trees :: (world: *World) {
    spacing :: 100;
    jitter  :: 40;
    
    max_x := (world.width * TILE_SIZE / spacing) - 1;
    max_y := (world.height * TILE_SIZE / spacing) - 1;
    
    for y: 0 .. max_y {
        for x: 0 .. max_x {
            if random_get_zero_to_one() >= 0.6 continue; 

            position := Vector2.{
                xx (x * spacing + spacing / 2 + random_get_within_range(-jitter, jitter)),
                xx (y * spacing + spacing / 2 + random_get_within_range(-jitter, jitter)),
            };

            spawn_entity(world, make_tree(position));
        }
    
    }
}

build_rocks :: (world: *World) {
    spacing :: 100;
    jitter  :: 80;
    
    max_x := (world.width * TILE_SIZE / spacing) - 1;
    max_y := (world.height * TILE_SIZE / spacing) - 1;
    
    for y: 0 .. max_y {
        for x: 0 .. max_x {
            if random_get_zero_to_one() >= 0.6 continue; 

            position := Vector2.{
                xx (x * spacing + spacing / 2 + random_get_within_range(-jitter, jitter)),
                xx (y * spacing + spacing / 2 + random_get_within_range(-jitter, jitter)),
            };

            spawn_entity(world, .{
                kind = .ROCK,
                position = position,
            });
        }
    
    }
}

tile_in_bounds :: inline (world: *World, x: int, y: int) -> bool {
    return x >= 0 && x < world.width && y >= 0 && y < world.height;
}