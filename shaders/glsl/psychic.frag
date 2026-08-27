uniform sampler2D u_Tex0;
varying vec2 v_TexCoord;
uniform float u_Level;
uniform vec2 u_MapCenterCoord;
uniform float u_ShaderFactor;

const float radius = 1.0;

void main(void)
{
    vec4 color = texture2D(u_Tex0,v_TexCoord);
    vec4 mist = vec4(0.95,0.94,0.44,1);
    float len = pow(length(v_TexCoord - u_MapCenterCoord)*1.0,2.0) * radius * u_ShaderFactor;
    vec4 outcolor = color * (1.0-len) +  mist * len * 1.5;
    gl_FragColor = outcolor * u_Level + (1.0 - u_Level) * color;
}
