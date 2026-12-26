#import "Basic";
#import "Math";
#import "Random";
#import "raylib";

#load "types.jai";
#load "assets.jai";
#load "light.jai";
#load "game.jai";
#load "npc.jai";
#load "inspector.jai";
#load "render.jai";
#load "camera.jai";
#load "terrain.jai";
#load "world.jai";
#load "entities.jai";
#load "entity_storage.jai";
#load "ui.jai";
#load "editor.jai";
#load "editor_ui.jai";
#load "serialization.jai";

VIRTUAL_HEIGHT :: 900;
ASPECT_RATIO   :: 16.0 / 9.0;
WINDOW_SCALE   :: 1;

VIRTUAL_WIDTH :: cast(s32) (VIRTUAL_HEIGHT * ASPECT_RATIO);

WINDOW_WIDTH  :: VIRTUAL_WIDTH * WINDOW_SCALE;
WINDOW_HEIGHT :: VIRTUAL_HEIGHT * WINDOW_SCALE;

main :: () {
    game: Game;
    SetConfigFlags(.FLAG_WINDOW_RESIZABLE | .FLAG_WINDOW_HIGHDPI);
    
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
