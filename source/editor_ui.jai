EDITOR_PANEL_WIDTH :: 240;

UI_Layout :: struct {
    x, y: float;
    width: float;

    spacing := 6.0;
    row_height := 28.0;
}

draw_editor_ui :: (editor: *Editor, sun: *Sun) {
    panel := editor_panel_bounds();
    GuiPanel(panel, "OPUSHKA EDITOR");

    ui := UI_Layout.{
        x = panel.x + 12,
        y = panel.y + 36,
        width = panel.width - 24,
    };

    GuiLabel(ui_row(*ui), "TOOLS");

    row := ui_row(*ui);
    ui_tool(editor, ui_column(row, 0, 2), .SELECT, "Select");
    ui_tool(editor, ui_column(row, 1, 2), .PAINT_TERRAIN, "Paint");
    
    row = ui_row(*ui);
    ui_tool(editor, ui_column(row, 0, 2), .RAISE, "Raise");
    ui_tool(editor, ui_column(row, 1, 2), .LOWER, "Lower");
    
    row = ui_row(*ui);
    ui_tool(editor, ui_column(row, 0, 2), .SMOOTH, "Smooth");
    ui_tool(editor, ui_column(row, 1, 2), .FLATTEN, "Flatten");

    ui.y += 12;

    if editor.tool == .PAINT_TERRAIN {
        draw_materials_controls(editor, *ui);
    }

    if editor.tool != .SELECT {
        draw_brush_controls(editor, *ui);
    }

    draw_sun_controls(sun, *ui);
}

editor_panel_bounds :: () -> Rectangle {
    return .{0, 0, EDITOR_PANEL_WIDTH, xx GetScreenHeight()};
}

draw_materials_controls :: (editor: *Editor, ui: *UI_Layout) {
    GuiGroupBox(ui_row(ui), "Terrain");
    
    if GuiButton(ui_row(ui), "Grass") {
        editor.selected_material = .GRASS;
    }
    if GuiButton(ui_row(ui), "Dirt") {
        editor.selected_material = .DIRT;
    }
    if GuiButton(ui_row(ui), "Sand") {
        editor.selected_material = .SAND;
    }
    if GuiButton(ui_row(ui), "Rock") {
        editor.selected_material = .ROCK;
    }
}

draw_brush_controls :: (editor: *Editor, ui: *UI_Layout) {
    GuiGroupBox(ui_row(ui), "Brush");
    GuiLabel(ui_row(ui), "Radius");
    
    radius: float = xx editor.brush_radius;
    GuiSliderBar(ui_row(ui), null, null, *radius, 0, 10);
    editor.brush_radius = xx round(radius);
}

draw_sun_controls :: (sun: *Sun, ui: *UI_Layout) {
    GuiGroupBox(ui_row(ui), "Sun");
    
    GuiSliderBar(ui_row(ui), "Azimuth", null, *sun.azimuth, 0, 360);
    GuiSliderBar(ui_row(ui), "Elevation", null, *sun.elevation, 0, 90);
    GuiSliderBar(ui_row(ui), "Ambient", null, *sun.ambient, 0, 1);
    GuiSliderBar(ui_row(ui), "Diffuse", null, *sun.diffuse, 0, 1.5);
}

ui_row :: (ui: *UI_Layout, height := 0.0) -> Rectangle {
    h := ifx height > 0 then height else ui.row_height;

    rect := Rectangle.{ ui.x, ui.y, ui.width, h };
    ui.y += h + ui.spacing;

    return rect;
}

ui_column :: (row: Rectangle, index: int, count: int, spacing := 4.0) -> Rectangle {
    width := (row.width - spacing * (count-1)) / count;
    return .{
        row.x + index * (width + spacing), 
        row.y,
        width,
        row.height,
    };
}

ui_tool :: (editor: *Editor, bounds: Rectangle, tool: Editor_Tool, label: string) {
    active := editor.tool == tool;

    GuiToggle(bounds, temp_c_string(label), *active);
    if active editor.tool = tool;
}