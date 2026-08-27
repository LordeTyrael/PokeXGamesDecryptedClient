uniform float u_Time;
uniform sampler2D u_Tex0;
uniform sampler2D u_Tex1;
uniform sampler2D u_Tex2;
varying vec2 v_TexCoord;
uniform vec2 u_MapGlobalCoord;
uniform vec2 u_TexScale;
uniform float u_Level;
uniform float u_ShaderFactor;

const vec2 direction = vec2(1.0,-2.0);
const float speed = 0.5;
const float pressure = 0.3;
const float zoom = 0.5;
const float light = 0.9;

void main(void)
{
    vec2 b = vec2(-u_TexScale.y/u_TexScale.x, -1.0);
    vec2 b2 = vec2(u_TexScale.y/u_TexScale.x, 1.0);
    vec2 offset = u_MapGlobalCoord + (v_TexCoord * b  + (direction * u_Time * speed));
    vec2 offset2 = u_MapGlobalCoord + (v_TexCoord * b2  + (direction * u_Time * speed * 0.2));
    vec3 bgcol = texture2D(u_Tex0, v_TexCoord).xyz;
    vec3 raincol = texture2D(u_Tex1, offset).xyz;
    vec3 fogcol = texture2D(u_Tex2, offset2).xyz;
    vec3 col = bgcol*0.8 + fogcol*pressure*u_ShaderFactor + raincol*pressure*u_ShaderFactor;
    vec4 outcolor = vec4(col,1.0) * vec4(0.55*light, 0.55*light, 0.8*light, 1.0);
    gl_FragColor = outcolor * u_Level + (1.0 - u_Level) * vec4(bgcol, 1.0);
}
