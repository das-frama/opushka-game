#version 330

in vec3 fragNormal;
in vec4 fragColor;
in vec2 fragTexCoord;
in vec2 splatUV;

uniform vec3 sunDirection;
uniform float ambient;
uniform float diffuse;
uniform sampler2D texture0;
uniform sampler2D texture1;
uniform vec4 colDiffuse;

out vec4 finalColor;

void main() {
    vec3 normal = normalize(fragNormal);

    float intensity = max(dot(normal, sunDirection), 0.0);
    float lighting = ambient + intensity * diffuse;

    vec4 texelColor = texture(texture0, fragTexCoord);
    vec4 baseColor = texelColor * fragColor * colDiffuse;
    vec4 weights = texture(texture1, splatUV);

    finalColor = vec4(baseColor.rgb * lighting, baseColor.a);
}