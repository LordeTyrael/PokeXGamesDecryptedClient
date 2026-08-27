uniform float u_Time;
uniform sampler2D u_Tex0;
uniform sampler2D u_Tex1;
varying vec2 v_TexCoord;
uniform vec2 u_MapGlobalCoord;
uniform vec2 u_MapCenterCoord;
uniform vec2 u_TexScale;
uniform float u_Level;

const vec2 direction = vec2(1.0,-2.0);
const float speed = 1.0;
const float pressure = 0.3;
const float zoom = 10.5;

void main(void)
{
    vec2 b = vec2(-u_TexScale.y/u_TexScale.x, -1.0);
    vec2 offset = (u_MapGlobalCoord + (v_TexCoord * b  + (direction * u_Time * speed))) / zoom;
    vec3 bgcol = texture2D(u_Tex0, v_TexCoord).xyz;
    vec4 mist = vec4(0.3,0.3,0.3,1);
    vec3 fogcol = texture2D(u_Tex1, offset).xyz * mist.xyz;
    vec3 col = bgcol*0.8 + fogcol*pressure;
    vec4 outcolor = vec4(col,1.0);
    float len = length(v_TexCoord - u_MapCenterCoord)*1.0;
    outcolor = outcolor * (1.0-len*len) +  mist * len * 1.0;
    gl_FragColor = outcolor * u_Level + (1.0 - u_Level) * vec4(bgcol, 1.0);
}
