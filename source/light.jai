Lighting :: struct {
    azimuth := 225.0;
    elevation := 35.0;

    ambient := 0.45;
    diffuse  := 0.65;
}

light_intensity :: inline (normal: Vector3, sun: Vector3, ambient: float, diffuse: float) -> float {
    factor := max(0.0, dot(normal, sun));

    return ambient + diffuse * factor;
}

shade_color :: inline (color: Color, intensity: float) -> Color {
    return .{
        xx clamp(color.r * intensity, 0.0, 255.0),
        xx clamp(color.g * intensity, 0.0, 255.0),
        xx clamp(color.b * intensity, 0.0, 255.0),
        color.a,
    };
}

sun_direction :: (light: *Lighting) -> Vector3 {
    az := light.azimuth * PI / 180.0;
    el := light.elevation * PI / 180.0;

    return .{ cos(el) * sin(az), sin(el), cos(el) * cos(az) };
}