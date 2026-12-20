TILE_SIZE :: 16;

Render_Context :: struct {
    camera: *Game_Camera;
    hovered_entity: Entity_ID;
    debug_draw: bool;
}

Render_Resources :: struct {
    target: RenderTexture2D;
    font: Font;
}

world_to_3d :: inline (position: Vector2, height := 0.0) -> Vector3 {
    return .{ position.x / TILE_SIZE, height, position.y / TILE_SIZE };
}

draw_terrain :: (world: *World) {
    for y: 0 .. world.height-1 {
        for x: 0 .. world.width-1 {
            tile := world.terrain[y * world.width + x];

            color: Color;
            if #complete tile == {
                case .GRASS;  color = GRASS_COLOR;
                case .DIRT;   color = DIRT_COLOR;
                case .WATER;  color = WATER_COLOR;
                case .SAND;   color = SAND_COLOR;
                case .BRIDGE; color = BRIDGE_COLOR;
            }

            center := Vector3.{ cast(float) x + 0.5, 0, cast(float) y + 0.5};
            DrawPlane(center, .{1, 1}, color);
        }
    }
}

draw_entity :: (ctx: *Render_Context, entity: *Entity) {
    highlighted := ctx.hovered_entity == entity.id;
    
    if entity.kind == {
        case .CHARACTER;
            draw_character(ctx, entity);
        case .TREE; 
            draw_tree(entity.position);
        case .ROCK; 
            draw_rock(entity.position);
        case .HOUSE; 
            draw_house(entity.position);
        case .SWITCH;
            draw_switch(entity.position, highlighted);
        case .LAMP;
            draw_lamp(entity.position, entity.enabled);
    }
}

draw_character :: (ctx: *Render_Context, entity: *Entity) {
    position := world_to_3d(entity.position);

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

draw_tree :: (position: Vector2) {
    root := world_to_3d(position);

    DrawCylinder(root, 0.15, 0.2, 1.5, 8, .{110, 75, 45, 255});
    DrawCylinder(root + Vector3.{0, 0.8, 0}, 0, 1.0, 2.5, 8, .{65, 110, 65, 255});
}

draw_rock :: (position: Vector2) {
    center := world_to_3d(position);
    DrawSphere(center, 3.0 / TILE_SIZE, ROCK_COLOR);
}

draw_house :: (p: Vector2) {
    center := p + Vector2.{40, 32};
    
    draw_box(center, 5, 4, 0.25, GRAY);
    draw_box(center, 5, 4, 2, BEIGE, 0.25);
    draw_box(center, 5.5, 4.5, 0.5, MAROON, 2.25);
}

draw_switch :: (p: Vector2, highlighted := false) {
    draw_box(p, 0.2, 0.2, 1, DARKBLUE, 0, highlighted);
    draw_box(p, 0.3, 0.3, 0.3, DARKPURPLE, 0.8, highlighted);
    draw_box(p + Vector2.{2, 0}, 0.2, 0.2, 0.1, RED, 0.9);
}

draw_lamp :: (p: Vector2, enabled := false) {
    draw_box(p, 0.6, 0.6, 0.2, DARKGRAY);
    draw_box(p, 0.5, 0.5, 2.5, LIGHTGRAY);
    color := GRAY;
    
    if enabled color = GOLD; 
    draw_box(p, 1.0, 1.0, 1.0, color, 2.5);
}

draw_box :: (position: Vector2, width: float, depth: float, height: float, color: Color, base_y := 0.0, highlighted := false) {
    center := world_to_3d(position, base_y + height * 0.5);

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

draw_tile_outline :: (x: int, y: int, color := WHITE) {
    px: float = xx x;
    pz: float = xx y;

    h :: 0.02;

    a := Vector3.{px, h, pz};
    b := Vector3.{px+1, h, pz};
    c := Vector3.{px+1, h, pz+1};
    d := Vector3.{px, h, pz+1};

    DrawLine3D(a, b, color);
    DrawLine3D(b, c, color);
    DrawLine3D(c, d, color);
    DrawLine3D(d, a, color);
}