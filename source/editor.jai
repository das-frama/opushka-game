SAVE_PATH :: "village.opushka";

Editor :: struct {
    tool: Editor_Tool = .SELECT;
    selected_material: Terrain_Material = .GRASS;

    position: Vector2;

    hovered_tile: Vector2i;
    has_hovered_tile: bool;

    brush_radius := 2;
    brush_strength := 1.0;
    brush_tiles: [..]Vector2i;
    flatten_height: float;

    selected_kind: Entity_Kind;
    selected_entity: Entity_ID;
    hit_position: Vector3;

    ui_captured_mouse: bool;

    font: Font;
    terrain_materials: [#run enum_names(Terrain_Material).count]Texture2D;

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

    if IsKeyPressed(.KEY_ONE)   editor.selected_material = .GRASS;
    if IsKeyPressed(.KEY_TWO)   editor.selected_material = .DIRT;
    if IsKeyPressed(.KEY_THREE) editor.selected_material = .SAND;
    if IsKeyPressed(.KEY_FOUR)  editor.selected_material = .ROCK;

    if IsKeyPressed(.KEY_LEFT_BRACKET)  editor.brush_radius -= 1;
    if IsKeyPressed(.KEY_RIGHT_BRACKET) editor.brush_radius += 1;

    editor.brush_radius = clamp(editor.brush_radius, 0, 10);

    
    if IsKeyPressed(.KEY_F5) {
        success := save_level(*game.world, SAVE_PATH);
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

    if editor.ui_captured_mouse return;

    mouse := GetMousePosition();
    if CheckCollisionPointRec(mouse, editor_panel_bounds()) {
        return;
    }
    
    viewport := get_viewport();

    if viewport.width <= 0 || viewport.height <= 0 return;
    if !CheckCollisionPointRec(mouse, viewport) return;

    virtual_mouse := screen_to_virtual(mouse);

    ray := GetScreenToWorldRayEx(virtual_mouse, game.camera.base, VIRTUAL_WIDTH, VIRTUAL_HEIGHT);
    
    nearest := FLOAT32_INFINITY;

    for z: 0 .. terrain.height - 1 {
        for x: 0 .. terrain.width - 1 {
            cell := terrain_cell(terrain, x, z);

            hit_a := GetRayCollisionTriangle(ray, cell.a, cell.d, cell.c);
            hit_b := GetRayCollisionTriangle(ray, cell.a, cell.c, cell.b);

            if hit_a.hit && hit_a.distance < nearest {
                nearest = hit_a.distance;
                editor.hovered_tile = .{xx x, xx z};
                editor.has_hovered_tile = true;
                editor.hit_position = hit_a.point;
            }

            if hit_b.hit && hit_b.distance < nearest {
                nearest = hit_b.distance;
                editor.hovered_tile = .{xx x, xx z};
                editor.has_hovered_tile = true;
                editor.hit_position = hit_b.point;
            }
        }
    }
}

draw_editor :: (editor: *Editor, terrain: *Terrain) {
    assert(editor.initialized);
    
    for tile: editor.brush_tiles {
        draw_tile_outline(terrain, tile.x, tile.y, RAYWHITE);
    }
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
    if !IsMouseButtonDown(MOUSE_LEFT_BUTTON) return;

    if editor.tool == {
        case .PAINT;
            paint_terrain(editor, terrain);
        case .SCULPT;
            mode := get_sculpt_mode();
            if mode == .FLATTEN && IsMouseButtonPressed(MOUSE_LEFT_BUTTON) {
                editor.flatten_height = editor.hit_position.y;
            }
            sculpt_terrain(editor, terrain, dt);
    }
}

update_brush :: (editor: *Editor, terrain: *Terrain) {
    array_reset_keeping_memory(*editor.brush_tiles);

    if !editor.has_hovered_tile return;

    center := editor.hovered_tile;
    r := editor.brush_radius;
    
    for dy: -r .. r {
        for dx: -r .. r {
            if !inside_brush(dx, dy, r) continue;

            x := center.x + dx;
            y := center.y + dy;

            if !cell_in_bounds(terrain, x, y) continue;

            array_add(*editor.brush_tiles, Vector2i.{xx x, xx y});
        }
    }
    
}

inside_brush :: inline (dx: int, dy: int, radius: int) -> bool {
    return dx*dx + dy*dy <= radius*radius;
}

sculpt_terrain :: (editor: *Editor, terrain: *Terrain, dt: float) {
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

    mode := get_sculpt_mode();
    for z: min_z .. max_z {
        for x: min_x .. max_x {
            p := terrain_vertex(terrain, x, z);

            dx := p.x - center.x;
            dz := p.z - center.z;

            distance := sqrt(dx*dx + dz*dz);
            if distance >= radius continue;

            t := distance / radius;
            weight := 1.0 - t*t * (3.0 - 2.0 * t);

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
    if IsKeyDown(.KEY_F)            return .FLATTEN;
    if IsKeyDown(.KEY_LEFT_CONTROL) return .SMOOTH;
    if IsKeyDown(.KEY_LEFT_SHIFT)   return .LOWER;

    return .RAISE;
}