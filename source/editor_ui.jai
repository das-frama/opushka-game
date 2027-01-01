EDITOR_PANEL_WIDTH :: 320;

UI_Layout :: struct {
    x, y: float;
    width: float;

    spacing := 6.0;
    row_height := 28.0;
}

init_editor_ui :: (editor: *Editor) {
    font_size :: 18;
    editor.font = load_font("assets/fonts/Bluecurve-Regular.ttf", font_size, true);
    GuiSetFont(editor.font);
    GuiSetStyle(.DEFAULT, xx GuiDefaultProperty.TEXT_SIZE, font_size);
}

destroy_editor_ui :: (editor: *Editor) {
    UnloadFont(editor.font);
}

draw_editor_ui :: (editor: *Editor, sun: *Sun, prefabs: *Prefab_Catalog) {
    ui := begin_editor_panel();

    draw_tool_selector(editor, *ui);

    ui_space(*ui);

    if #complete editor.tool == {
        case .SELECT;
            draw_selection_controls(editor, *ui);
        case .SCULPT;
            draw_sculpt_controls(editor, *ui);
        case .PAINT;
            draw_paint_controls(editor, *ui);
        case .PLACE;
            draw_placement_controls(editor, *ui, prefabs);
        case .VEGETATION;
            draw_vegetation_controls(editor, *ui);
    }

    ui_space(*ui);

    draw_sun_controls(sun, *ui);
}

editor_panel_bounds :: () -> Rectangle {
    return .{ 0, 0, EDITOR_PANEL_WIDTH, xx GetScreenHeight() };
}

#scope_file

draw_tool_selector :: (editor: *Editor, ui: *UI_Layout) {
    GuiLabel(ui_row(ui), "Инструменты");

    row := ui_row(ui);
    ui_tool(editor, ui_column(row, 0, 2), .SELECT, "Выбор");
    ui_tool(editor, ui_column(row, 1, 2), .SCULPT, "Рельеф");

    row = ui_row(ui);
    ui_tool(editor, ui_column(row, 0, 2), .PAINT, "Покраска");
    ui_tool(editor, ui_column(row, 1, 2), .PLACE, "Объекты");

    ui_tool(editor, ui_row(ui), .VEGETATION, "Растительность");
}

draw_selection_controls :: (editor: *Editor, ui: *UI_Layout) {
    // todo
}

draw_sculpt_controls :: (editor: *Editor, ui: *UI_Layout) {
    draw_brush_radius(editor, ui);
    draw_brush_strength(editor, ui);

    ui_space(ui);

    GuiLabel(ui_row(ui), "ЛКМ – поднять");
    GuiLabel(ui_row(ui), "Shift – опустить");
    GuiLabel(ui_row(ui), "Ctrl – сгладить");
    GuiLabel(ui_row(ui), "F – выровнять");
}

draw_paint_controls :: (editor: *Editor, ui: *UI_Layout) {
    draw_materials_controls(editor, ui);

    ui_space(ui);

    draw_brush_radius(editor, ui);

    ui_space(ui);

    GuiLabel(ui_row(ui), "Shift – взять образец");
}

draw_materials_controls :: (editor: *Editor, ui: *UI_Layout) {
    GuiLabel(ui_row(ui), "Материал");

    row := ui_row(ui);
    if gui_image_button(ui_column(row, 0, 4), editor.terrain_materials[Terrain_Material.GRASS]) {
        editor.selected_material = .GRASS;
    }
    if gui_image_button(ui_column(row, 1, 4), editor.terrain_materials[Terrain_Material.DIRT]) {
        editor.selected_material = .DIRT;
    }
    if gui_image_button(ui_column(row, 2, 4), editor.terrain_materials[Terrain_Material.SAND]) {
        editor.selected_material = .SAND;
    }
    if gui_image_button(ui_column(row, 3, 4), editor.terrain_materials[Terrain_Material.ROCK]) {
        editor.selected_material = .ROCK;
    }
}

draw_placement_controls :: (editor: *Editor, ui: *UI_Layout, prefabs: *Prefab_Catalog) {
    GuiLabel(ui_row(ui), "Объекты");

    for *prefabs.prefabs {
        active := editor.selected_prefab == it.prototype.prefab_id;
        GuiToggle(ui_row(ui), it.label.data, *active);
        if active {
            editor.selected_prefab = it.prototype.prefab_id;
        }
    }
}

draw_vegetation_controls :: (editor: *Editor, ui: *UI_Layout) {
    // todo
}

draw_brush_radius :: (editor: *Editor, ui: *UI_Layout) {
    GuiLabel(ui_row(ui), "Радиус");

    radius: float = xx editor.brush_radius;
    GuiSliderBar(ui_row(ui), null, null, *radius, 0, 10);
    editor.brush_radius = xx round(radius);
}

draw_brush_strength :: (editor: *Editor, ui: *UI_Layout) {
    GuiLabel(ui_row(ui), "Сила кисти");

    strength: float = xx editor.brush_strength;
    GuiSliderBar(ui_row(ui), null, null, *strength, 0, 10);
    editor.brush_strength = xx round(strength);
}

draw_sun_controls :: (sun: *Sun, ui: *UI_Layout) {
    GuiLabel(ui_row(ui), "Солнце");

    GuiLabel(ui_row(ui), "Азимут");
    GuiSliderBar(ui_row(ui), null, null, *sun.azimuth, 0, 360);

    GuiLabel(ui_row(ui), "Высота");
    GuiSliderBar(ui_row(ui), "Elevation", null, *sun.elevation, 0, 90);

    GuiLabel(ui_row(ui), "Фоновый свет");
    GuiSliderBar(ui_row(ui), null, null, *sun.ambient, 0, 1);

    GuiLabel(ui_row(ui), "Рассеяный свет");
    GuiSliderBar(ui_row(ui), null, null, *sun.diffuse, 0, 1.5);
}

begin_editor_panel :: () -> UI_Layout {
    panel := editor_panel_bounds();
    GuiPanel(panel, "Редактор Опушки");

    return UI_Layout.{
        x = panel.x + 12,
        y = panel.y + 36,
        width = panel.width - 24,
    };
}

ui_space :: inline (ui: *UI_Layout, amount := 12.0) {
    ui.y += amount;
}

ui_row :: (ui: *UI_Layout, height := 0.0) -> Rectangle {
    h := ifx height > 0 then height else ui.row_height;

    rect := Rectangle.{ ui.x, ui.y, ui.width, h };
    ui.y += h + ui.spacing;

    return rect;
}

ui_column :: (row: Rectangle, index: int, count: int, spacing := 4.0) -> Rectangle {
    width := (row.width - spacing * (count - 1)) / count;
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

gui_image_button :: (bounds: Rectangle, tex: Texture2D, padding := 4.0) -> GuiResult {
    clicked := GuiButton(bounds, "");

    dest := Rectangle.{
        x = bounds.x + padding,
        y = bounds.y + padding,
        width = bounds.width - padding * 2,
        height = bounds.height - padding * 2,
    };

    src := Rectangle.{ 0, 0, xx tex.width, xx tex.height };

    tint := WHITE;
    if GuiGetState() == xx GuiState.STATE_DISABLED {
        tint = Fade(WHITE, 0.4);
    }

    DrawTexturePro(tex, src, dest, .{}, 0, tint);

    return clicked;
}
