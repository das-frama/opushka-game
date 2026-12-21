World :: struct {
    terrain: Terrain;
    sun: Sun;
    
    entities: [..]Entity;
    next_entity_id: u32 = 1;
}

Sun :: struct {
    azimuth := 45.0;
    elevation := 35.0;

    ambient := 0.45;
    diffuse := 0.35;
}

init_world :: (world: *World) {
    init_terrain(*world.terrain, 96, 72);
    build_village(world);
    build_terrain_mesh(*world.terrain);
}

destroy_world :: (world: *World) {
    array_free(world.entities);
    destroy_terrain(*world.terrain);
}

update_world :: (world: *World, dt: float) {
    for *world.entities {
        if (it.flags & .MOVABLE) != 0 {
            move_entity(world, it, dt);
        }
    }
}

build_village :: (world: *World) {
    terrain := *world.terrain;

    add_hill(terrain, .{20, 20}, 4.0, 6.0);
    add_hill(terrain, .{30, 25}, 2.0, 5.0);
    add_hill(terrain, .{45, 40}, -3.0, 8.0);

    array_add(*world.entities, make_tree(.{20, 20}));
    array_add(*world.entities, make_house(.{40, 30}));
}

can_move_to :: (world: *World, entity: *Entity, position: Vector2) -> bool {
    bounds := entity_bounds(entity.kind, position);
    
    if !is_terrain_walkable(*world.terrain, bounds) return false;
    
    for *world.entities {
       if it.id == entity.id continue;
       if (it.flags & .COLLIDABLE) == 0 continue;

       other := entity_bounds(it.kind, it.position);
       if CheckCollisionRecs(bounds, other) return false;
    }

    return true;
}
