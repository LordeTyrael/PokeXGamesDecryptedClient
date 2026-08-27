#define IS_DISTORTION
uniform float u_Time;
uniform sampler2D u_Tex0;
varying vec2 v_TexCoord;
uniform vec2 u_TexScale;
uniform vec2 u_MapCoord;
uniform float u_Level;
uniform float u_ShaderFactor;

const float speed = 8.0;
const float waveLength = 200.0;
const float waveLength2 = 125.0;
const float strength = 1.5;
const float centerSize = 300.0;
const float centerDecay = 3.0;

void main(void)
{
    vec2 b = vec2(u_TexScale.y/u_TexScale.x, 1.0);
    vec2 cPos = ((v_TexCoord.xy * b) - u_MapCoord )*1000.0;
    float cLength = length(cPos);
    vec2 offuv = ((cPos/cLength)*sin(cLength/waveLength-u_Time*speed*u_ShaderFactor)/waveLength2)*strength*u_ShaderFactor;
    float intensity = clamp(pow(cLength/centerSize, centerDecay), 0.0, u_Level);
    vec2 uv = v_TexCoord.xy + mix(vec2(0,0), offuv, intensity);
    gl_FragColor = texture2D(u_Tex0,uv);
}
