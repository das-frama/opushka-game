run_entity_storage_tests :: () {
    run_test("entity_storage/lifecycle", test_entity_storage);
}

test_entity_storage :: () {
    storage: Entity_Storage;
    defer destroy_all_entities(*storage);
    
    a := spawn_entity(*storage, .{ name = "A" });
    b := spawn_entity(*storage, .{ name = "B" });
    c := spawn_entity(*storage, .{ name = "C" });
    d := spawn_entity(*storage, .{ name = "D" });

    assert(find_entity(*storage, a) != null && find_entity(*storage, a).name == "A");
    assert(find_entity(*storage, b) != null && find_entity(*storage, b).name == "B");
    assert(find_entity(*storage, c) != null && find_entity(*storage, c).name == "C");
    assert(find_entity(*storage, d) != null && find_entity(*storage, d).name == "D");

    assert(destroy_entity(*storage, b));
    assert(storage.slots[d.index].dense_index == 1);
    assert(storage.entities.count == 3);
    assert(find_entity(*storage, d) != null && find_entity(*storage, d).name == "D");

    assert(!destroy_entity(*storage, b));
    assert(storage.entities.count == 3);

    assert(destroy_entity(*storage, c));
    assert(storage.entities.count == 2);

    e := spawn_entity(*storage, .{ name = "E" });
    assert(find_entity(*storage, e) != null && find_entity(*storage, e).name == "E");
    assert(e.index == c.index);
    assert(e.generation != c.generation);
    assert(storage.entities.count == 3);

    f := spawn_entity(*storage, .{ name = "F" });
    assert(find_entity(*storage, f) != null && find_entity(*storage, f).name == "F");
    assert(f.index == b.index);
    assert(f.generation != b.generation);
    assert(storage.entities.count == 4);

    assert(find_entity(*storage, b) == null);
    assert(find_entity(*storage, c) == null);

    assert(destroy_entity(*storage, a));
    assert(destroy_entity(*storage, e));
    assert(destroy_entity(*storage, f));
    assert(destroy_entity(*storage, d));
    assert(storage.entities.count == 0);
}