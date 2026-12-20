Game_Camera :: struct {
    using base: Camera3D;
    base.position = .{20, 20, 20};
    base.target = .{0, 0, 0};
    base.up = .{0, 1, 0};
    base.fovy = 20;
    base.projection = .CAMERA_ORTHOGRAPHIC;
    
    yaw := PI / 4;
    pitch := PI / 6;
    distance := 30.0;
    
    sensitivity := 0.005;
    zoom := 20.0;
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
    camera.zoom -= GetMouseWheelMove() * 1.5;
    camera.zoom = clamp(camera.zoom, 5.0, 60.0);
}

update_camera :: (game: *Game) {
    camera := *game.camera;
    player := get_player(game);
    
    focus: Vector2;
    if game.mode == {
        case .PLAY;   focus = get_player(game).position;
        case .EDITOR; focus = game.editor.position;
    }
    
    target := world_to_3d(focus);
    
    horizontal := camera.distance * cos(camera.pitch);
    
    offset := Vector3.{
        horizontal * sin(camera.yaw),
        camera.distance * sin(camera.pitch),
        horizontal * cos(camera.yaw),
    };

    camera.position = target + offset;
    camera.target = target;
    camera.fovy = camera.zoom;
}
