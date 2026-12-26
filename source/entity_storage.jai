Entity_ID :: struct {
    index: s32;
    generation: u32;
}

Entity_Storage :: struct {
    slots: [..]Entity_Slot;
    entities: [..]Entity;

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
    e.name = clone_name(entity.name);
    actions: [..]NPC_Action;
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
    
    entity := *storage.entities[slot.dense_index];

    return entity;
}

destroy_entity :: (storage: *Entity_Storage, id: Entity_ID) -> bool {
    if id.index >= storage.slots.count return false;
    
    slot := *storage.slots[id.index];
    if !slot.occupied || slot.generation != id.generation return false;

    dense_index := slot.dense_index;
    assert(dense_index >= 0);
    assert(dense_index < storage.entities.count);

    free_entity_resources(*storage.entities[dense_index]);
    last_index := storage.entities.count-1;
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
    for entity, index : storage.entities {
        assert(entity.id.index < storage.slots.count);

        slot := storage.slots[entity.id.index];

        assert(slot.occupied);
        assert(slot.generation == entity.id.generation);
        assert(slot.dense_index == index);
    }
    
    for slot, index : storage.slots {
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

#run {
    storage: Entity_Storage;
    test_entity_storage(*storage);
}

test_entity_storage :: (storage: *Entity_Storage) {
    a := spawn_entity(storage, .{ name="A" });
    b := spawn_entity(storage, .{ name="B" });
    c := spawn_entity(storage, .{ name="C" });
    d := spawn_entity(storage, .{ name="D" });

    assert(find_entity(storage, a) != null && find_entity(storage, a).name == "A");
    assert(find_entity(storage, b) != null && find_entity(storage, b).name == "B");
    assert(find_entity(storage, c) != null && find_entity(storage, c).name == "C");
    assert(find_entity(storage, d) != null && find_entity(storage, d).name == "D");

    assert(destroy_entity(storage, b));
    assert(storage.slots[d.index].dense_index == 1);
    assert(storage.entities.count == 3);
    assert(find_entity(storage, d) != null && find_entity(storage, d).name == "D");
    
    assert(destroy_entity(storage, b) == false);
    assert(storage.entities.count == 3);

    assert(destroy_entity(storage, c));
    assert(storage.entities.count == 2);

    e := spawn_entity(storage, .{ name="E" });
    assert(find_entity(storage, e) != null && find_entity(storage, e).name == "E");
    assert(e.index == c.index);
    assert(e.generation != c.generation);
    assert(storage.entities.count == 3);
    
    f := spawn_entity(storage, .{ name="F" });
    assert(find_entity(storage, f) != null && find_entity(storage, f).name == "F");
    assert(f.index == b.index);
    assert(f.generation != b.generation);
    assert(storage.entities.count == 4);

    assert(find_entity(storage, b) == null);
    assert(find_entity(storage, c) == null);
    
    assert(destroy_entity(storage, a));
    assert(destroy_entity(storage, e));
    assert(destroy_entity(storage, f));
    assert(destroy_entity(storage, d));
    assert(storage.entities.count == 0);
}

clone_name :: (name: string) -> string {
    if name.count == 0 return .{};

    result: string;
    result.count = name.count;
    result.data = xx alloc(name.count);

    memcpy(result.data, name.data, name.count);

    return result;
}