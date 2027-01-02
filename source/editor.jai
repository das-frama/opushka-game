SAVE_PATH :: "village.opushka";

Editor :: struct {
    // Камера.
    position: Vector2;

    // Инструменты.
    tool: Editor_Tool = .SELECT;
    selected_prefab: Prefab_ID = INVALID_PREFAB_ID;
    selected_material: Terrain_Material = .GRASS;

    // Выбор и перемещение.
    selected_entity: Entity_ID;
    hovered_entity: Entity_ID;
    dragging: bool;
    drag_offset: Vector2;
    ui_captured_mouse: bool;

    // Кисть.
    brush_radius := 2;
    brush_strength := 1.0;
    flatten_height: float;
    brush_tiles: [..] Vector2i;

    // Предпросмотр текущего кадра.
    preview_model: Model_ID = INVALID_MODEL_ID;
    preview_position: Vector3;
    preview_color: Color;

    // Ресурсы.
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

init_editor :: (editor: *Editor) {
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
    game.editor.hovered_entity = INVALID_ENTITY_ID;

    inspector_close(*game.inspector);
}

leave_editor :: (game: *Game) {
    assert(game.editor.initialized);

    game.mode = .PLAY;
    game.editor.dragging = false;
    game.editor.ui_captured_mouse = false;
    game.editor.hovered_entity = INVALID_ENTITY_ID;

    array_reset_keeping_memory(*game.editor.brush_tiles);
}

handle_editor_input :: (game: *Game, dt: float) {
    editor := *game.editor;
    camera := *game.camera;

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

update_editor_tools :: (game: *Game, dt: float) {
    editor := *game.editor;
    world := *game.world;
    terrain := *world.terrain;

    // Сбрасываем данные предыдущего кадра.
    editor.hovered_entity = INVALID_ENTITY_ID;
    editor.preview_model = INVALID_MODEL_ID;
    array_reset_keeping_memory(*editor.brush_tiles);

    pressed := IsMouseButtonPressed(MOUSE_LEFT_BUTTON);
    down := IsMouseButtonDown(MOUSE_LEFT_BUTTON);

    if !down || editor.tool != .SELECT editor.dragging = false;
    if !down editor.ui_captured_mouse = false;

    if GetScreenWidth() <= 0 || GetScreenHeight() <= 0 return;

    mouse := GetMousePosition();
    over_panel := CheckCollisionPointRec(mouse, editor_panel_bounds());

    if pressed editor.ui_captured_mouse = over_panel;
    if over_panel || editor.ui_captured_mouse return;

    ray := GetScreenToWorldRay(mouse, game.camera.base);
    hit, tile := pick_terrain(terrain, ray);

    if editor.tool == {
        case .PLACE;
            if !hit.hit return;

            prefab := get_prefab(*game.prefabs, editor.selected_prefab);
            if !prefab return;

            p := world_to_2d(hit.point);
            bounds := entity_bounds(*prefab.prototype, p);
            can_place := is_area_free(world, bounds);

            if pressed && can_place {
                editor.selected_entity = spawn_prefab(world, prefab, p);
                return;
            }

            editor.preview_model = prefab.prototype.model_id;
            editor.preview_position = hit.point;
            editor.preview_color = Fade(ifx can_place then WHITE else RED, 0.5);

        case .PAINT; #through;
        case .SCULPT;
            if !hit.hit return;

            update_brush(editor, terrain, tile);

            if !down return;

            if editor.tool == .PAINT {
                paint_terrain(editor, terrain);
            } else {
                mode := get_sculpt_mode();
                if mode == .FLATTEN && pressed {
                    editor.flatten_height = hit.point.y;
                }

                sculpt_terrain(editor, terrain, hit.point, mode, dt);
            }

        case .SELECT;
            editor.hovered_entity = pick_entity(game, ray, hit.distance);
            delete_pressed := IsKeyPressed(.KEY_DELETE) ||
                                (OS == .MACOS && IsKeyPressed(.KEY_BACKSPACE));

            if delete_pressed && hit.hit && editor.selected_entity != INVALID_ENTITY_ID {
                destroy_entity(*world.storage, editor.selected_entity);
                editor.dragging = false;
                editor.hovered_entity = INVALID_ENTITY_ID;
                editor.selected_entity = INVALID_ENTITY_ID;
                return;
            }

            if pressed {
                editor.selected_entity = editor.hovered_entity;
                editor.dragging = hit.hit && editor.selected_entity != INVALID_ENTITY_ID;
            }

            if !editor.dragging || !hit.hit return;

            entity := find_entity(*world.storage, editor.selected_entity);
            if !entity return;

            p := world_to_2d(hit.point);

            if pressed {
                editor.drag_offset = entity.position - p;
            } else {
                entity.position = p + editor.drag_offset;
                entity.previous_position = entity.position;
            }
    }
}

pick_terrain :: (terrain: *Terrain, ray: Ray) -> RayCollision, Vector2i {
    nearest := RayCollision.{ distance = FLOAT32_INFINITY };
    tile: Vector2i;

    for z: 0..terrain.height - 1 {
        for x: 0..terrain.width - 1 {
            cell := terrain_cell(terrain, x, z);

            for hit: RayCollision.[
                GetRayCollisionTriangle(ray, cell.a, cell.d, cell.c),
                GetRayCollisionTriangle(ray, cell.a, cell.c, cell.b),
            ] {
                if hit.hit && hit.distance < nearest.distance {
                    nearest = hit;
                    tile = .{ xx x, xx z };
                }
            }
        }
    }

    return nearest, tile;
}

draw_editor :: (editor: *Editor, ctx: *Render_Context) {
    for tile: editor.brush_tiles {
        draw_tile_outline(*ctx.world.terrain, tile.x, tile.y, RAYWHITE);
    }

    if editor.preview_model != INVALID_MODEL_ID {
        draw_entity_model(ctx,
            editor.preview_model,
            editor.preview_position,
            editor.preview_color,
        );
    }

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

update_brush :: (editor: *Editor, terrain: *Terrain, center: Vector2i) {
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

sculpt_terrain :: (
    editor: *Editor,
    terrain: *Terrain,
    center: Vector3,
    mode: Sculpt_Mode,
    dt: float,
) {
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

editor_entity_box :: (
    assets: *Asset_Catalog,
    terrain: *Terrain,
    entity: *Entity,
    alpha: float,
) -> BoundingBox, bool {
    if !entity || entity.model_id == INVALID_MODEL_ID return .{}, false;

    index := cast(int) entity.model_id;
    if index >= assets.models.count return .{}, false;

    asset := *assets.models[index];
    if asset.state != .LOADED return .{}, false;

    p := entity_world_position(terrain, entity, alpha);

    return .{
        max = asset.bounds.max + p,
        min = asset.bounds.min + p,
    }, true;
}

pick_entity :: (game: *Game, ray: Ray, max_distance: float) -> Entity_ID {
    nearest := max_distance;
    result := INVALID_ENTITY_ID;

    for *game.world.storage.entities {
        box, found := editor_entity_box(*game.assets, *game.world.terrain, it, game.alpha);
        if !found continue;

        ray_collision := GetRayCollisionBox(ray, box);
        if ray_collision.hit && ray_collision.distance < nearest {
            nearest = ray_collision.distance;
            result = it.id;
        }
    }

    return result;
}

#scope_file

draw_entity_bounds :: (ctx: *Render_Context, id: Entity_ID, color: Color) {
    entity := find_entity(*ctx.world.storage, id);
    if !entity || entity.model_id == INVALID_MODEL_ID return;

    box, found := editor_entity_box(ctx.resources.assets, *ctx.world.terrain, entity, ctx.alpha);
    if !found return;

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

inside_brush :: inline (dx: int, dy: int, radius: int) -> bool {
    return dx * dx + dy * dy <= radius * radius;
}
