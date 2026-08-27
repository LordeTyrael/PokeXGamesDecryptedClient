uniform sampler2D u_Tex0;
uniform float u_GlobalTime;
varying vec2 v_TexCoord;
uniform vec2 u_FragCenter;
uniform vec2 u_RectOffset;
uniform vec2 u_RectSize;

const float range = 1.8;
const float motion_range = 0.3;

void main(void)
{
    float u = (1.0 + sin(u_GlobalTime*10.0)) * motion_range;
    vec2 dir = clamp(gl_FragCoord.xy - u_FragCenter - vec2(32.0,-32.0), vec2(-32.0, -32.0), vec2(32.0, 32.0)) / 128.0;
    float dist = sqrt(dir.x*dir.x + dir.y*dir.y);
    float scale = dist*dist*range*u;
    vec2 uv = dir*scale;

    float x = (v_TexCoord.x - u_RectOffset.x) / u_RectSize.x;
    float y = (v_TexCoord.y - u_RectOffset.y) / u_RectSize.y;

    float edgex1 = step(0.0, v_TexCoord.x + uv.x);
    float edgey1 = step(0.0, v_TexCoord.y + uv.y);
    float edge1 = min(edgex1, edgey1);

    float edgex2 = step(v_TexCoord.x + uv.x, 1.0);
    float edgey2 = step(v_TexCoord.y + uv.y, 1.0);
    float edge2 = min(edgex2, edgey2);

    float edget = step(x + y, 1.78);

    vec4 color = texture2D(u_Tex0, (v_TexCoord + uv)) * edge1 * edge2 * edget;

    gl_FragColor = color;
}
