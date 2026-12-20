Editor :: struct {
    tool: Editor_Tool;

    brush_radius := 2.0;
    brush_strength := 1.0;

    selected_tile: Tile_Kind;
    selected_kind: Entity_Kind;
    selected_entity: Entity_ID;
}

Editor_Tool :: enum {
    SELECT;
    PAINT_TERRAIN;
    RAISE;
    LOWER;
    SMOOTH;
    FLATTEN;
    PLACE_ENTITY;
    REMOVE_ENTITY;
    PAINT_VEGETATION;
}