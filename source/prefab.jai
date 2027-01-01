Prefab_ID :: #type,distinct s32;

INVALID_PREFAB_ID :: cast(Prefab_ID) -1;

Prefab :: struct {
    label: string;
    prototype: Entity;
}

Prefab_Catalog :: struct {
    prefabs: [..] Prefab;
}

register_game_prefabs :: (catalog: *Prefab_Catalog, assets: *Asset_Catalog) {
    register_prefab(catalog, "house_01", .{
        kind = .DECOR,
        name = "House",
        flags = .PERSISTENT | .COLLIDABLE,
        model_id = find_model_id(assets, "house_01.glb"),
        collision_size = .{ 1.0, 1.0 },
    });
    register_prefab(catalog, "lamp_01", .{
        kind = .LAMP,
        name = "Lamp",
        flags = .PERSISTENT | .COLLIDABLE | .INSPECTABLE,
        model_id = find_model_id(assets, "lamp_01.glb"),
        collision_size = .{ 0.6, 0.6 },
    });
    register_prefab(catalog, "switch_01", .{
        kind = .SWITCH,
        name = "Switch",
        flags = .PERSISTENT | .COLLIDABLE | .INSPECTABLE | .INTERACTABLE,
        model_id = find_model_id(assets, "switch_01.glb"),
        collision_size = .{ 0.3, 0.3 },
    });
    register_prefab(catalog, "birch_01", .{
        kind = .DECOR,
        name = "Birch 01",
        flags = .PERSISTENT | .COLLIDABLE,
        model_id = find_model_id(assets, "birch_01.glb"),
        collision_size = .{ 0.4, 0.4 },
    });
    register_prefab(catalog, "birch_02", .{
        kind = .DECOR,
        name = "Birch 02",
        flags = .PERSISTENT | .COLLIDABLE,
        model_id = find_model_id(assets, "birch_02.glb"),
        collision_size = .{ 0.4, 0.4 },
    });
    register_prefab(catalog, "spruce_01", .{
        kind = .DECOR,
        name = "Spruce 01",
        flags = .PERSISTENT | .COLLIDABLE,
        model_id = find_model_id(assets, "spruce_01.glb"),
        collision_size = .{ 0.4, 0.4 },
    });
}

register_model_prefabs :: (prefabs: *Prefab_Catalog, assets: *Asset_Catalog) {
    exists := NewArray(assets.models.count, bool,, allocator = temp);

    for prefabs.prefabs {
        exists[it.prototype.model_id] = true;
    }

    for *assets.models {
        if it_index == 0 continue;
        if !exists[it_index] {
            register_prefab(prefabs, it.path, .{
                kind = .DECOR,
                flags = .PERSISTENT,
                model_id = xx it_index,
                name = it.path,
            });
        }
    }
}

register_prefab :: (catalog: *Prefab_Catalog, label: string, prototype: Entity) {
    entity := clone_entity(prototype);
    entity.prefab_id = xx catalog.prefabs.count;

    array_add(*catalog.prefabs, .{
        label = copy_string(label),
        prototype = entity,
    });
}

destroy_prefabs :: (catalog: *Prefab_Catalog) {
    for *catalog.prefabs {
        free(it.label);
        free_entity_resources(*it.prototype);
    }
    array_free(catalog.prefabs);
}

find_prefab :: (catalog: *Prefab_Catalog, label: string) -> *Prefab {
    for *catalog.prefabs {
        if it.label == label return it;
    }

    return null;
}

spawn_prefab :: (world: *World, prefab: *Prefab, position: Vector2) -> Entity_ID {
    assert(prefab != null);

    entity := prefab.prototype;
    entity.position = position;

    return spawn_entity(*world.storage, entity);
}

apply_prefab :: (entity: *Entity, prefab: *Prefab) {
    p := *prefab.prototype;

    entity.prefab_id = p.prefab_id;
    entity.kind = p.kind;
    entity.flags = p.flags;
    entity.model_id = p.model_id;
    entity.collision_size = p.collision_size;
    entity.collision_offset = p.collision_offset;
    entity.speed = p.speed;
}

get_prefab :: (catalog: *Prefab_Catalog, id: Prefab_ID) -> *Prefab {
    index := cast(int) id;
    if index < 0 || index >= catalog.prefabs.count return null;

    return *catalog.prefabs[index];
}