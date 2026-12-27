Lighting_Shader :: struct {
    shader: Shader;

    loc_sun_direction: s32;
    loc_ambient: s32;
    loc_diffuse: s32;
    loc_terrain_size: s32;
}

sun_direction :: (sun: *Sun) -> Vector3 {
    az := sun.azimuth * PI / 180.0;
    el := sun.elevation * PI / 180.0;

    return .{ cos(el) * sin(az), sin(el), cos(el) * cos(az) };
}

init_lighting :: (lighting: *Lighting_Shader, fragment_path: string) {
    assert(FileExists(temp_c_string(fragment_path)));
    
    lighting.shader = LoadShader(
        "shaders/lighting.vs",
        temp_c_string(fragment_path),
    );

    shader := lighting.shader;
    lighting.loc_sun_direction = GetShaderLocation(shader, "sunDirection");
    lighting.loc_ambient = GetShaderLocation(shader, "ambient");
    lighting.loc_diffuse = GetShaderLocation(shader, "diffuse");
    lighting.loc_terrain_size = GetShaderLocation(shader, "terrainSize");
}

destroy_lighting :: (lighting: *Lighting_Shader) {
    UnloadShader(lighting.shader);
}

update_lighting :: (lighting: *Lighting_Shader, sun: *Sun) {
    shader := lighting.shader;
    direction := sun_direction(sun);
    
    SetShaderValue(shader, lighting.loc_sun_direction, *direction, .SHADER_UNIFORM_VEC3);
    SetShaderValue(shader, lighting.loc_ambient, *sun.ambient, .SHADER_UNIFORM_FLOAT);
    SetShaderValue(shader, lighting.loc_diffuse, *sun.diffuse, .SHADER_UNIFORM_FLOAT);
}