Editor :: struct {
    tool: Editor_Tool = .PAINT_TERRAIN;

    position: Vector2;

    lighting: *Lighting;

    hovered_tile: Vector2i;
    has_hovered_tile: bool;

    brush_radius := 2;
    brush_strength := 1.0;
    brush_tiles: [..]Vector2i;

    selected_material: Terrain_Material;
    selected_kind: Entity_Kind;
    selected_entity: Entity_ID;
    hit_position: Vector3;

    ui_captured_mouse: bool;
}

Editor_Tool :: enum {
    SELECT;
    PAINT_TERRAIN;
    RAISE;
    LOWER;
    SMOOTH;
    FLATTEN;
    PLACE_ENTITY;
    REMOVE_ENTITY;
    PAINT_VEGETATION;
}

enter_editor :: (game: *Game) {
    player := get_player(game);

    game.mode = .EDITOR;
    game.editor.position = player.position;
    game.editor.lighting = *game.lighting;

    game.hovered_entity = INVALID_ENTITY_ID;

    inspector_close(*game.inspector);
}

leave_editor :: (game: *Game) {
    game.mode = .PLAY;
    game.editor.has_hovered_tile = false;
    game.editor.ui_captured_mouse = false;
    array_reset_keeping_memory(*game.editor.brush_tiles);
}

update_editor :: (game: *Game, dt: float) {
    editor := *game.editor;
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
}

update_editor_hover :: (game: *Game) {
    editor := *game.editor;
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
    for tile: editor.brush_tiles {
        draw_tile_outline(terrain, tile.x, tile.y, RAYWHITE);
    }
}

paint_terrain :: (editor: *Editor, terrain: *Terrain) {
    for tile: editor.brush_tiles {
        index := cell_index(terrain, tile.x, tile.y);
        terrain.materials[index] = editor.selected_material;
    }
}

apply_editor_tool :: (game: *Game) {
    editor := *game.editor;
    terrain := *game.world.terrain;

    if !editor.has_hovered_tile return;

    if editor.tool == {
        case .PAINT_TERRAIN;
            if IsMouseButtonDown(MOUSE_LEFT_BUTTON) {
                paint_terrain(editor, terrain);
            }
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