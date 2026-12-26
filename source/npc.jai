NPC_State :: enum u8 {
    IDLE;
    MOVING;
    INTERACTING;
}

NPC_Action :: struct {
    state: NPC_State;
    target: Entity_ID;
}

update_npc :: (world: *World, entity: *Entity, dt: float) {
    entity.direction = .{};
    if entity.npc_state == .IDLE {
        if entity.next_action >= entity.actions.count return;
        
        action := entity.actions[entity.next_action];
        entity.target = action.target;
        entity.npc_state = action.state;
        entity.next_action += 1;
    }
    
    target := find_entity(*world.storage, entity.target);
    if target == null {
        entity.npc_state = .IDLE;
        return;
    }
    
    if #complete entity.npc_state == {
        case .IDLE;
            return;
            
        case .MOVING;
            destination := target.position;
            delta := destination - entity.position;
            distance := length(delta);
            step := entity.speed * dt;
            
            if distance > INTERACTION_RADIUS && step > 0 {
                entity.direction = delta / max(distance, step);
            } else if distance <= INTERACTION_RADIUS {
                entity.npc_state = .IDLE;
            }
        
        case .INTERACTING;
            interact(world, entity, target);
            entity.npc_state = .IDLE;
    }
}