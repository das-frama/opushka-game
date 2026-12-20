GRASS_COLOR  :: Color.{120, 140,  88, 255};
DIRT_COLOR   :: Color.{181, 154, 112, 255};
WATER_COLOR  :: Color.{ 80, 125, 137, 255};
SAND_COLOR   :: Color.{204, 184, 139, 255};
BRIDGE_COLOR :: Color.{140, 140, 140, 255};
ROCK_COLOR   :: Color.{180, 180, 180, 255};

Render_Context :: struct {
    camera: *Game_Camera;
    terrain: *Terrain;
    lighting: *Lighting;
    
    hovered_entity: Entity_ID;
    debug_draw: bool;
}

Render_Resources :: struct {
    target: RenderTexture2D;
    font: Font;
}

world_to_3d :: inline (p: Vector2, height := 0.0) -> Vector3 {
    return .{ p.x, height, p.y };
}

world_to_2d :: inline (p: Vector3) -> Vector2 {
    return .{ p.x, p.z };
}

draw_entity :: (ctx: *Render_Context, entity: *Entity) {
    highlighted := ctx.hovered_entity == entity.id;

    p := terrain_position(ctx.terrain, entity.position);
    
    if entity.kind == {
        case .CHARACTER;
            draw_character(ctx, p);
        case .TREE; 
            draw_tree(p);
        case .ROCK; 
            draw_rock(p);
        case .HOUSE; 
            draw_house(p);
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

draw_house :: (p: Vector3) {
    draw_box(p, 5, 4, 0.25, GRAY);
    draw_box(p, 5, 4, 2, BEIGE, 0.25);
    draw_box(p, 5.5, 4.5, 0.5, MAROON, 2.25);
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
    light := ctx.lighting;

    sun := sun_direction(light);
    
    for z: 0 .. terrain.height - 1 {
        for x: 0 .. terrain.width - 1 {
            cell := terrain_cell(terrain, x, z);

            material := terrain.materials[cell_index(terrain, x, z)];

            color: Color;

            if #complete material == {
                case .GRASS; color = GRASS_COLOR;
                case .DIRT; color = DIRT_COLOR;
                case .SAND; color = SAND_COLOR;
                case .ROCK; color = ROCK_COLOR;
            }

            n1 := triangle_normal(cell.a, cell.d, cell.c);
            n2 := triangle_normal(cell.a, cell.c, cell.b);

            i1 := light_intensity(n1, sun, light.ambient, light.diffuse);
            i2 := light_intensity(n2, sun, light.ambient, light.diffuse);

            DrawTriangle3D(cell.a, cell.d, cell.c, shade_color(color, i1));
            DrawTriangle3D(cell.a, cell.c, cell.b, shade_color(color, i2));

            if ctx.debug_draw {
                DrawLine3D(cell.a, cell.b, DARKGREEN);
                DrawLine3D(cell.a, cell.d, DARKGREEN);
                DrawLine3D(cell.a, cell.c, DARKGREEN);
            }
        }
    }
}