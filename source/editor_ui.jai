EDITOR_PANEL_WIDTH :: 240;

draw_editor_ui :: (editor: *Editor) {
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

    GuiGroupBox(.{10, 380, 220, 220 }, "Lighting");
    
    GuiLabel(.{20, 395, 200, 20}, "Azimuth");
    GuiSliderBar(.{20, 415, 200, 20}, null, null, *editor.lighting.azimuth, 0, 360);
    
    GuiLabel(.{20, 445, 200, 20}, "Elevation");
    GuiSliderBar(.{20, 464, 200, 20}, null, null, *editor.lighting.elevation, 0, 90);
    
    GuiLabel(.{20, 495, 200, 20}, "Ambient");
    GuiSliderBar(.{20, 515, 200, 20}, null, null, *editor.lighting.ambient, 0, 1);
    
    GuiLabel(.{20, 545, 200, 20}, "Diffuse");
    GuiSliderBar(.{20, 565, 200, 20}, null, null, *editor.lighting.diffuse, 0, 1.5);
}

editor_panel_bounds :: () -> Rectangle {
    return .{0, 0, EDITOR_PANEL_WIDTH, xx GetScreenHeight()};
}