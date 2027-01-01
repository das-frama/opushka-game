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

build_village :: (world: *World, prefabs: *Prefab_Catalog) {
    birch := find_prefab(prefabs, "birch_01");
    birch2 := find_prefab(prefabs, "birch_02");
    spruce := find_prefab(prefabs, "spruce_01");
    house := find_prefab(prefabs, "house_01");
    lamp := find_prefab(prefabs, "lamp_01");
    switch := find_prefab(prefabs, "switch_01");

    spawn_prefab(world, birch, .{ 20, 20 });
    spawn_prefab(world, birch2, .{ 25, 20 });
    spawn_prefab(world, spruce, .{ 30, 20 });

    spawn_prefab(world, house, .{ 40, 30 });
    spawn_prefab(world, house, .{ 50, 30 });

    lamp_id := spawn_prefab(world, lamp, .{ 50, 40 });
    switch_id := spawn_prefab(world, switch, .{ 55, 40 });

    switch_entity := find_entity(*world.storage, switch_id);
    switch_entity.target = lamp_id;
}

can_move_to :: (world: *World, entity: *Entity, position: Vector2) -> bool {
    bounds := entity_bounds(entity, position);

    if !is_terrain_walkable(*world.terrain, bounds) return false;

    return is_area_free(world, bounds, entity.id);
}

is_area_free :: (world: *World, bounds: Rectangle, ignore: Entity_ID = INVALID_ENTITY_ID) -> bool {
    for *world.storage.entities {
        if it.id == ignore continue;
        if (it.flags & .COLLIDABLE) == 0 continue;

        other := entity_bounds(it, it.position);
        if CheckCollisionRecs(bounds, other) return false;
    }

    return true;
}

entity_world_position :: inline (terrain: *Terrain, entity: *Entity, alpha: float) -> Vector3 {
    return terrain_position(terrain, interpolated_position(entity, alpha));
}