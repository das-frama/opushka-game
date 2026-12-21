EDITOR_PANEL_WIDTH :: 240;

draw_editor_ui :: (editor: *Editor, sun: *Sun) {
    DrawRectangleLinesEx(get_viewport(), 10.0, GOLD);
    
    GuiPanel(editor_panel_bounds(), "OPUSHKA EDITOR");

    GuiGroupBox(.{10, 40, 220, 210}, "Terrain");
    
    if GuiButton(.{20, 60, 200, 30}, "Grass") {
        editor.selected_material = .GRASS;
    }
    if GuiButton(.{20, 95, 200, 30}, "Dirt") {
        editor.selected_material = .DIRT;
    }
    if GuiButton(.{20, 130, 200, 30}, "Sand") {
        editor.selected_material = .SAND;
    }
    if GuiButton(.{20, 165, 200, 30}, "Rock") {
        editor.selected_material = .ROCK;
    }

    GuiGroupBox(.{10, 270, 220, 90}, "Brush");
    GuiLabel(.{20, 285, 200, 20}, "Radius");
    
    radius: float = xx editor.brush_radius;

    GuiSliderBar(.{20, 310, 200, 20}, null, null, *radius, 0, 10);

    editor.brush_radius = xx round(radius);

    editor_draw_sun_controls(sun);
}

editor_panel_bounds :: () -> Rectangle {
    return .{0, 0, EDITOR_PANEL_WIDTH, xx GetScreenHeight()};
}

editor_draw_sun_controls :: (sun: *Sun) {
    GuiGroupBox(.{10, 380, 220, 140 }, "Sun");
    
    GuiSliderBar(.{60, 400, 160, 20}, "Azimuth", null, *sun.azimuth, 0, 360);
    GuiSliderBar(.{60, 425, 160, 20}, "Elevation", null, *sun.elevation, 0, 90);
    GuiSliderBar(.{60, 450, 160, 20}, "Ambient", null, *sun.ambient, 0, 1);
    GuiSliderBar(.{60, 475, 160, 20}, "Diffuse", null, *sun.diffuse, 0, 1.5);
}