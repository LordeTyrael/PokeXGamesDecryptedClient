uniform float u_GlobalTime;
uniform vec2 u_FragCenter;
uniform sampler2D u_Tex0;
varying vec2 v_TexCoord;

const vec4 tintColor = vec4(0.0, 0.0, 0.0, 0.0);
const float speed = 9.0;
const float strength = 0.35;
const float wavesize = 1.0;
const float wavesize2 = 20.0;

void main(void)
{
    vec2 cPos = gl_FragCoord.xy - u_FragCenter;
    float cLength = length(cPos)*3.0;
    vec2 uv = v_TexCoord.xy - ((cPos/cLength)*sin(cLength/wavesize-u_GlobalTime*speed)/wavesize2)*strength;
    vec4 origCol = texture2D(u_Tex0,v_TexCoord);
    vec4 col = texture2D(u_Tex0,uv);
    float alpha = origCol.a;
    gl_FragColor = origCol + (col+tintColor)*(1.0-origCol.a);
}
