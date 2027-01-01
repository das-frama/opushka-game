#load "shared.jai";

main :: () {
    game: Game;

    SetConfigFlags(.FLAG_WINDOW_RESIZABLE | .FLAG_MSAA_4X_HINT);
    InitWindow(WINDOW_WIDTH, WINDOW_HEIGHT, "Opushka");
    defer CloseWindow();

    load_render_resources(*game.resources, *game.assets);
    defer unload_render_resources(*game.resources);

    SetTargetFPS(60);

    random_seed(2);

    init_game(*game);
    defer destroy_game(*game);

    while !WindowShouldClose() {
        dt := GetFrameTime();

        update_game(*game, dt);
        draw_game(*game);

        reset_temporary_storage();
    }
}
