uniform sampler2D u_Tex0;
uniform sampler2D u_Tex1;
varying vec2 v_TexCoord;
uniform vec2 u_MapCenterCoord;
uniform float u_Level;
uniform float u_Time;

const vec2 zoom = vec2(1.0,1.0);
const float pressure_min = 0.8;
const float pressure_range = 0.8;
const float timer = 10.0;

void main(void)
{
    vec4 bgcol = texture2D(u_Tex0, v_TexCoord);
    vec3 fogcol = texture2D(u_Tex1, (v_TexCoord - u_MapCenterCoord + vec2(0.5, 0.5))).rgb;
    vec3 outcolor = bgcol.rgb + fogcol*(pressure_min + pressure_range * ((sin(u_Time / timer) + 1.0)/2.0));
    gl_FragColor = vec4(mix(bgcol.rgb, outcolor, u_Level), bgcol.a);
}
