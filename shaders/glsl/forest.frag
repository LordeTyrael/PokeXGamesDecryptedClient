uniform sampler2D u_Tex0;
uniform sampler2D u_Tex1;
varying vec2 v_TexCoord;
uniform vec2 u_MapGlobalCoord;
uniform vec2 u_TexScale;
uniform float u_Level;
uniform float u_MapZoom;

const vec2 zoom = vec2(3.0,3.0);

void main(void)
{
    vec2 b = vec2(u_TexScale.y/u_TexScale.x, 1.0);
    vec2 offset = (u_MapGlobalCoord + (v_TexCoord * b) / u_MapZoom) * zoom;


    vec3 bgcol = texture2D(u_Tex0, v_TexCoord).xyz;
    offset.y = 1.0 - offset.y;
    vec3 fogcol = texture2D(u_Tex1, offset).xyz;
    vec3 col = bgcol * fogcol;
    vec4 outcolor = vec4(col,1.0);
    gl_FragColor = outcolor * u_Level + (1.0 - u_Level) * vec4(bgcol, 1.0);


}
