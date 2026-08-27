uniform sampler2D u_Tex0;
varying vec2 v_TexCoord;
uniform float u_GlobalTime;
uniform float u_Level;
uniform float u_ShaderFactor;

void main(void)
{
    float factor = pow(u_ShaderFactor, 2.0);
    float sq = sin(sin(u_GlobalTime / u_ShaderFactor) * 0.02 * factor);
    vec4 tc = texture2D(u_Tex0,v_TexCoord);
    vec4 tl = texture2D(u_Tex0,v_TexCoord - vec2(sq,0.0));
    vec4 tR = texture2D(u_Tex0,v_TexCoord + vec2(sq,0.0));
    vec4 tD = texture2D(u_Tex0,v_TexCoord - vec2(0.0,sq));
    vec4 tU = texture2D(u_Tex0,v_TexCoord + vec2(0.0,sq));
    vec4 outcolor = (tc + tl + tR + tD + tU)/5.0;
    gl_FragColor = mix(tc, outcolor, u_Level);
}
