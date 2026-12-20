Entity_ID :: #type,distinct u32;

INVALID_ENTITY_ID :: cast(Entity_ID) 0;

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
    
    position: Vector2;
    elevation: float;
    
    // Движение
    speed: float;
    direction: Vector2;
    
    // Состояние
    enabled: bool;
    
    // Связи
    target: Entity_ID;
}

Entity_Flags :: enum_flags u32 {
    COLLIDABLE;
    INTERACTABLE;
    INSPECTABLE;
    MOVABLE;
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
            return centered_rect(p, 5.0, 4.0);
            
    }

    return .{};
}

find_entity :: (world: *World, id: Entity_ID) -> *Entity {
    for *world.entities {
        if it.id == id return it;
    }

    return null;
}

find_nearest_entity :: (world: *World, position: Vector2, flags: Entity_Flags, exclude: Entity_ID, radius := 1.5) -> *Entity {
    nearest: *Entity;
    nearest_distance_sq := radius * radius;
    
    for *world.entities {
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

interact :: (world: *World, entity: *Entity) {
    if entity.kind == .SWITCH {
        entity.enabled = !entity.enabled;

        target := find_entity(world, entity.target);
        if target && target.kind == .LAMP {
            target.enabled = entity.enabled;
        }
    }
}

spawn_entity :: (world: *World, entity: Entity) -> Entity_ID {
    o := entity;
    
    o.id = cast(Entity_ID) world.next_entity_id;
    world.next_entity_id += 1;

    array_add(*world.entities, o);

    return o.id;
}

make_character :: (position: Vector2, name: string) -> Entity {
    return .{
        kind = .CHARACTER,
        position = position,
        name = name,
        speed = 4.0,
        flags = .COLLIDABLE | .MOVABLE | .INSPECTABLE,
    };
}

make_lamp :: (position: Vector2) -> Entity {
    return .{
        kind = .LAMP,
        name = "LAMP",
        position = position,
        flags = .COLLIDABLE | .INSPECTABLE,
    };
}

make_switch :: (position: Vector2, target: Entity_ID) -> Entity {
    return Entity.{
        kind = .SWITCH,
        position = position,
        name = "SWITCH",
        target = target,
        flags = .COLLIDABLE | .INTERACTABLE | .INSPECTABLE,
    };
}

make_house :: (position: Vector2) -> Entity {
    return Entity.{
        kind = .HOUSE,
        position = position,
        flags = .COLLIDABLE,
    };
}

make_tree :: (position: Vector2) -> Entity {
    return Entity.{
        kind = .TREE,
        position = position,
        flags = .COLLIDABLE,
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