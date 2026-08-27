uniform float u_GlobalTime;
uniform sampler2D u_Tex0;
varying vec2 v_TexCoord;
uniform float u_Level;
uniform float u_ShaderFactor;

const float duration = 5.0;
const float PI = 3.1415926535897932384626433832795;
const float m = 8.0;
const float q = 0.8;

vec3 effect(vec2 fragCoord)
{
    vec2 p = -1.0 + 2.0 * fragCoord;
    float tm1 = (1.0 + cos(u_GlobalTime * duration))/2.0;
    float tm2 = (1.0 + cos(u_GlobalTime * duration*0.8))/2.0;
    float tm3 = (1.0 + cos(u_GlobalTime * duration*0.6))/2.0;
    float tm4 = (1.0 + cos(u_GlobalTime * duration*0.4))/2.0;
    vec3 gradient = vec3(0.0);
    vec2 star_pos1 = vec2( 1.0,-1.0);
    vec2 star_pos2 = vec2(-1.0, 1.0);
    vec2 star_pos3 = vec2( 1.0, 1.0);
    vec2 star_pos4 = vec2(-1.0,-1.0);
    gradient += vec3(0.09,0.06,0.03) * (tm1 / (pow(abs(length(star_pos1 - p)), q * u_ShaderFactor))) * m;
    gradient += vec3(0.03,0.09,0.06) * (tm2 / (pow(abs(length(star_pos2 - p)), q * u_ShaderFactor))) * m;
    gradient += vec3(0.06,0.03,0.09) * (tm3 / (pow(abs(length(star_pos3 - p)), q * u_ShaderFactor))) * m;
    gradient += vec3(0.09,0.03,0.09) * (tm4 / (pow(abs(length(star_pos4 - p)), q * u_ShaderFactor))) * m;
    return gradient;
}

void main()
{
    vec3 col = texture2D(u_Tex0, v_TexCoord).rgb;
    vec3 ocol = pow(abs(pow(abs(col),vec3(0.4545)) * effect(v_TexCoord)), vec3(2.2)) * u_ShaderFactor;
    gl_FragColor = vec4(mix(col, ocol, u_Level),1.0);
}
