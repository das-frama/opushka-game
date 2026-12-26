World :: struct {
    terrain: Terrain;
    sun: Sun;
    
    storage: Entity_Storage;
}

Sun :: struct {
    azimuth := 45.0;
    elevation := 35.0;

    ambient := 0.65;
    diffuse := 0.75;
}

init_world :: (world: *World) {
    init_terrain(*world.terrain, 96, 72);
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

build_village :: (world: *World, assets: *Asset_Catalog) {
    storage := *world.storage;

    birch_01  := find_model_id(assets, "birch_01.glb");
    birch_02  := find_model_id(assets, "birch_02.glb");
    spruce_01 := find_model_id(assets, "spruce_01.glb");
    house_01  := find_model_id(assets, "house_01.glb");
    lamp_01   := find_model_id(assets, "lamp_01.glb");
    switch_01 := find_model_id(assets, "switch_01.glb");

    spawn_entity(storage, make_tree(.{20, 20}, birch_01));
    spawn_entity(storage, make_tree(.{25, 20}, birch_02));
    spawn_entity(storage, make_tree(.{30, 20}, spruce_01));

    spawn_entity(storage, make_house(.{40, 30}, house_01));
    spawn_entity(storage, make_house(.{50, 30}, house_01));
    
    lamp_id := spawn_entity(storage, make_lamp(.{50, 40}, lamp_01));
    spawn_entity(storage, make_switch(.{55, 40}, lamp_id, switch_01));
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
