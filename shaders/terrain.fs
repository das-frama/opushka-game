#version 330

in vec3 fragNormal;
in vec4 fragColor;

out vec4 finalColor;

void main() {
    vec3 sunDirection = normalize(vec3(0.6, 0.8, 0.4));

    float ambient = 0.45;
    float diffuse = max(dot(normalize(fragNormal), sunDirection), 0.0);

    float lighting = ambient + diffuse * 0.65;

    finalColor = vec4(fragColor.rgb * lighting, fragColor.a);
}