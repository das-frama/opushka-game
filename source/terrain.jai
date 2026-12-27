Terrain :: struct {
    width, height: int;
    cell_size := 1.0;
    
    heights: []float;
    materials: []Terrain_Material;

    mesh: Mesh;
    material: Material;
    splatmap: Texture2D;

    mesh_dirty: bool;
    splatmap_dirty: bool;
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

init_terrain :: (terrain: *Terrain, width: int, height: int, cell_size := 1.0) {
    terrain.width = width;
    terrain.height = height;
    terrain.cell_size = cell_size;

    terrain.materials = NewArray(width * height, Terrain_Material);
    terrain.heights = NewArray((width+1) * (height+1), float);

    for *terrain.materials {
        it.* = .GRASS;
    }
    for *terrain.heights {
        it.* = 1.0;
    }

    terrain.material = LoadMaterialDefault();

    grass := load_terrain_texture("assets/textures/grass.png");
    dirt  := load_terrain_texture("assets/textures/dirt.png");
    sand  := load_terrain_texture("assets/textures/sand.png");
    rock  := load_terrain_texture("assets/textures/rock.png");
    
    SetMaterialTexture(*terrain.material, .MATERIAL_MAP_ALBEDO, grass);
    SetMaterialTexture(*terrain.material, .MATERIAL_MAP_NORMAL, dirt);
    SetMaterialTexture(*terrain.material, .MATERIAL_MAP_ROUGHNESS, sand);
    SetMaterialTexture(*terrain.material, .MATERIAL_MAP_OCCLUSION, rock);
}

destroy_terrain :: (terrain: *Terrain) {
    UnloadMaterial(terrain.material);
    UnloadMesh(terrain.mesh);
    
    array_free(terrain.materials);
    array_free(terrain.heights);
}

load_terrain_texture :: (path: string) -> Texture2D {
    texture := LoadTexture(temp_c_string(path));
    assert(IsTextureValid(texture));

    GenTextureMipmaps(*texture);

    SetTextureWrap(texture, .TEXTURE_WRAP_REPEAT);
    
    SetTextureFilter(texture, .TEXTURE_FILTER_TRILINEAR);
    SetTextureFilter(texture, .TEXTURE_FILTER_ANISOTROPIC_8X);

    return texture;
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

build_terrain_mesh :: (terrain: *Terrain) {
    mesh := *terrain.mesh;

    mesh.triangleCount = xx (terrain.width * terrain.height * 2);
    mesh.vertexCount = mesh.triangleCount * 3;

    mesh.vertices = xx MemAlloc(xx (mesh.vertexCount * 3 * size_of(float)));
    mesh.normals = xx MemAlloc(xx (mesh.vertexCount * 3 * size_of(float)));
    mesh.colors = xx MemAlloc(xx (mesh.vertexCount * 4 * size_of(u8)));
    mesh.texcoords = xx MemAlloc(xx (mesh.vertexCount * 2 * size_of(float)));
    
    fill_terrain_mesh(terrain);
    
    UploadMesh(*terrain.mesh, true);

    build_splatmap(terrain);

    terrain.mesh_dirty = false;
    terrain.splatmap_dirty = false;
}

update_terrain_mesh :: (terrain: *Terrain) {
    fill_terrain_mesh(terrain);

    mesh := terrain.mesh;
    
    UpdateMeshBuffer(mesh, 0, mesh.vertices, xx (mesh.vertexCount * 3 * size_of(float)), 0);
    UpdateMeshBuffer(mesh, 2, mesh.normals, xx (mesh.vertexCount * 3 * size_of(float)), 0);

    terrain.mesh_dirty = false;
}

fill_terrain_mesh :: (terrain: *Terrain) {
    mesh := *terrain.mesh;
    
    index := 0;
    for z: 0 .. terrain.height-1 {
        for x: 0..terrain.width-1 {
            cell := terrain_cell(terrain, x, z);
            color := WHITE;

            write_triangle(mesh, index+0, cell.a, cell.d, cell.c, color);
            write_triangle(mesh, index+3, cell.a, cell.c, cell.b, color);

            index += 6;
        }
    }
    
    assert(index == mesh.vertexCount);
}

terrain_material_color :: (material: Terrain_Material) -> Color {
    if #complete material == {
        case .GRASS; return WHITE;
        case .DIRT;  return WHITE;
        case .SAND;  return WHITE;
        case .ROCK;  return WHITE;
    }
} 

write_triangle :: (mesh: *Mesh, index: int, a: Vector3, b: Vector3, c: Vector3, color: Color) {
    normal := triangle_normal(a, b, c);

    write_vertex(mesh, index + 0, a, normal, color);
    write_vertex(mesh, index + 1, b, normal, color);
    write_vertex(mesh, index + 2, c, normal, color);
}

write_vertex :: (mesh: *Mesh, index: int, position: Vector3, normal: Vector3, color: Color) {
    mesh.vertices[index * 3 + 0] = position.x;
    mesh.vertices[index * 3 + 1] = position.y;
    mesh.vertices[index * 3 + 2] = position.z;
    
    mesh.normals[index * 3 + 0] = normal.x;
    mesh.normals[index * 3 + 1] = normal.y;
    mesh.normals[index * 3 + 2] = normal.z;
    
    mesh.colors[index * 4 + 0] = color.r;
    mesh.colors[index * 4 + 1] = color.g;
    mesh.colors[index * 4 + 2] = color.b;
    mesh.colors[index * 4 + 3] = color.a;

    u := position.x / 8.0;
    v := position.z / 8.0;
    mesh.texcoords[index * 2 + 0] = u;
    mesh.texcoords[index * 2 + 1] = v;
}

average_height :: (terrain: *Terrain, x: int, z: int) -> float {
    sum: float;
    count := 0;

    for dz : -1 .. 1 {
        for dx : -1 .. 1 {
            nx := x + dx;
            nz := z + dz;

            if !vertex_in_bounds(terrain, nx, nz) continue;
            
            index := vertex_index(terrain, nx, nz);
            sum += terrain.heights[index];
            count += 1;
        }
    }

    return sum / cast(float) count;
}

terrain_material_weights :: (material: Terrain_Material) -> Color {
    if #complete material == {
        case .GRASS; return .{255, 0, 0, 0};
        case .DIRT;  return .{0, 255, 0, 0};
        case .SAND;  return .{0, 0, 255, 0};
        case .ROCK;  return .{0, 0, 0, 255};
    }
}

build_splatmap_pixels :: (terrain: *Terrain) -> []Color {
    map := NewArray(terrain.materials.count, Color,, allocator = temp);
    
    for terrain.materials {
         map[it_index] = terrain_material_weights(it);
    }

    return map;
}

build_splatmap :: (terrain: *Terrain) {
    pixels := build_splatmap_pixels(terrain);

    image := Image.{
        data = pixels.data,
        width = xx terrain.width,
        height = xx terrain.height,
        mipmaps = 1,
        format = .PIXELFORMAT_UNCOMPRESSED_R8G8B8A8
    };

    terrain.splatmap = LoadTextureFromImage(image);

    SetTextureFilter(terrain.splatmap, .TEXTURE_FILTER_BILINEAR);
    SetTextureWrap(terrain.splatmap, .TEXTURE_WRAP_CLAMP);
    SetMaterialTexture(*terrain.material, .MATERIAL_MAP_METALNESS, terrain.splatmap);
}