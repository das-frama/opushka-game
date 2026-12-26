INVALID_ENTITY_ID :: Entity_ID.{0, 0};

INTERACTION_RADIUS :: 1.5;

Entity_Kind :: enum u8 {
    NONE;

    CHARACTER;
    
    TREE;
    ROCK;
    HOUSE;
    
    SWITCH;
    LAMP;
}

Entity :: struct {
    id: Entity_ID;
    kind: Entity_Kind;
    flags: Entity_Flags;
    name: string;
    model_id: Model_ID;
    
    position: Vector2;
    previous_position: Vector2;
    elevation: float;
    
    // Движение
    speed: float;
    direction: Vector2;
    
    // Состояние
    enabled: bool;
    npc_state: NPC_State = .IDLE;
    actions: [..]NPC_Action;
    next_action: int;
    
    // Связи
    target: Entity_ID;
}

Entity_Flags :: enum_flags u32 {
    COLLIDABLE;
    INTERACTABLE;
    INSPECTABLE;
    MOVABLE;
    PERSISTENT;
}

entity_bounds :: (kind: Entity_Kind, p: Vector2) -> Rectangle {
    if kind == {
        case .CHARACTER;
            return centered_rect(p, 0.5, 0.5);
            
        case .TREE; 
            return centered_rect(p, 0.4, 0.4);
            
        case .ROCK; 
            return centered_rect(p, 0.4, 0.4);
            
        case .LAMP; 
            return centered_rect(p, 0.6, 0.6);
            
        case .SWITCH; 
            return centered_rect(p, 0.3, 0.3);
            
        case .HOUSE;
            return centered_rect(p, 5.0, 8.0);
            
    }

    return .{};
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
    distance := delta.x*delta.x + delta.y*delta.y;
    if distance > INTERACTION_RADIUS * INTERACTION_RADIUS return false;
    
    if target.kind == .SWITCH {
        target.enabled = !target.enabled;

        lamp := find_entity(*world.storage, target.target);
        if lamp && lamp.kind == .LAMP {
            lamp.enabled = target.enabled;
            return true;
        }
    }

    return false;
}

make_character :: (position: Vector2, name: string, is_player := false) -> Entity {
    flags: Entity_Flags  = .COLLIDABLE | .MOVABLE | .INSPECTABLE;
    if !is_player {
        flags |= .PERSISTENT;
    }
    
    return .{
        kind = .CHARACTER,
        position = position,
        name = name,
        speed = 4.0,
        flags = flags,
    };
}

make_lamp :: (position: Vector2, model_id: Model_ID) -> Entity {
    return .{
        model_id = model_id,
        kind = .LAMP,
        name = "LAMP",
        position = position,
        flags = .COLLIDABLE | .INSPECTABLE | .PERSISTENT,
    };
}

make_switch :: (position: Vector2, target: Entity_ID, model_id: Model_ID) -> Entity {
    return Entity.{
        model_id = model_id,
        kind = .SWITCH,
        position = position,
        name = "SWITCH",
        target = target,
        flags = .COLLIDABLE | .INTERACTABLE | .INSPECTABLE | .PERSISTENT,
    };
}

make_house :: (position: Vector2, model_id: Model_ID) -> Entity {
    return Entity.{
        model_id = model_id,
        kind = .HOUSE,
        name = "House",
        position = position,
        flags = .COLLIDABLE | .PERSISTENT,
    };
}

make_tree :: (position: Vector2, model_id: Model_ID) -> Entity {
    return Entity.{
        model_id = model_id,
        kind = .TREE,
        name = "TREE",
        position = position,
        flags = .COLLIDABLE | .PERSISTENT,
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