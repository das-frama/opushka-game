Terrain :: struct {
    width, height: int;
    heights: []float;

    cell_size := 1.0;
    
    materials: []Terrain_Material;
}

Terrain_Cell :: struct {
    a, b, c, d: Vector3;
}

Terrain_Material :: enum u8 {
    GRASS;
    DIRT;
    SAND;
    ROCK;
}

init_terrain :: (terrain: *Terrain, width: int, height: int) {
    terrain.width = width;
    terrain.height = height;

    terrain.materials = NewArray(width * height, Terrain_Material);
    terrain.heights = NewArray((width+1) * (height+1), float);

    for *terrain.materials {
        it.* = .GRASS;
    }
    for *terrain.heights {
        it.* = 1.0;
    }
}

destroy_terrain :: (terrain: *Terrain) {
    array_free(terrain.materials);
    array_free(terrain.heights);
}

cell_index :: inline (t: *Terrain, x: int, z: int) -> int {
    return z * t.width + x;
}

vertex_index :: inline (t: *Terrain, x: int, z: int) -> int {
    return z * (t.width+1) + x;
}

cell_in_bounds :: inline (t: *Terrain, x: int, z: int) -> bool {
    return x >= 0 && x < t.width && z >= 0 && z < t.height;
}

vertex_in_bounds :: inline (t: *Terrain, x: int, z: int) -> bool {
    return x >= 0 && x <= t.width && z >= 0 && z <= t.height;
}

terrain_vertex :: inline (t: *Terrain, x: int, z: int) -> Vector3 {
    h := t.heights[vertex_index(t, x, z)];

    return .{cast(float) (x * t.cell_size), h, cast(float) z * t.cell_size };
}

terrain_cell :: inline (t: *Terrain, x: int, z: int) -> Terrain_Cell {
    return .{
        terrain_vertex(t, x, z),
        terrain_vertex(t, x+1, z),
        terrain_vertex(t, x+1, z+1),
        terrain_vertex(t, x, z+1),
    };
}

terrain_height_at :: (t: *Terrain, p: Vector2) -> float {
    gx := p.x / t.cell_size;
    gz := p.y / t.cell_size;

    gx = clamp(gx, 0.0, cast(float) t.width);
    gz = clamp(gz, 0.0, cast(float) t.height);

    x := min(cast(int) floor(gx), t.width-1);
    z := min(cast(int) floor(gz), t.height-1);

    u := gx - cast(float) x;
    v := gz - cast(float) z;

    a := t.heights[vertex_index(t, x, z)];
    b := t.heights[vertex_index(t, x+1, z)];
    c := t.heights[vertex_index(t, x+1, z+1)];
    d := t.heights[vertex_index(t, x, z+1)];

    if u > v {
        return a + u * (b-a) + v * (c-b);
    }

    return a + v * (d-a) + u * (c-d);
}

terrain_position :: (t: *Terrain, p: Vector2) -> Vector3 {
    return .{p.x, terrain_height_at(t, p), p.y};
}

add_hill :: (t: *Terrain, center: Vector2, height: float, sigma: float) {
    for z: 0 .. t.height {
        for x: 0..t.width {
            dx := cast(float) x * t.cell_size - center.x;
            dz := cast(float) z * t.cell_size - center.y;

            distance_sq := dx*dx + dz*dz;
            influence := exp(-distance_sq / (2.0 * sigma * sigma));
            index := vertex_index(t, x, z);
            t.heights[index] += height * influence;
        }
    }
}

is_cell_walkable :: (t: *Terrain, x: int, z: int) -> bool {
    if !cell_in_bounds(t, x, z) return false;
    
    cell := terrain_cell(t, x, z);

    n1 := triangle_normal(cell.a, cell.d, cell.c);
    n2 := triangle_normal(cell.a, cell.c, cell.b);

    MIN_NORMAL_Y :: 0.70710678;

    if n1.y < MIN_NORMAL_Y return false;
    if n2.y < MIN_NORMAL_Y return false;

    return true;
}

is_terrain_walkable :: (t: *Terrain, bounds: Rectangle) -> bool {
    x_min : s32 = xx floor(bounds.x / t.cell_size);
    x_max : s32 = xx (ceil((bounds.x + bounds.width) / t.cell_size) - 1);
    
    z_min : s32 = xx floor(bounds.y / t.cell_size);
    z_max : s32 = xx (ceil((bounds.y + bounds.height) / t.cell_size) - 1);

    for z : z_min .. z_max {
        for x : x_min .. x_max {
            if !is_cell_walkable(t, x, z) return false;
        }
    }

    return true;
}
