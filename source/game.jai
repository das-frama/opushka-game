SIMULATION_HZ :: 60;
FIXED_DT :: 1.0 / SIMULATION_HZ;

INTERACTION_RADIUS :: 1.5;

Game_Mode :: enum {
    PLAY;
    EDITOR;
}

Game :: struct {
    world: World;
    camera: Game_Camera;
    inspector: Inspector;

    input: Player_Input;

    resources: Render_Resources;

    player_id: Entity_ID;
    hovered_entity: Entity_ID;
    
    debug_draw: bool = true;

    mode: Game_Mode;
    editor: Editor;

    alpha: float;
    accumulator: float64;
    tick_count: int;
    elapsed: float64;
    tps: float;
}

Player_Input :: struct {
    movement: Vector2;
    interact_pressed: bool;
}

init_game :: (game: *Game) {
    world := *game.world;

    init_world(world);

    game.player_id = spawn_entity(*world.storage, make_character(.{30, 30}, "Player"));
    update_camera(game);
}

destroy_game :: (game: *Game) {
    array_free(game.editor.brush_tiles);
    array_free(game.inspector.history);
    destroy_world(*game.world);
}

update_game :: (game: *Game, dt: float) {
    if IsKeyPressed(.KEY_F2) {
        if game.mode == .PLAY enter_editor(game);
        else                  leave_editor(game);
    }
    
    handle_camera_input(*game.camera);
    
    if #complete game.mode == {
        case .PLAY;
            handle_input(game);

            game.accumulator += dt;
            while game.accumulator >= FIXED_DT {
                fixed_update(game, FIXED_DT);
                game.accumulator -= FIXED_DT;
                game.tick_count += 1;
            }
            game.alpha = xx (game.accumulator / FIXED_DT);
            
        case .EDITOR;
            update_editor(game, dt);
    }
    
    update_camera(game);

    if game.mode == .EDITOR {
        update_editor_hover(game);
        update_brush(*game.editor, *game.world.terrain);
        apply_editor_tool(game, dt);
    }

    game.elapsed += dt;
    if game.elapsed >= 1.0 {
        game.tps = xx (game.tick_count / game.elapsed);
        game.tick_count = 0;
        game.elapsed = 0;
    }
}

fixed_update :: (game: *Game, dt: float) {
    player := get_player(game);

    player.direction = game.input.movement;

    for *game.world.storage.entities {
        if it.id == game.player_id continue;

        update_npc(*game.world, it, dt);
    }
    update_world(*game.world, dt);
    update_interaction(game);
}

handle_input :: (game: *Game) {
    input := *game.input;
    
    input.movement = .{};
    if IsKeyPressed(.KEY_TAB) {
        toggle_inspector(game);
        input.interact_pressed = false;
        return;
    } 
    
    if game.inspector.opened {
        handle_inspector_input(*game.inspector);
        return;
    }

    input.movement = movement_direction(game.camera.yaw);
    
    if IsKeyPressed(.KEY_E) {
        input.interact_pressed = true;
    }
}

movement_direction :: (yaw: float) -> Vector2 {
    forward := Vector2.{ -sin(yaw), -cos(yaw) };
    right   := Vector2.{ cos(yaw), -sin(yaw) };

    direction: Vector2;
    if IsKeyDown(.KEY_W) direction += forward;
    if IsKeyDown(.KEY_S) direction -= forward;
    if IsKeyDown(.KEY_A) direction -= right;
    if IsKeyDown(.KEY_D) direction += right;
    
    if direction.x != 0 || direction.y != 0 {
        direction = normalize(direction);
    } 

    return direction;
}

update_interaction :: (game: *Game) {
    defer game.input.interact_pressed = false;
    
    game.hovered_entity = INVALID_ENTITY_ID;
    
    if game.inspector.opened return;
    
    world := *game.world;
    player := get_player(game);
    
    interactable := find_nearest_entity(world, player.position, .INTERACTABLE, player.id);
    if !interactable return;
    
    game.hovered_entity = interactable.id;

    if game.input.interact_pressed {
        interact(world, player, interactable);
    }
}

draw_game :: (game: *Game) {
    ctx := Render_Context.{
        camera = *game.camera,
        terrain = *game.world.terrain,
        resources = *game.resources,
        
        hovered_entity = game.hovered_entity,
        debug_draw = game.debug_draw,

        alpha = game.alpha,
    };
    
    update_lighting(*game.resources.lighting, *game.world.sun);
    
    BeginTextureMode(game.resources.target);
        ClearBackground(.{180, 200, 220, 255});
 
        BeginMode3D(game.camera.base);
            draw_terrain(*ctx);
            DrawGrid(180, 1);

            BeginShaderMode(ctx.resources.lighting.shader);
                for *game.world.storage.entities {
                    draw_entity(*ctx, it);
                }
            EndShaderMode();

            selected := find_entity(*game.world.storage, game.inspector.selected);
            if selected {
                target := find_entity(*game.world.storage, selected.target);
                if target {
                    a := world_to_3d(selected.position, 1.0);
                    b := world_to_3d(target.position, 1.0);

                    DrawLine3D(a, b, SKYBLUE);
                }
            }
            
            if game.mode == .EDITOR {
                draw_editor(*game.editor, *game.world.terrain);
            }
        EndMode3D();
    EndTextureMode();
    
    BeginDrawing();
        ClearBackground(BLACK);

        draw_render_target(game.resources.target);

        if game.mode == .EDITOR {
            draw_editor_ui(*game.editor, *game.world.sun);
        } else {
            draw_ui(game);
        }

        DrawFPS(10, 10);
        draw_tps(game.tps, .{10, 30});
    EndDrawing();
}

get_player :: (game: *Game) -> *Entity {
    return find_entity(*game.world.storage, game.player_id);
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

    init_lighting(*resources.lighting);
    
    resources.font = load_font();
    resources.house = LoadModel("assets/models/opushka_house_01.glb");

    for i: 0 .. resources.house.materialCount - 1 {
        resources.house.materials[i].shader = resources.lighting.shader;
    }
}

unload_render_resources :: (resources: *Render_Resources) {
    destroy_lighting(*resources.lighting);
    UnloadModel(resources.house);
    UnloadFont(resources.font);
    UnloadRenderTexture(resources.target);
}

get_viewport :: () -> Rectangle {
    width:  float = xx GetScreenWidth();
    height: float = xx GetScreenHeight();

    scale := min(width / VIRTUAL_WIDTH, height / VIRTUAL_HEIGHT);

    dst_width  := VIRTUAL_WIDTH * scale;
    dst_height := VIRTUAL_HEIGHT * scale;

    return .{
        (width - dst_width) * 0.5,
        (height - dst_height) * 0.5,
        dst_width,
        dst_height,
    };
}

screen_to_virtual :: (position: Vector2) -> Vector2 {
    viewport := get_viewport();

    return .{
        (position.x - viewport.x) * VIRTUAL_WIDTH  / viewport.width,
        (position.y - viewport.y) * VIRTUAL_HEIGHT / viewport.height,
    };
}

update_npc :: (world: *World, entity: *Entity, dt: float) {
    entity.direction = .{};
    if entity.npc_state == .IDLE {
        if entity.next_action >= entity.actions.count return;
        
        action := entity.actions[entity.next_action];
        entity.target = action.target;
        entity.npc_state = action.state;
        entity.next_action += 1;
    }
    
    target := find_entity(*world.storage, entity.target);
    if target == null {
        entity.npc_state = .IDLE;
        return;
    }
    
    if #complete entity.npc_state == {
        case .IDLE;
            return;
            
        case .MOVING;
            destination := target.position;
            delta := destination - entity.position;
            distance := length(delta);
            step := entity.speed * dt;
            
            if distance > INTERACTION_RADIUS && step > 0 {
                entity.direction = delta / max(distance, step);
            } else if distance <= INTERACTION_RADIUS {
                entity.npc_state = .IDLE;
            }
        
        case .INTERACTING;
            interact(world, entity, target);
            entity.npc_state = .IDLE;
    }
}