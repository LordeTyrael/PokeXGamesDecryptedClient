uniform sampler2D u_Tex0;
varying vec2 v_TexCoord;
uniform float u_Level;
uniform vec2 u_MapCenterCoord;
uniform float u_ShaderFactor;

const float light = 0.8;
const float radius  = 3.0;
const vec3 tint = vec3(0.50, 0.50, 0.8) * light;

void main(void)
{
    vec4 color = texture2D(u_Tex0,v_TexCoord);
    float len = pow(length(v_TexCoord - u_MapCenterCoord), 2.0) * radius * u_ShaderFactor;
    vec3 outcolor = (color.rgb * tint) * (1.0-len);
    gl_FragColor = vec4(mix(color.rgb, outcolor, u_Level), color.a);
}
