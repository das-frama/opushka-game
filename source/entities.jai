INVALID_ENTITY_ID :: Entity_ID.{ 0, 0 };

INTERACTION_RADIUS :: 1.5;

Entity :: struct {
    id: Entity_ID;
    prefab_id: Prefab_ID = INVALID_PREFAB_ID;
    model_id: Model_ID;

    kind: Entity_Kind;
    flags: Entity_Flags;

    name: string;

    position: Vector2;
    previous_position: Vector2;
    elevation: float;
    collision_size: Vector2;
    collision_offset: Vector2;

    // Движение
    speed: float;
    direction: Vector2;

    // Состояние
    enabled: bool;
    npc_state: NPC_State = .IDLE;
    actions: [..] NPC_Action;
    next_action: int;

    // Связи
    target: Entity_ID;
}

Entity_Kind :: enum u8 {
    NONE;

    DECOR;
    CHARACTER;
    SWITCH;
    LAMP;
}

Entity_Flags :: enum_flags u32 {
    COLLIDABLE;
    INTERACTABLE;
    INSPECTABLE;
    MOVABLE;
    PERSISTENT;
}

entity_bounds :: (entity: *Entity, p: Vector2) -> Rectangle {
    return centered_rect(
        p + entity.collision_offset,
        entity.collision_size.x,
        entity.collision_size.y,
    );
}

find_nearest_entity :: (world: *World, position: Vector2, flags: Entity_Flags, exclude: Entity_ID, radius := INTERACTION_RADIUS) -> *Entity {
    nearest: *Entity;
    nearest_distance_sq := radius * radius;

    for *world.storage.entities {
        if it.id == exclude continue;
        if (it.flags & flags) != flags continue;

        delta := it.position - position;
        distance_sq := delta.x * delta.x + delta.y * delta.y;

        if distance_sq <= nearest_distance_sq {
            nearest = it;
            nearest_distance_sq = distance_sq;
        }
    }

    return nearest;
}

interact :: (world: *World, actor: *Entity, target: *Entity) -> bool {
    if actor.id == target.id return false;
    if (target.flags & .INTERACTABLE) == 0 return false;

    delta := actor.position - target.position;
    distance := delta.x * delta.x + delta.y * delta.y;
    if distance > INTERACTION_RADIUS * INTERACTION_RADIUS return false;

    lamp := find_entity(*world.storage, target.target);
    if target.kind == .SWITCH && lamp != null {
        target.enabled = !target.enabled;

        if lamp.kind == .LAMP {
            lamp.enabled = target.enabled;
            return true;
        }
    }

    return false;
}

make_character :: (position: Vector2, name: string, is_player := false) -> Entity {
    flags: Entity_Flags = .COLLIDABLE | .MOVABLE | .INSPECTABLE;
    if !is_player {
        flags |= .PERSISTENT;
    }

    return .{
        kind = .CHARACTER,
        position = position,
        name = name,
        speed = 4.0,
        flags = flags,
        collision_size = .{ 0.5, 0.5 },
    };
}

move_entity :: (world: *World, entity: *Entity, dt: float) {
    delta := entity.direction * entity.speed * dt;
    if delta.x == 0 && delta.y == 0 return;

    next := entity.position;
    next.x += delta.x;

    if can_move_to(world, entity, next) {
        entity.position.x = next.x;
    }

    next = entity.position;
    next.y += delta.y;

    if can_move_to(world, entity, next) {
        entity.position.y = next.y;
    }
}

clone_entity :: (source: Entity) -> Entity {
    result := source;

    result.name = copy_string(source.name);

    actions: [..] NPC_Action;
    array_copy(*actions, source.actions);
    result.actions = actions;

    return result;
}

free_entity_resources :: (entity: *Entity) {
    free(entity.name);
    array_free(entity.actions);
}
