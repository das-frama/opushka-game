Inspector :: struct {
    opened: bool;
    selected: Entity_ID;
    
    cursor: int;

    history: [..]Inspector_Entity;
}

Inspector_Entity :: struct {
    id: Entity_ID;
    cursor: int;
}

inspector_open :: (inspector: *Inspector, id: Entity_ID) {
    inspector.opened = true;
    inspector.selected = id;
    inspector.cursor = 0;
    inspector.history.count = 0;
}

inspector_close :: (inspector: *Inspector) {
    inspector.opened = false;
    inspector.selected = INVALID_ENTITY_ID;
    inspector.cursor = 0;
    inspector.history.count = 0;
}

inspector_follow :: (inspector: *Inspector, id: Entity_ID) {
    if id == INVALID_ENTITY_ID return;
    if id == inspector.selected return;

    array_add(*inspector.history, .{
       id = inspector.selected,
       cursor = inspector.cursor,
    });

    inspector.selected = id;
    inspector.cursor = 0;
}

inspector_back :: (inspector: *Inspector) {
    if !inspector.history.count return;

    entry := peek(inspector.history);
    inspector.history.count -= 1;

    inspector.selected = entry.id;
    inspector.cursor = entry.cursor;
}

toggle_inspector :: (game: *Game) {
    if game.inspector.opened {
        inspector_close(*game.inspector);
        return;
    }

    player := get_player(game);
    
    inspectable := find_nearest_entity(*game.world, player.position, .INSPECTABLE, player.id);
    if inspectable {
        inspector_open(*game.inspector, inspectable.id);
    }
}

handle_inspector_input :: (inspector: *Inspector) {
    if IsKeyPressed(.KEY_BACKSPACE) {
        inspector_back(inspector);
        return;
    }

    if IsKeyPressed(.KEY_UP) {
        inspector.cursor -= 1;
    }
    
    if IsKeyPressed(.KEY_DOWN) {
        inspector.cursor += 1;
    }

    inspector.cursor = clamp(inspector.cursor, 0, 1);
}

draw_inspector :: (game: *Game) {
    inspector := *game.inspector;

    entity := find_entity(*game.world.storage, inspector.selected);
    if !entity return;
    
    ui := UI.{
        font = game.resources.font,
        cursor = .{36, 36},

        item_index = 0,
        selected_index = inspector.cursor,
        activate = IsKeyPressed(.KEY_ENTER),
    };

    background := Color.{25, 28, 31, 240};

    ui_panel(.{20, 20, 320, 220}, background);

    ui_property(*ui, "ID", tprint("%", entity.id));
    ui_property(*ui, "Тип", tprint("%", entity.kind));
    ui_property(*ui, "Имя", entity.name);
    ui_property(*ui, "Позиция", tprint("%", entity.position));
    ui_property(*ui, "Включён", tprint("%", entity.enabled));
    
    if ui_entity_reference(*ui, *game.world, "Цель", entity.target) {
        if find_entity(*game.world.storage, entity.target) {
            inspector_follow(inspector, entity.target);
        }
    }

    ui_space(*ui);
}
