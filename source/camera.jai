Game_Camera :: struct {
    using base: Camera3D;
    base.position = .{20, 20, 20};
    base.target = .{0, 0, 0};
    base.up = .{0, 1, 0};
    base.fovy = 35;
    base.projection = .CAMERA_PERSPECTIVE;
    
    yaw := PI / 4;
    pitch := PI / 5;
    distance := 30.0;
    
    sensitivity := 0.005;
}

handle_camera_input :: (camera: *Game_Camera) {
    // Вращение камеры.
    if IsMouseButtonDown(MOUSE_RIGHT_BUTTON) {
        delta := GetMouseDelta();
        camera.yaw -= delta.x * camera.sensitivity;
        camera.pitch += delta.y * camera.sensitivity;
        camera.pitch = clamp(camera.pitch, 10.0 * PI / 180, 85.0 * PI / 180);
    }
    
    // Зум камеры.
    camera.distance -= GetMouseWheelMove() * 2.0;
    camera.distance = clamp(camera.distance, 5.0, 80.0);
}

update_camera :: (game: *Game) {
    camera := *game.camera;
    
    focus: Vector2;
    if game.mode == {
        case .PLAY;   
            focus = interpolated_position(get_player(game), game.alpha);
        case .EDITOR; 
            focus = game.editor.position;
    }
    
    target := terrain_position(*game.world.terrain, focus);
    
    horizontal := camera.distance * cos(camera.pitch);
    
    offset := Vector3.{
        horizontal * sin(camera.yaw),
        camera.distance * sin(camera.pitch),
        horizontal * cos(camera.yaw),
    };

    camera.position = target + offset;
    camera.target = target;
}
