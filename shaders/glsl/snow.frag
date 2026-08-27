uniform sampler2D u_Tex0;
uniform sampler2D u_Tex1;
uniform sampler2D u_Tex2;
varying vec2 v_TexCoord;
uniform float u_Time;
uniform float u_Level;
uniform vec2 u_TexScale;
uniform vec2 u_MapGlobalCoord;
uniform vec2 u_MapCenterCoord;
uniform float u_ShaderFactor;

const vec2 snow_direction = vec2(-1.0,1.0);
const float snow_speed = 0.25;
const float snow_pressure = 0.2;
const float snow_zoom = 1.0;

const vec2 fog_direction = vec2(1.0,1.0);
const float fog_speed = 0.75;
const float fog_pressure = 0.3;
const float fog_zoom = 0.2;

const vec4 mistcolor = vec4(1.0,1.0,1.0,1.0);
const float mist_pressure = 0.3;
const float bg_pressure = 0.7;

void main(void)
{
    vec2 b = vec2(u_TexScale.y/u_TexScale.x, 1.0);
    vec2 snow_offset = u_MapGlobalCoord + (v_TexCoord * b  + (snow_direction * u_Time * (snow_speed * snow_zoom))) ;
    vec2 fog_offset = u_MapGlobalCoord + (v_TexCoord * b  + (fog_direction * u_Time * (fog_speed * fog_zoom)));
    vec4 snowcol = texture2D(u_Tex1, snow_offset) * snow_pressure * u_ShaderFactor;
    vec4 fogcol = texture2D(u_Tex2, fog_offset) * fog_pressure * u_ShaderFactor;
    vec4 color = texture2D(u_Tex0,v_TexCoord);
    float len = length(v_TexCoord - u_MapCenterCoord)*1.0;
    vec4 mistcol = mistcolor * len * mist_pressure;
    vec4 outcolor = color * bg_pressure +  snowcol + fogcol + mistcol;
    gl_FragColor = outcolor * u_Level + (1.0 - u_Level) * color;
}
