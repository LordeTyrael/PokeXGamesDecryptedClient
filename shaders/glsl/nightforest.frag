uniform sampler2D u_Tex0;
uniform sampler2D u_Tex1;
varying vec2 v_TexCoord;
uniform vec2 u_MapGlobalCoord;
uniform vec2 u_TexScale;
uniform float u_Level;
uniform float u_ShaderFactor;

const vec2 zoom = vec2(3.0,3.0);
const float light = 0.8;
const vec3 tint = vec3(0.50, 0.50, 0.8) * light;
const float pressure = 0.3;

void main(void)
{
    vec2 b = vec2(u_TexScale.y/u_TexScale.x, 1.0);
    vec2 offset = (u_MapGlobalCoord + (v_TexCoord * b)) * zoom;
    offset.y = 1.0 - offset.y;
    vec4 bgcol = texture2D(u_Tex0, v_TexCoord);
    vec3 fogcol = texture2D(u_Tex1, offset).rgb;
    vec3 outcolor = (bgcol.rgb*light + fogcol*pressure*u_ShaderFactor) * tint;
    gl_FragColor = vec4(mix(bgcol.rgb, outcolor, u_Level), bgcol.a);
}

