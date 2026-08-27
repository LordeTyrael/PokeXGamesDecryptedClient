uniform sampler2D u_Tex0;
uniform float u_Time;
uniform float u_Level;
varying vec2 v_TexCoord;
uniform vec2 u_MapCenterCoord;
uniform float u_ShaderFactor;

const vec2 dir45 = vec2(1.0, 1.0);
const float init = 0.01;
const float range = 0.1;
const float motion_range = 0.3;

void main(void)
{
    float fade = u_Level + u_Level * sin(u_Time) * motion_range;
    vec2 dir = u_MapCenterCoord - v_TexCoord;
    float dist = sqrt(dir.x*dir.x + dir.y*dir.y) * u_ShaderFactor;
    float scale = (1.0 - (init * fade)) - (dist*dist*range*fade);
    vec4 color = texture2D(u_Tex0, -(dir*scale - u_MapCenterCoord));
    gl_FragColor = color;
}
