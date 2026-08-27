
uniform sampler2D u_Tex0;
varying vec2 v_TexCoord;
uniform float u_Level;

const float light = 0.8;
const vec3 tint = vec3(0.50, 0.50, 0.8) * light;

void main(void)
{
    vec4 color = texture2D(u_Tex0, v_TexCoord);
    vec3 outcolor = vec3(color.rgb * tint);
    gl_FragColor = vec4(mix(color.rgb, outcolor, u_Level), color.a);
}
