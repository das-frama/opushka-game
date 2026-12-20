World :: struct {
    terrain: Terrain;
    
    entities: [..]Entity;
    next_entity_id: u32 = 1;
}

init_world :: (world: *World) {
    init_terrain(*world.terrain, 96, 72);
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
