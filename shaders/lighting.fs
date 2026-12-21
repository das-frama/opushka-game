#version 330

in vec3 fragNormal;
in vec4 fragColor;

uniform vec3 sunDirection;
uniform float ambient;
uniform float diffuse;

out vec4 finalColor;

void main() {
    vec3 normal = normalize(fragNormal);

    float intensity = max(dot(normal, sunDirection), 0.0);
    float lighting = ambient + intensity * diffuse;

    finalColor = vec4(fragColor.rgb * lighting, fragColor.a);
}