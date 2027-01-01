SAVE_PATH :: "village.opushka";

Editor :: struct {
    tool: Editor_Tool = .SELECT;
    selected_material: Terrain_Material = .GRASS;

    position: Vector2;

    hovered_tile: Vector2i;
    has_hovered_tile: bool;

    brush_radius := 2;
    brush_strength := 1.0;
    brush_tiles: [..] Vector2i;
    flatten_height: float;

    selected_prefab: Prefab_ID = INVALID_PREFAB_ID;
    selected_entity: Entity_ID;
    hovered_entity: Entity_ID;
    hit_position: Vector3;
    dragging: bool;
    drag_offset: Vector2;

    ui_captured_mouse: bool;
    placement_valid: bool;

    font: Font;
    terrain_materials: [#run enum_names(Terrain_Material).count] Texture2D;

    initialized: bool;
}

Editor_Tool :: enum {
    SELECT;
    SCULPT;
    PAINT;
    PLACE;
    VEGETATION;
}

Sculpt_Mode :: enum {
    RAISE;
    LOWER;
    SMOOTH;
    FLATTEN;
}

init_editor :: (editor: *Editor, prefabs: *Prefab_Catalog) {
    assert(!editor.initialized);

    init_editor_ui(editor);

    // Load materials.
    editor.terrain_materials[Terrain_Material.GRASS] = LoadTexture("assets/textures/grass.png");
    editor.terrain_materials[Terrain_Material.DIRT] = LoadTexture("assets/textures/dirt.png");
    editor.terrain_materials[Terrain_Material.SAND] = LoadTexture("assets/textures/sand.png");
    editor.terrain_materials[Terrain_Material.ROCK] = LoadTexture("assets/textures/rock.png");

    editor.initialized = true;
}

destroy_editor :: (editor: *Editor) {
    assert(editor.initialized);

    destroy_editor_ui(editor);
    array_free(editor.brush_tiles);

    // Unload materials.
    UnloadTexture(editor.terrain_materials[Terrain_Material.GRASS]);
    UnloadTexture(editor.terrain_materials[Terrain_Material.DIRT]);
    UnloadTexture(editor.terrain_materials[Terrain_Material.SAND]);
    UnloadTexture(editor.terrain_materials[Terrain_Material.ROCK]);

    editor.initialized = false;
}

enter_editor :: (game: *Game) {
    assert(game.editor.initialized);

    game.input = .{};
    player := get_player(game);

    game.mode = .EDITOR;
    game.editor.position = player.position;

    game.hovered_entity = INVALID_ENTITY_ID;

    inspector_close(*game.inspector);
}

leave_editor :: (game: *Game) {
    assert(game.editor.initialized);

    game.mode = .PLAY;
    game.editor.has_hovered_tile = false;
    game.editor.ui_captured_mouse = false;
    array_reset_keeping_memory(*game.editor.brush_tiles);
}

update_editor :: (game: *Game, dt: float) {
    editor := *game.editor;
    assert(editor.initialized);
    camera := *game.camera;

    mouse := GetMousePosition();
    if IsMouseButtonPressed(MOUSE_LEFT_BUTTON) {
        editor.ui_captured_mouse = CheckCollisionPointRec(mouse, editor_panel_bounds());
    }

    if IsMouseButtonReleased(MOUSE_LEFT_BUTTON) {
        editor.ui_captured_mouse = false;
    }

    speed := 10.0;
    if IsKeyDown(.KEY_LEFT_SHIFT) {
        speed *= 3;
    }

    editor.position += movement_direction(camera.yaw) * speed * dt;

    if IsKeyPressed(.KEY_ONE) editor.selected_material = .GRASS;
    if IsKeyPressed(.KEY_TWO) editor.selected_material = .DIRT;
    if IsKeyPressed(.KEY_THREE) editor.selected_material = .SAND;
    if IsKeyPressed(.KEY_FOUR) editor.selected_material = .ROCK;

    if IsKeyPressed(.KEY_LEFT_BRACKET) editor.brush_radius -= 1;
    if IsKeyPressed(.KEY_RIGHT_BRACKET) editor.brush_radius += 1;

    editor.brush_radius = clamp(editor.brush_radius, 0, 10);

    if IsKeyPressed(.KEY_F5) {
        success := save_level(*game.world, *game.prefabs, SAVE_PATH);
        print("Saved: %\n", success);
    }

    if IsKeyPressed(.KEY_F9) {
        success := open_level(game, SAVE_PATH);
        print("Loaded: %\n", success);
    }
}

update_editor_hover :: (game: *Game) {
    editor := *game.editor;
    assert(editor.initialized);
    terrain := *game.world.terrain;

    editor.has_hovered_tile = false;
    editor.hovered_entity = INVALID_ENTITY_ID;

    if editor.ui_captured_mouse return;

    mouse := GetMousePosition();
    if CheckCollisionPointRec(mouse, editor_panel_bounds()) {
        return;
    }

    if GetScreenWidth() <= 0 || GetScreenHeight() <= 0 return;
    ray := GetScreenToWorldRay(mouse, game.camera.base);

    nearest := FLOAT32_INFINITY;

    for z: 0..terrain.height - 1 {
        for x: 0..terrain.width - 1 {
            cell := terrain_cell(terrain, x, z);

            hit_a := GetRayCollisionTriangle(ray, cell.a, cell.d, cell.c);
            hit_b := GetRayCollisionTriangle(ray, cell.a, cell.c, cell.b);

            if hit_a.hit && hit_a.distance < nearest {
                nearest = hit_a.distance;
                editor.hovered_tile = .{ xx x, xx z };
                editor.has_hovered_tile = true;
                editor.hit_position = hit_a.point;
            }

            if hit_b.hit && hit_b.distance < nearest {
                nearest = hit_b.distance;
                editor.hovered_tile = .{ xx x, xx z };
                editor.has_hovered_tile = true;
                editor.hit_position = hit_b.point;
            }
        }
    }

    if editor.tool == .SELECT {
        editor.hovered_entity = pick_entity(game, ray, nearest);
    }
}

update_placement_valid :: (editor: *Editor, world: *World, prefabs: *Prefab_Catalog) {
    editor.placement_valid = false;

    if editor.selected_prefab == INVALID_PREFAB_ID return;

    prefab := get_prefab(prefabs, editor.selected_prefab);
    if !prefab return;

    bounds := entity_bounds(*prefab.prototype, world_to_2d(editor.hit_position));
    editor.placement_valid = is_area_free(world, bounds);
}

draw_editor :: (editor: *Editor, ctx: *Render_Context, prefabs: *Prefab_Catalog) {
    assert(editor.initialized);

    if !editor.has_hovered_tile return;

    if editor.tool == {
        case .PAINT; #through;
        case .SCULPT;
            for tile: editor.brush_tiles {
                draw_tile_outline(*ctx.world.terrain, tile.x, tile.y, RAYWHITE);
            }
        case .PLACE;
            draw_placement_preview(editor, ctx, prefabs);
    }
}

draw_editor_bounds :: (editor: *Editor, ctx: *Render_Context) {
    if editor.hovered_entity != editor.selected_entity {
        draw_entity_bounds(ctx, editor.hovered_entity, GREEN);
    }
    draw_entity_bounds(ctx, editor.selected_entity, ORANGE);
}

paint_terrain :: (editor: *Editor, terrain: *Terrain) {
    for tile: editor.brush_tiles {
        index := cell_index(terrain, tile.x, tile.y);
        if terrain.materials[index] == editor.selected_material continue;

        terrain.materials[index] = editor.selected_material;
        terrain.splatmap_dirty = true;
    }
}

apply_editor_tool :: (game: *Game, dt: float) {
    editor := *game.editor;
    terrain := *game.world.terrain;

    if !editor.has_hovered_tile return;
    if editor.ui_captured_mouse return;

    if editor.tool == {
        case .PAINT;
            if IsMouseButtonDown(MOUSE_LEFT_BUTTON) {
                paint_terrain(editor, terrain);
            }
        case .SCULPT;
            mode := get_sculpt_mode();
            if mode == .FLATTEN && IsMouseButtonPressed(MOUSE_LEFT_BUTTON) {
                editor.flatten_height = editor.hit_position.y;
            }
            if IsMouseButtonDown(MOUSE_LEFT_BUTTON) {
                sculpt_terrain(editor, terrain, mode, dt);
            }
        case .SELECT;
            if IsMouseButtonPressed(MOUSE_LEFT_BUTTON) {
                editor.selected_entity = editor.hovered_entity;
                entity := find_entity(*game.world.storage, editor.selected_entity);
                if !entity return;

                editor.dragging = true;
                editor.drag_offset = entity.position - world_to_2d(editor.hit_position);
            }

            if editor.dragging && editor.has_hovered_tile {
                entity := find_entity(*game.world.storage, editor.selected_entity);
                if !entity return;

                p := world_to_2d(editor.hit_position) + editor.drag_offset;
                entity.position = p;
                entity.previous_position = p;
            }

            if IsMouseButtonReleased(MOUSE_LEFT_BUTTON) {
                editor.dragging = false;
            }

            if IsKeyPressed(.KEY_BACKSPACE) && OS == .MACOS || IsKeyPressed(.KEY_DELETE) {
                if editor.selected_entity != INVALID_ENTITY_ID {
                    destroy_entity(*game.world.storage, editor.selected_entity);
                    editor.dragging = false;
                    editor.hovered_entity = INVALID_ENTITY_ID;
                    editor.selected_entity = INVALID_ENTITY_ID;
                }
            }
        case .PLACE;
            if IsMouseButtonPressed(MOUSE_LEFT_BUTTON) {
                place_entity(game);
            }

    }
}

update_brush :: (editor: *Editor, terrain: *Terrain) {
    array_reset_keeping_memory(*editor.brush_tiles);

    if !editor.has_hovered_tile return;

    center := editor.hovered_tile;
    r := editor.brush_radius;

    for dy: -r..r {
        for dx: -r..r {
            if !inside_brush(dx, dy, r) continue;

            x := center.x + dx;
            y := center.y + dy;

            if !cell_in_bounds(terrain, x, y) continue;

            array_add(*editor.brush_tiles, Vector2i.{ xx x, xx y });
        }
    }

}

inside_brush :: inline (dx: int, dy: int, radius: int) -> bool {
    return dx * dx + dy * dy <= radius * radius;
}

sculpt_terrain :: (editor: *Editor, terrain: *Terrain, mode: Sculpt_Mode, dt: float) {
    center := editor.hit_position;
    strength := editor.brush_strength;

    size := terrain.cell_size;
    radius := max(1.0, xx editor.brush_radius) * size;

    min_x := max(0, cast(int) ceil((center.x - radius) / size));
    max_x := min(terrain.width, cast(int) floor((center.x + radius) / size));
    min_z := max(0, cast(int) ceil((center.z - radius) / size));
    max_z := min(terrain.height, cast(int) floor((center.z + radius) / size));

    new_heights := NewArray(terrain.heights.count, float,, allocator = temp);
    for height, index: terrain.heights {
        new_heights[index] = height;
    }

    changed := false;

    for z: min_z..max_z {
        for x: min_x..max_x {
            p := terrain_vertex(terrain, x, z);

            dx := p.x - center.x;
            dz := p.z - center.z;

            distance := sqrt(dx * dx + dz * dz);
            if distance >= radius continue;

            t := distance / radius;
            weight := 1.0 - t * t * (3.0 - 2.0 * t);

            index := vertex_index(terrain, x, z);

            height := terrain.heights[index];
            new_height := height;

            amount := strength * weight * dt;
            if mode == {
                case .RAISE;
                    new_height += amount;
                case .LOWER;
                    new_height -= amount;
                case .SMOOTH;
                    average := average_height(terrain, x, z);
                    factor := clamp(amount, 0.0, 1.0);
                    new_height += (average - height) * factor;
                case .FLATTEN;
                    factor := clamp(amount, 0.0, 1.0);
                    new_height += (editor.flatten_height - height) * factor;
            }

            if new_height == height continue;

            new_heights[index] = new_height;
            changed = true;
        }
    }

    if changed {
        for height, index: new_heights {
            terrain.heights[index] = height;
        }

        terrain.mesh_dirty = true;
    }
}

get_sculpt_mode :: () -> Sculpt_Mode {
    if IsKeyDown(.KEY_F) return .FLATTEN;
    if IsKeyDown(.KEY_LEFT_CONTROL) return .SMOOTH;
    if IsKeyDown(.KEY_LEFT_SHIFT) return .LOWER;

    return .RAISE;
}

place_entity :: (game: *Game) {
    if !game.editor.placement_valid return;
    if game.editor.selected_prefab == INVALID_PREFAB_ID return;

    prefab := get_prefab(*game.prefabs, game.editor.selected_prefab);
    if !prefab return;

    hit := world_to_2d(game.editor.hit_position);
    game.editor.selected_entity = spawn_prefab(*game.world, prefab, hit);
}

draw_placement_preview :: (editor: *Editor, ctx: *Render_Context, prefabs: *Prefab_Catalog) {
    prefab := get_prefab(prefabs, editor.selected_prefab);
    if !prefab return;

    model_id := prefab.prototype.model_id;

    color := Fade(WHITE, 0.5);
    if !editor.placement_valid {
        color = Fade(RED, 0.5);
    }

    draw_entity_model(ctx, model_id, editor.hit_position, color);
}

can_place_prefab :: (world: *World, prefab: *Prefab, position: Vector2) -> bool {
    for *world.storage.entities {
        if (it.flags & .COLLIDABLE) == 0 continue;

        bounds := entity_bounds(it, position);
        other := entity_bounds(it, it.position);
        if CheckCollisionRecs(bounds, other) return false;
    }

    return true;
}

pick_entity :: (game: *Game, ray: Ray, max_distance: float) -> Entity_ID {
    nearest := max_distance;
    result := INVALID_ENTITY_ID;

    for *game.world.storage.entities {
        if it.model_id == INVALID_MODEL_ID continue;
        if it.model_id < 0 || it.model_id >= xx game.assets.models.count continue;

        asset := game.assets.models[it.model_id];

        p := entity_world_position(*game.world.terrain, it, game.alpha);
        box := world_bounding_box(asset.bounds, p);

        ray_collision := GetRayCollisionBox(ray, box);
        if ray_collision.hit && ray_collision.distance < nearest {
            nearest = ray_collision.distance;
            result = it.id;
        }
    }

    return result;
}

move_entity :: (editor: *Editor, storage: *Entity_Storage) {
    if editor.selected_entity == INVALID_ENTITY_ID return;

    entity := find_entity(storage, editor.selected_entity);
    if !entity return;

    editor.dragging = true;
    editor.drag_offset = entity.position - world_to_2d(editor.hit_position);

}

world_bounding_box :: inline (bounds: BoundingBox, position: Vector3) -> BoundingBox {
    return .{
        max = bounds.max + position,
        min = bounds.min + position,
    };
}

#scope_file

draw_entity_bounds :: (ctx: *Render_Context, id: Entity_ID, color: Color) {
    entity := find_entity(*ctx.world.storage, id);
    if !entity || entity.model_id == INVALID_MODEL_ID return;

    models := ctx.resources.assets.models;
    if xx entity.model_id >= models.count return;

    asset := *models[entity.model_id];
    if asset.state != .LOADED return;

    p := entity_world_position(*ctx.world.terrain, entity, ctx.alpha);
    box := world_bounding_box(asset.bounds, p);

    draw_box_outline(box, 0.03, color);
}

draw_box_outline :: (box: BoundingBox, radius: float, color: Color) {
    lo := box.min;
    hi := box.max;

    corners := Vector3.[
        // Нижняя грань
        .{ lo.x, lo.y, lo.z },
        .{ hi.x, lo.y, lo.z },
        .{ hi.x, lo.y, hi.z },
        .{ lo.x, lo.y, hi.z },

        // Верхняя грань
        .{ lo.x, hi.y, lo.z },
        .{ hi.x, hi.y, lo.z },
        .{ hi.x, hi.y, hi.z },
        .{ lo.x, hi.y, hi.z },
    ];

    edges := Vector2i.[
        .{ 0, 1 }, .{ 1, 2 }, .{ 2, 3 }, .{ 3, 0 },
        .{ 4, 5 }, .{ 5, 6 }, .{ 6, 7 }, .{ 7, 4 },
        .{ 0, 4 }, .{ 1, 5 }, .{ 2, 6 }, .{ 3, 7 },
    ];


    for edges {
        DrawCylinderEx(
            corners[it.x],
            corners[it.y],
            radius,
            radius,
            6,
            color,
        );
    }
}
