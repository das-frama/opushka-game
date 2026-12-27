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
uniform sampler2D texture2;
uniform sampler2D texture3;
uniform sampler2D texture4;
uniform vec4 colDiffuse;

out vec4 finalColor;

void main() {
    vec3 normal = normalize(fragNormal);

    float intensity = max(dot(normal, sunDirection), 0.0);
    float lighting = ambient + intensity * diffuse;

    vec3 grass = texture(texture0, fragTexCoord).rgb;
    vec3 dirt  = texture(texture2, fragTexCoord).rgb;
    vec3 sand  = texture(texture3, fragTexCoord).rgb;
    vec3 rock  = texture(texture4, fragTexCoord).rgb;
    
    vec4 weights = texture(texture1, splatUV);
    
    vec3 baseColor = grass * weights.r + 
                     dirt  * weights.g + 
                     sand  * weights.b + 
                     rock  * weights.a;
    
    finalColor = vec4(baseColor * lighting, 1.0);
}