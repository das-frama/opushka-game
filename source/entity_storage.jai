Entity_ID :: struct {
    index: s32;
    generation: u32;
}

Entity_Storage :: struct {
    slots: [..] Entity_Slot;
    entities: [..] Entity;

    first_free := -1;
}

Entity_Slot :: struct {
    generation: u32;
    occupied: bool;
    dense_index: int;
    next_free: int;
}

spawn_entity :: (storage: *Entity_Storage, entity: Entity) -> Entity_ID {
    slot_index: int;
    if storage.first_free == -1 {
        slot_index = storage.slots.count;
        array_add(*storage.slots, .{
            generation = 0,
            next_free = -1,
        });
    } else {
        slot_index = storage.first_free;
        storage.first_free = storage.slots[slot_index].next_free;
    }

    slot := *storage.slots[slot_index];
    slot.occupied = true;
    slot.dense_index = storage.entities.count;
    slot.generation += 1;

    e := entity;
    e.name = clone_string(entity.name);
    actions: [..] NPC_Action;
    array_copy(*actions, entity.actions);
    e.actions = actions;

    e.previous_position = entity.position;
    e.id = .{ xx slot_index, slot.generation };
    array_add(*storage.entities, e);

    // validate_storage(storage);

    return e.id;
}

find_entity :: (storage: *Entity_Storage, id: Entity_ID) -> *Entity {
    slot_index := id.index;
    if slot_index < 0 || slot_index >= storage.slots.count return null;

    slot := storage.slots[slot_index];
    if !slot.occupied || slot.generation != id.generation {
        return null;
    }

    assert(slot.dense_index >= 0);
    assert(slot.dense_index < storage.entities.count);

    return *storage.entities[slot.dense_index];
}

destroy_entity :: (storage: *Entity_Storage, id: Entity_ID) -> bool {
    if id.index < 0 || id.index >= storage.slots.count return false;

    slot := *storage.slots[id.index];
    if !slot.occupied || slot.generation != id.generation return false;

    dense_index := slot.dense_index;
    assert(dense_index >= 0);
    assert(dense_index < storage.entities.count);

    free_entity_resources(*storage.entities[dense_index]);
    last_index := storage.entities.count - 1;
    if dense_index != last_index {
        storage.entities[dense_index] = storage.entities[last_index];
        slot_index := storage.entities[dense_index].id.index;
        storage.slots[slot_index].dense_index = dense_index;
    }

    storage.entities.count -= 1;

    slot.occupied = false;
    slot.dense_index = -1;
    slot.next_free = storage.first_free;
    storage.first_free = id.index;

    // validate_storage(storage);

    return true;
}

destroy_all_entities :: (storage: *Entity_Storage) {
    for *storage.entities {
        free_entity_resources(it);
    }
    array_free(storage.entities);
    array_free(storage.slots);
    storage.first_free = -1;
}

free_entity_resources :: (entity: *Entity) {
    if entity.name.data != null {
        free(entity.name.data);
    }

    array_free(entity.actions);
}

operator == :: (a: Entity_ID, b: Entity_ID) -> bool {
    return a.index == b.index && a.generation == b.generation;
}

operator != :: (a: Entity_ID, b: Entity_ID) -> bool {
    return a.index != b.index || a.generation != b.generation;
}

#scope_file

validate_storage :: (storage: *Entity_Storage) {
    for entity, index: storage.entities {
        assert(entity.id.index < storage.slots.count);

        slot := storage.slots[entity.id.index];

        assert(slot.occupied);
        assert(slot.generation == entity.id.generation);
        assert(slot.dense_index == index);
    }

    for slot, index: storage.slots {
        if !slot.occupied continue;

        assert(slot.dense_index >= 0);
        assert(slot.dense_index < storage.entities.count);

        entity := storage.entities[slot.dense_index];
        assert(entity.id.index == index);
        assert(entity.id.generation == slot.generation);
    }

    free_count := 0;
    free_index := storage.first_free;
    expected_free := storage.slots.count - storage.entities.count;
    while free_index != -1 && free_count < expected_free {
        assert(free_index >= 0);
        assert(free_index < storage.slots.count);

        slot := storage.slots[free_index];
        assert(!slot.occupied);

        free_index = slot.next_free;
        free_count += 1;
    }

    assert(free_index == -1);
    assert(free_count == expected_free);
}
