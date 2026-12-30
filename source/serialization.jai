#import "File";

MAGIC_NUMBER :: u8.[#char "O", #char "P", #char "U", #char "S"];
CURRENT_VERSION :: 1;

TERRAIN_MAX_WIDTH :: 9999;
TERRAIN_MAX_HEIGHT :: 9999;

Saved_Entity :: struct {
    prefab_label_length: u32;

    position: Vector2;
    elevation: float;
    enabled: bool;

    target_index: s32 = -1;

    name_length: u32;
    actions_count: s64;
}

Saved_Action :: struct {
    state: NPC_State;
    target_index: s32 = -1;
}

Level_File_Header :: struct {
    magic: [4] u8;
    version: u32;

    width, height: u32;
    cell_size: float;

    entities_count: u32;
}

#assert size_of(Level_File_Header) == 24;

save_level :: (world: *World, prefabs: *Prefab_Catalog, path: string) -> bool {
    buffer: [..] u8;
    defer array_free(buffer);

    indices, entities_count := build_file_indices(*world.storage);

    serialize_header(*buffer, world, xx entities_count);
    serialize_terrain(*buffer, *world.terrain);
    if !serialize_entities(*buffer, *world.storage, indices, prefabs) return false;

    return write_entire_file(path, buffer.data, buffer.count);
}

load_level :: (world: *World, path: string, prefabs: *Prefab_Catalog) -> bool {
    buffer, success := read_entire_file(path);
    if !success return false;
    defer free(buffer);

    cursor := buffer.data;
    end := buffer.data + buffer.count;

    header: Level_File_Header;

    if !read_bytes(*cursor, end, *header, size_of(Level_File_Header)) {
        return false;
    }

    if !validate_level_header(header, buffer.count) {
        log("failed to validate terrain file");
        return false;
    }

    new_terrain: Terrain;
    new_storage: Entity_Storage;
    committed := false;

    // Инициализация нового ландшафта.
    init_terrain(*new_terrain, xx header.width, xx header.height, header.cell_size);

    defer {
        if !committed {
            destroy_terrain(*new_terrain);
            destroy_all_entities(*new_storage);
        }
    }

    heights_size := new_terrain.heights.count * size_of(float);
    materials_size := new_terrain.materials.count * size_of(Terrain_Material);

    if !read_bytes(*cursor, end, new_terrain.heights.data, heights_size) return false;
    if !read_bytes(*cursor, end, new_terrain.materials.data, materials_size) return false;
    if !deserialize_entities(*new_storage, *cursor, end, header.entities_count, prefabs) return false;

    if cursor != end return false;

    build_terrain_mesh(*new_terrain);

    destroy_terrain(*world.terrain);
    destroy_all_entities(*world.storage);

    world.terrain = new_terrain;
    world.storage = new_storage;

    committed = true;
    return true;
}

validate_level_header :: (header: Level_File_Header, file_size: int) -> bool {
    if memcmp(header.magic.data, MAGIC_NUMBER.data, 4) != 0 return false;
    if header.version != CURRENT_VERSION return false;
    if header.width == 0 || header.width > TERRAIN_MAX_WIDTH return false;
    if header.height == 0 || header.height > TERRAIN_MAX_HEIGHT return false;
    if !(header.cell_size > 0 && header.cell_size <= FLOAT32_MAX) return false;

    width := cast(s64) header.width;
    height := cast(s64) header.height;

    header_size := size_of(Level_File_Header);
    heights_size := (width + 1) * (height + 1) * size_of(float);
    materials_size := width * height * size_of(Terrain_Material);
    entities_min_size := cast(s64) header.entities_count * size_of(Saved_Entity);

    minimum_size := header_size + heights_size + materials_size + entities_min_size;
    return file_size >= minimum_size;
}

build_file_indices :: (storage: *Entity_Storage) -> ([] s32, s32) {
    indices := NewArray(storage.entities.count, s32,, allocator = temp);
    next_index: s32;

    for entity, index: storage.entities {
        if (entity.flags & .PERSISTENT) == 0 {
            indices[index] = -1;
        } else {
            indices[index] = next_index;
            next_index += 1;
        }
    }

    return indices, next_index;
}

serialize_header :: (buffer: *[..] u8, world: *World, entities_count: u32) {
    header := Level_File_Header.{
        magic = MAGIC_NUMBER,
        version = CURRENT_VERSION,
        width = xx world.terrain.width,
        height = xx world.terrain.height,
        cell_size = world.terrain.cell_size,
        entities_count = entities_count,
    };
    header_size := size_of(Level_File_Header);

    write_bytes(buffer, *header, header_size);
}

serialize_terrain :: (buffer: *[..] u8, terrain: *Terrain) {
    heights_size := terrain.heights.count * size_of(float);
    materials_size := terrain.materials.count * size_of(Terrain_Material);

    write_bytes(buffer, terrain.heights.data, heights_size);
    write_bytes(buffer, terrain.materials.data, materials_size);
}

serialize_entities :: (buffer: *[..] u8, storage: *Entity_Storage, indices: [] s32, prefabs: *Prefab_Catalog) -> bool {
    for *entity, index: storage.entities {
        if indices[index] == -1 continue;

        prefab_index := cast(int) entity.prefab_id;
        if prefab_index < 0 || prefab_index >= prefabs.prefabs.count return false;

        prefab := *prefabs.prefabs[prefab_index];

        saved := Saved_Entity.{
            prefab_label_length = xx prefab.label.count,

            position = entity.position,
            elevation = entity.elevation,
            enabled = entity.enabled,

            target_index = get_file_index(storage, indices, entity.target),

            name_length = xx entity.name.count,
            actions_count = xx entity.actions.count,
        };

        write_bytes(buffer, *saved, size_of(Saved_Entity));
        write_bytes(buffer, prefab.label.data, prefab.label.count);
        write_bytes(buffer, entity.name.data, entity.name.count);

        for action: entity.actions {
            saved_action := Saved_Action.{
                state = action.state,
                target_index = get_file_index(storage, indices, action.target),
            };
            write_bytes(buffer, *saved_action, size_of(Saved_Action));
        }
    }

    return true;
}

deserialize_entities :: (storage: *Entity_Storage, cursor: **u8, end: *u8, count: u32, prefabs: *Prefab_Catalog) -> bool {
    loaded_ids := NewArray(count, Entity_ID,, allocator = temp);

    for *loaded_ids {
        it.* = spawn_entity(storage, .{});
    }

    for id, index: loaded_ids {
        entity := find_entity(storage, id);
        assert(entity != null);

        saved: Saved_Entity;
        if !read_bytes(cursor, end, *saved, size_of(Saved_Entity)) return false;

        label, ok := read_string_view(cursor, end, saved.prefab_label_length);
        if !ok return false;

        prefab := find_prefab(prefabs, label);
        if prefab == null return false;
        apply_prefab(entity, prefab);

        entity.position = saved.position;
        entity.previous_position = saved.position;
        entity.elevation = saved.elevation;
        entity.enabled = saved.enabled;

        if saved.target_index >= 0 && saved.target_index < loaded_ids.count {
            entity.target = loaded_ids[saved.target_index];
        }

        name, name_ok := read_string_view(cursor, end, saved.name_length);
        if !name_ok return false;
        entity.name = copy_string(name);

        if saved.actions_count < 0 return false;
        
        for i: 0..saved.actions_count - 1 {
            action: Saved_Action;

            if !read_bytes(cursor, end, *action, size_of(Saved_Action)) return false;

            array_add(*entity.actions, .{
                state = action.state,
                target = ifx action.target_index >= 0 && action.target_index < loaded_ids.count
                    then loaded_ids[action.target_index] else .{},
            });
        }
    }

    return true;
}

#scope_file

write_bytes :: (buffer: *[..] u8, data: *void, size: int) {
    if size == 0 return;

    offset := buffer.count;
    array_resize(buffer, offset + size, false);

    memcpy(buffer.data + offset, data, size);
}

read_bytes :: (cursor: **u8, end: *u8, dest: *void, size: int) -> bool {
    remaining := end - cursor.*;
    if size < 0 || size > remaining return false;
    if size == 0 return true;

    memcpy(dest, cursor.*, size);
    cursor.* += size;

    return true;
}

read_string_view :: (cursor: **u8, end: *u8, length: int) -> string, bool {
    if length < 0 || length > end - cursor.* return .{}, false;

    result := string.{
        data = cursor.*,
        count = length,
    };
    cursor.* += length;

    return result, true;
}

get_file_index :: (storage: *Entity_Storage, indices: [] s32, id: Entity_ID) -> s32 {
    if !find_entity(storage, id) return -1;

    dense_index := storage.slots[id.index].dense_index;
    assert(dense_index >= 0 && dense_index < indices.count);

    return indices[dense_index];
}
