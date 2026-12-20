Game_Mode :: enum {
    PLAY;
    EDITOR;
}

Game :: struct {
    world: World;
    camera: Game_Camera;
    inspector: Inspector;

    resources: Render_Resources;

    player_id: Entity_ID;
    hovered_entity: Entity_ID;
    
    debug_draw: bool;
}

init_game :: (game: *Game) {
    world := *game.world;

    init_world(world);
    build_village(world);

    game.player_id = spawn_entity(world, make_character(.{300, 320}, "Player"));

    update_camera(game);
}

update_game :: (game: *Game, dt: float) {
    handle_input(game);
    update_world(*game.world, dt);
    update_interaction(game);
    update_camera(game);
}

handle_input :: (game: *Game) {
    player := get_player(game);

    handle_camera_input(*game.camera);

    player.direction = .{};

    if IsKeyPressed(.KEY_TAB) {
        toggle_inspector(game);
        return;
    } 
    
    if game.inspector.opened {
        handle_inspector_input(*game.inspector);
        return;
    }

    handle_player_input(game);
}

handle_player_input :: (game: *Game) {
    camera := *game.camera;
    player := get_player(game);
    
    // Движение.
    forward := Vector2.{ -sin(camera.yaw), -cos(camera.yaw) };
    right   := Vector2.{ cos(camera.yaw), -sin(camera.yaw) };

    direction: Vector2;
    
    if IsKeyDown(.KEY_W) direction += forward;
    if IsKeyDown(.KEY_S) direction -= forward;
    if IsKeyDown(.KEY_A) direction -= right;
    if IsKeyDown(.KEY_D) direction += right;
    
    if direction.x != 0 || direction.y != 0 {
        direction = normalize(direction);
    } 

    player.direction = direction;
}


update_interaction :: (game: *Game) {
    if game.inspector.opened return;
    
    world := *game.world;
    player := get_player(game);
    
    game.hovered_entity = INVALID_ENTITY_ID;

    interactable := find_nearest_entity(*game.world, player.position, .INTERACTABLE, player.id);
    if interactable {
        game.hovered_entity = interactable.id;
        if IsKeyPressed(.KEY_E) {
            interact(world, interactable);
        }
    }
}

draw_game :: (game: *Game) {
    ctx := Render_Context.{
        camera = *game.camera,
        hovered_entity = game.hovered_entity,
        debug_draw = game.debug_draw,
    };
    
    BeginTextureMode(game.resources.target);
        ClearBackground(.{180, 200, 220, 255});
 
        BeginMode3D(game.camera.base);
            draw_terrain(*game.world);
            DrawGrid(180, 1);

            for *game.world.entities {
                draw_entity(*ctx, it);
            }

            selected := find_entity(*game.world, game.inspector.selected);
            if selected {
                target := find_entity(*game.world, selected.target);
                if target {
                    a := world_to_3d(selected.position, 1.0);
                    b := world_to_3d(target.position, 1.0);

                    DrawLine3D(a, b, SKYBLUE);
                }
            }
            
        EndMode3D();
    EndTextureMode();
    
    BeginDrawing();
        ClearBackground(BLACK);

        draw_render_target(game.resources.target);
        draw_ui(game);
    EndDrawing();
}

get_player :: (game: *Game) -> *Entity {
    return find_entity(*game.world, game.player_id);
}

FONT_SIZE :: 20;

load_font :: () -> Font {
    codepoints: [256]s32;
    count := 0;

    // ASCII.
    for i: 32..126 {
        codepoints[count] = xx i;
        count += 1;
    }

    // Кириллица А-Я
    for i : 0x0410 .. 0x044F {
        codepoints[count] = xx i;
        count += 1;
    }

    // Ё ё
    codepoints[count] = 0x0401;
    count += 1;
    codepoints[count] = 0x0451;
    count += 1;

    font := LoadFontEx(
        "assets/fonts/DepartureMono-Regular.otf",
        FONT_SIZE,
        codepoints.data,
        xx count,
    );
    
    SetTextureFilter(font.texture, .TEXTURE_FILTER_POINT);

    return font;
}

load_render_resources :: (resources: *Render_Resources) {
    resources.target = LoadRenderTexture(VIRTUAL_WIDTH, VIRTUAL_HEIGHT);
    SetTextureFilter(resources.target.texture, RL_TEXTURE_FILTER_NEAREST);

    resources.font = load_font();
}

unload_render_resources :: (resources: *Render_Resources) {
    UnloadFont(resources.font);
    UnloadRenderTexture(resources.target);
}