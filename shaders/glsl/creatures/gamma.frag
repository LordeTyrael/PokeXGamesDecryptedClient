varying mediump vec2 v_TexCoord;
uniform sampler2D u_Tex0;
uniform lowp float u_Level;
uniform lowp float u_Size;

void main() {
    lowp vec4 pixcol = texture2D(u_Tex0, v_TexCoord);
    lowp vec3 color = pow(pixcol.rgb, vec3(u_Size));
    gl_FragColor = vec4(mix(pixcol.rgb, color, u_Level), pixcol.a);
}
