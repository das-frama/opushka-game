EDITOR_PANEL_WIDTH :: 240;

draw_editor_ui :: (editor: *Editor) {
    DrawRectangleLinesEx(get_viewport(), 10.0, GOLD);
    
    GuiPanel(editor_panel_bounds(), "OPUSHKA EDITOR");

    GuiGroupBox(.{10, 40, 220, 210}, "Terrain");
    
    if GuiButton(.{20, 60, 200, 30}, "Grass") {
        editor.selected_tile = .GRASS;
    }
    if GuiButton(.{20, 95, 200, 30}, "Dirt") {
        editor.selected_tile = .DIRT;
    }
    if GuiButton(.{20, 130, 200, 30}, "Water") {
        editor.selected_tile = .WATER;
    }
    if GuiButton(.{20, 165, 200, 30}, "Sand") {
        editor.selected_tile = .SAND;
    }
    if GuiButton(.{20, 200, 200, 30}, "Bridge") {
        editor.selected_tile = .BRIDGE;
    }

    GuiGroupBox(.{10, 270, 220, 90}, "Brush");
    GuiLabel(.{20, 285, 200, 20}, "Radius");
    
    radius: float = xx editor.brush_radius;

    GuiSliderBar(.{20, 310, 200, 20}, null, null, *radius, 0, 10);

    editor.brush_radius = xx round(radius);
}

editor_panel_bounds :: () -> Rectangle {
    return .{0, 0, EDITOR_PANEL_WIDTH, xx GetScreenHeight()};
}