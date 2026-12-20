Editor :: struct {
    tool: Editor_Tool = .PAINT_TERRAIN;

    position: Vector2;

    hovered_tile: Vector2i;
    has_hovered_tile: bool;

    brush_radius := 2;
    brush_strength := 1.0;
    brush_tiles: [..]Vector2i;

    selected_tile: Tile_Kind;
    selected_kind: Entity_Kind;
    selected_entity: Entity_ID;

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

    game.hovered_entity = INVALID_ENTITY_ID;

    inspector_close(*game.inspector);
}

leave_editor :: (game: *Game) {
    game.mode = .PLAY;
    game.editor.has_hovered_tile = false;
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

    speed := 160.0;

    if IsKeyPressed(.KEY_LEFT_SHIFT) {
        speed *= 3;
    }

    forward := Vector2.{ -sin(camera.yaw), -cos(camera.yaw) };
    right   := Vector2.{  cos(camera.yaw), -sin(camera.yaw) };

    direction: Vector2;

    if IsKeyDown(.KEY_W) direction += forward;
    if IsKeyDown(.KEY_S) direction -= forward;
    if IsKeyDown(.KEY_A) direction -= right;
    if IsKeyDown(.KEY_D) direction += right;

    if direction.x != 0 || direction.y != 0 {
        direction = normalize(direction);
        editor.position += direction * speed * dt;
    }

    if IsKeyPressed(.KEY_ONE)   editor.selected_tile = .GRASS;
    if IsKeyPressed(.KEY_TWO)   editor.selected_tile = .DIRT;
    if IsKeyPressed(.KEY_THREE) editor.selected_tile = .WATER;
    if IsKeyPressed(.KEY_FOUR)  editor.selected_tile = .SAND;
    if IsKeyPressed(.KEY_FIVE)  editor.selected_tile = .BRIDGE;

    if IsKeyPressed(.KEY_LEFT_BRACKET)  editor.brush_radius -= 1;
    if IsKeyPressed(.KEY_RIGHT_BRACKET) editor.brush_radius += 1;

    editor.brush_radius = clamp(editor.brush_radius, 0, 10);
}

update_editor_hover :: (game: *Game) {
    editor := *game.editor;
    world := *game.world;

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

    if abs(ray.direction.y) < 0.00001 return;

    t := -ray.position.y / ray.direction.y;
    if t < 0 return;

    hit := ray.position + ray.direction * t;

    x : s32 = xx floor(hit.x);
    y : s32 = xx floor(hit.z);

    if x < 0 || x >= world.width return;
    if y < 0 || y >= world.height return;

    editor.hovered_tile = .{xx x, xx y};
    editor.has_hovered_tile = true;
}

draw_editor :: (editor: *Editor) {
    for tile: editor.brush_tiles {
        draw_tile_outline(tile.x, tile.y, RAYWHITE);
    }
}

paint_terrain :: (editor: *Editor, world: *World) {
    for tile: editor.brush_tiles {
        index := tile_index(world, tile.x, tile.y);
        world.terrain[index] = editor.selected_tile;
    }
}

apply_editor_tool :: (game: *Game) {
    editor := *game.editor;
    world := *game.world;

    if !editor.has_hovered_tile return;

    if editor.tool == {
        case .PAINT_TERRAIN;
            if IsMouseButtonDown(MOUSE_LEFT_BUTTON) {
                paint_terrain(editor, world);
            }
    }
}

update_brush :: (editor: *Editor, world: *World) {
    array_reset_keeping_memory(*editor.brush_tiles);

    if !editor.has_hovered_tile return;

    center := editor.hovered_tile;
    r := editor.brush_radius;
    
    for dy: -r .. r {
        for dx: -r .. r {
            if !inside_brush(dx, dy, r) continue;

            x := center.x + dx;
            y := center.y + dy;

            if !tile_in_bounds(world, x, y) continue;

            array_add(*editor.brush_tiles, Vector2i.{xx x, xx y});
        }
    }
    
}

inside_brush :: inline (dx: int, dy: int, radius: int) -> bool {
    return dx*dx + dy*dy <= radius*radius;
}