varying mediump vec2 v_TexCoord;
uniform sampler2D u_Tex0;
uniform lowp float u_Level;

void main() {
    vec4 base = texture2D(u_Tex0, v_TexCoord);
    vec3 lumCoeff = vec3(0.25, 0.65, 0.1);
    float lum = dot(lumCoeff, base.rgb);
    vec3 blend = vec3(lum);
    float L = min(1.0, max(0.0, 10.0 * (lum - 0.45 )));
    vec3 result1 = 2.0 * base.rgb * blend;
    vec3 result2 = 1.0 - 2.0 * (1.0 - blend) * (1.0 - base.rgb);
    vec3 newColor = mix(result1, result2, L);
    float opacity = 1.0;
    float A2 = opacity * base.a;
    gl_FragColor = vec4(mix(base.rgb, newColor, u_Level), base.a);
}
