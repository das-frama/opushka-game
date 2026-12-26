GRASS_COLOR  :: Color.{120, 140,  88, 255};
DIRT_COLOR   :: Color.{181, 154, 112, 255};
WATER_COLOR  :: Color.{ 80, 125, 137, 255};
SAND_COLOR   :: Color.{204, 184, 139, 255};
BRIDGE_COLOR :: Color.{140, 140, 140, 255};
ROCK_COLOR   :: Color.{180, 180, 180, 255};

Render_Context :: struct {
    camera: *Game_Camera;
    terrain: *Terrain;
    resources: *Render_Resources;
    
    hovered_entity: Entity_ID;
    debug_draw: bool;

    alpha: float;
}

Render_Resources :: struct {
    target: RenderTexture2D;
    font: Font;
    lighting: Lighting_Shader;
    
    house: Model;
}

world_to_3d :: inline (p: Vector2, height := 0.0) -> Vector3 {
    return .{ p.x, height, p.y };
}

world_to_2d :: inline (p: Vector3) -> Vector2 {
    return .{ p.x, p.z };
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
                    a := terrain_position(*game.world.terrain, selected.position);
                    b := terrain_position(*game.world.terrain, target.position);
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

draw_entity :: (ctx: *Render_Context, entity: *Entity) {
    highlighted := ctx.hovered_entity == entity.id;

    p := terrain_position(ctx.terrain, interpolated_position(entity, ctx.alpha));
    
    if entity.kind == {
        case .CHARACTER;
            draw_character(ctx, p);
        case .TREE; 
            draw_tree(p);
        case .ROCK; 
            draw_rock(p);
        case .HOUSE; 
            draw_house(ctx, p);
        case .SWITCH;
            draw_switch(p, highlighted);
        case .LAMP;
            draw_lamp(p, entity.enabled);
    }
}

draw_character :: (ctx: *Render_Context, position: Vector3) {
    rlPushMatrix();

    rlTranslatef(position.x, position.y, position.z);
    rlRotatef(ctx.camera.yaw * 180.0 / PI, 0, 1, 0);
    
    DrawCube(
        .{0, 0.6, 0},
        0.8, 1.2, 0.2,
        RED
    );

    DrawCubeWires(
        .{0, 0.6, 0},
        0.8, 1.2, 0.2,
        BLACK
    );

    rlPopMatrix();
}

draw_tree :: (p: Vector3) {
    DrawCylinder(p, 0.15, 0.2, 1.5, 8, .{110, 75, 45, 255});
    DrawCylinder(p + Vector3.{0, 0.8, 0}, 0, 1.0, 2.5, 8, .{65, 110, 65, 255});
}

draw_rock :: (p: Vector3) {
    DrawSphere(p, 0.2, ROCK_COLOR);
}

draw_house :: (ctx: *Render_Context, p: Vector3) {
    DrawModel(ctx.resources.house, p, 1.0, WHITE);
}

draw_switch :: (p: Vector3, highlighted := false) {
    draw_box(p, 0.2, 0.2, 1, DARKBLUE, 0, highlighted);
    draw_box(p, 0.3, 0.3, 0.3, DARKPURPLE, 0.8, highlighted);
    draw_box(p + Vector3.{0.125, 0, 0}, 0.2, 0.2, 0.1, RED, 0.9, highlighted);
}

draw_lamp :: (p: Vector3, enabled := false) {
    draw_box(p, 0.6, 0.6, 0.2, DARKGRAY);
    draw_box(p, 0.5, 0.5, 2.5, LIGHTGRAY);
    color := GRAY;
    
    if enabled color = GOLD; 
    draw_box(p, 1.0, 1.0, 1.0, color, 2.5);
}

draw_box :: (position: Vector3, width: float, depth: float, height: float, color: Color, base_y := 0.0, highlighted := false) {
    center := position + Vector3.{0, base_y + height * 0.5, 0};

    DrawCube(center, width, height, depth, color);
    outline_color := Color.{40, 40, 40, 255};
    if highlighted outline_color = RAYWHITE;
    
    DrawCubeWires(center, width, height, depth, outline_color);
}

draw_render_target :: (target: RenderTexture2D) {
    DrawTexturePro(
        target.texture, 
        .{0, 0, xx VIRTUAL_WIDTH, xx -VIRTUAL_HEIGHT },
        get_viewport(),
        .{},
        0,
        WHITE,
    );
}

draw_tile_outline :: (t: *Terrain, x: int, z: int, color := WHITE) {
    cell := terrain_cell(t, x, z);

    offset := Vector3.{0, 0.02, 0};

    a := cell.a + offset;
    b := cell.b + offset;
    c := cell.c + offset;
    d := cell.d + offset;

    DrawLine3D(a, b, color);
    DrawLine3D(b, c, color);
    DrawLine3D(c, d, color);
    DrawLine3D(d, a, color);
}

draw_terrain :: (ctx: *Render_Context) {
    terrain := ctx.terrain;
    
    material := terrain.material;
    material.shader = ctx.resources.lighting.shader;

    if terrain.dirty {
        update_terrain_mesh(terrain);
    }
    
    DrawMesh(terrain.mesh, material, MatrixIdentity());
}

draw_tps :: (tps: float, pos: Vector2i) {
    DrawText(temp_c_string(tprint("% TPS", tps)), pos.x, pos.y, 20, LIME);
}

interpolated_position :: inline (entity: *Entity, alpha: float) -> Vector2 {
    return entity.previous_position + (entity.position - entity.previous_position) * alpha;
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
