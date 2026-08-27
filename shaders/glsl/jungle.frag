uniform sampler2D u_Tex0;
varying vec2 v_TexCoord;
uniform float u_Level;
uniform vec2 u_MapCenterCoord;
uniform float u_ShaderFactor;

void main(void)
{
    vec4 color = texture2D(u_Tex0,v_TexCoord);
    vec4 mist = vec4(0.0,0.2,0.0,1);
    float len = length(v_TexCoord - u_MapCenterCoord)*1.0;
    vec4 outcolor = color * (1.0-len) +  mist * len * 1.5 * u_ShaderFactor;
    gl_FragColor = outcolor * u_Level + (1.0 - u_Level) * color;
}
