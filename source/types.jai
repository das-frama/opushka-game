Vector2i :: struct {
    x, y: s32;
    #overlay (x) component: [2] s32;
}

operator + :: (a: Vector2i, b: s32) -> Vector2i {
    return Vector2i.{ a.x + b, a.y + b };
}

operator * :: (a: Vector2i, b: s32) -> Vector2i {
    return Vector2i.{ a.x * b, a.y * b };
}

operator + :: (a: Vector2i, b: Vector2i) -> Vector2i {
    return Vector2i.{ a.x + b.x, a.y + b.y };
}

operator - :: (a: Vector2i, b: Vector2i) -> Vector2i {
    return Vector2i.{ a.x - b.x, a.y - b.y };
}

operator + :: (a: Vector2, b: Vector2i) -> Vector2 {
    return Vector2.{ a.x + b.x, a.y + b.y };
}

operator == :: (a: Vector2i, b: Vector2i) -> bool {
    return a.x == b.x && a.y == b.y;
}

operator != :: (a: Vector2i, b: Vector2i) -> bool {
    return a.x != b.x || a.y != b.y;
}

operator - :: (a: Vector2i) -> Vector2i {
    return .{ -a.x, -a.y };
}

round :: (x: float64) -> float64 {
    if x >= 0 return floor(x + 0.5);
    return ceil(x - 0.5);
}

triangle_normal :: inline (a: Vector3, b: Vector3, c: Vector3) -> Vector3 {
    return normalize(cross(b - a, c - a));
}

centered_rect :: inline (p: Vector2, width: float, depth: float) -> Rectangle {
    return .{ p.x - width * 0.5, p.y - depth * 0.5, width, depth };
}

world_to_3d :: inline (p: Vector2, height := 0.0) -> Vector3 {
    return .{ p.x, height, p.y };
}

world_to_2d :: inline (p: Vector3) -> Vector2 {
    return .{ p.x, p.z };
}
