Prefab :: struct {
    label: string;
    prototype: Entity;
}

Prefab_Catalog :: struct {
    prefabs: [..] Prefab;
}

init_prefabs :: (catalog: *Prefab_Catalog, assets: *Asset_Catalog) {
    birch := find_model_id(assets, "birch_01.glb");
    spruce := find_model_id(assets, "spruce_01.glb");

    register_prefab(catalog, "Берёзка", make_tree(.{}, birch));
    register_prefab(catalog, "Ёлочка", make_tree(.{}, spruce));
}

register_prefab :: (catalog: *Prefab_Catalog, label: string, prototype: Entity) {
    array_add(*catalog.prefabs, .{ label, prototype });
}

destroy_prefabs :: (catalog: *Prefab_Catalog) {
    array_free(catalog.prefabs);
}

spawn_prefab :: (storage: *Entity_Storage, prefab: *Prefab, position: Vector2) -> Entity_ID {
    entity := prefab.prototype;
    entity.position = position;

    return spawn_entity(storage, entity);
}
