uniform float u_GlobalTime;
uniform vec2 u_FragCenter;
uniform sampler2D u_Tex0;
varying vec2 v_TexCoord;

const float speed = 8.0;
const float strength = 0.10;
const float wavesize = 60.0;
const float wavesize2 = 5.0;

void main(void)
{
    vec2 cPos = gl_FragCoord.xy - u_FragCenter;
    float cLength = length(cPos)*3.0;
    vec2 uv = v_TexCoord.xy + ((cPos/cLength)*sin(cLength/wavesize-u_GlobalTime*speed)/wavesize2)*strength;
    gl_FragColor = texture2D(u_Tex0,uv);
}
