varying mediump vec2 v_TexCoord;
uniform sampler2D u_Tex0;
uniform lowp float u_Level;
uniform float u_ShaderFactor;

const vec3 tint = vec3(0.6,0.3,0.0);

void main() {
    lowp vec4 pixcol = texture2D(u_Tex0, v_TexCoord);
    lowp vec3 color = pixcol.rgb + tint * u_ShaderFactor;
    gl_FragColor = vec4(mix(pixcol.rgb, color, u_Level), pixcol.a);
}
