SIMULATION_HZ :: 60;
FIXED_DT :: 1.0 / SIMULATION_HZ;

Game_Mode :: enum {
    PLAY;
    EDITOR;
}

Game :: struct {
    world: World;
    camera: Game_Camera;
    inspector: Inspector;

    input: Player_Input;

    assets: Asset_Catalog;
    prefabs: Prefab_Catalog;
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
    init_assets(*game.assets);
    scan_assets(*game.assets);

    register_game_prefabs(*game.prefabs, *game.assets);
    register_model_prefabs(*game.prefabs, *game.assets);

    init_world(*game.world);
    build_village(*game.world, *game.prefabs);

    spawn_player(game);
    update_camera(game);

    init_editor(*game.editor, *game.prefabs);
}

destroy_game :: (game: *Game) {
    destroy_editor(*game.editor);

    destroy_prefabs(*game.prefabs);
    destroy_assets(*game.assets);

    array_free(game.inspector.history);
    destroy_world(*game.world);
}

get_player :: (game: *Game) -> *Entity {
    return find_entity(*game.world.storage, game.player_id);
}

spawn_player :: (game: *Game) {
    game.player_id = spawn_entity(
        *game.world.storage,
        make_character(.{ 30, 30 }, "Player", true),
    );
}

open_level :: (game: *Game, path: string) -> bool {
    if !load_level(*game.world, path, *game.prefabs) return false;

    spawn_player(game);
    game.input = .{};
    inspector_close(*game.inspector);
    game.hovered_entity = INVALID_ENTITY_ID;
    game.editor.selected_entity = INVALID_ENTITY_ID;
    update_camera(game);

    return true;
}

update_game :: (game: *Game, dt: float) {
    if IsKeyPressed(.KEY_F2) {
        if game.mode == .PLAY enter_editor(game);
        else leave_editor(game);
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
        update_placement_valid(*game.editor, *game.world, *game.prefabs);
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
        if it.kind != .CHARACTER continue;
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
    right := Vector2.{ cos(yaw), -sin(yaw) };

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
    if !game.input.interact_pressed return;
    game.input.interact_pressed = false;

    game.hovered_entity = INVALID_ENTITY_ID;

    if game.inspector.opened return;

    world := *game.world;
    player := get_player(game);

    target := find_nearest_entity(
        world, player.position, .INTERACTABLE, player.id,
    );

    // game.hovered_entity = interactable.id;

    if target {
        interact(world, player, target);
    }
}
