UI :: struct {
    font: Font;

    cursor: Vector2;

    font_size := 20.0;
    line_height := 24.0;
    label_width := 120.0;

    primary: Color = .{225, 225, 215, 255};
    secondary: Color = .{140, 150, 155, 255};
    accent: Color = .{175, 205, 135, 255};

    selected_index: int;
    item_index: int;

    activate: bool;
}

ui_panel :: (bounds: Rectangle, color: Color) {
    DrawRectangleRec(bounds, color);
}

ui_text :: (ui: *UI, text: string, pos: Vector2, color: Color) {
    DrawTextEx(ui.font, temp_c_string(text), pos, ui.font_size, 0, color);
}

ui_property :: (ui: *UI, label: string, value: string) {
    p := ui.cursor;

    ui_text(ui, label, p, ui.secondary);

    p.x += ui.label_width;
    ui_text(ui, value, p, ui.primary);

    ui.cursor.y += ui.line_height;
}

ui_space :: (ui: *UI, height := 12.0) {
    ui.cursor.y += height;
}

ui_entity_reference :: (ui: *UI, world: *World, label: string, id: Entity_ID) -> bool {
    entity_target := find_entity(*world.storage, id);
    if !entity_target return false;
    
    index := ui.item_index;
    ui.item_index += 1;

    selected := index == ui.selected_index;

    color := ui.primary;
    if selected color = ui.accent;
    
    p := ui.cursor;
    ui_text(ui, label, p, ui.secondary);
    p.x += ui.label_width;
    ui_text(ui, tprint("% #%", entity_target.name, id), p, color);
    ui.cursor.y += ui.line_height;

    return selected && ui.activate;
}

draw_ui :: (game: *Game) {
    if game.inspector.opened {
        draw_inspector(game);
    }
}