World :: struct {
    terrain: Terrain;
    sun: Sun;
    
    storage: Entity_Storage;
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
    destroy_all_entities(*world.storage);
    destroy_terrain(*world.terrain);
}

update_world :: (world: *World, dt: float) {
    for *world.storage.entities {
        if (it.flags & .MOVABLE) != 0 {
            it.previous_position = it.position;
            move_entity(world, it, dt);
        }
    }
}

build_village :: (world: *World) {
    terrain := *world.terrain;

    add_hill(terrain, .{20, 20}, 4.0, 6.0);
    add_hill(terrain, .{30, 25}, 2.0, 5.0);
    add_hill(terrain, .{45, 40}, -3.0, 8.0);

    tree_id := spawn_entity(*world.storage, make_tree(.{20, 20}));
    spawn_entity(*world.storage, make_house(.{40, 30}));
    
    lamp_id := spawn_entity(*world.storage, make_lamp(.{40, 40}));
    switch_id := spawn_entity(*world.storage, make_switch(.{50, 50}, lamp_id));
    
    ezh := make_character(.{35, 30}, "Ezh");
    ezh.target = lamp_id;
    array_add(*ezh.actions, .{ .MOVING, switch_id });
    array_add(*ezh.actions, .{ .INTERACTING, switch_id });
    array_add(*ezh.actions, .{ .MOVING, tree_id });
    
    spawn_entity(*world.storage, ezh);
}

can_move_to :: (world: *World, entity: *Entity, position: Vector2) -> bool {
    bounds := entity_bounds(entity.kind, position);
    
    if !is_terrain_walkable(*world.terrain, bounds) return false;
    
    for *world.storage.entities {
       if it.id == entity.id continue;
       if (it.flags & .COLLIDABLE) == 0 continue;

       other := entity_bounds(it.kind, it.position);
       if CheckCollisionRecs(bounds, other) return false;
    }

    return true;
}
