varying mediump vec2 v_TexCoord;
uniform sampler2D u_Tex0;
uniform lowp float u_Level;

void main() {
    lowp vec4 pixcol = texture2D(u_Tex0, v_TexCoord);
    lowp vec3 sepia = vec3(dot(pixcol.rgb, vec3(.0, .569, .569)),
                                dot(pixcol.rgb, vec3(.0, .486, .486)),
                                dot(pixcol.rgb, vec3(.0, .334, .334)));
    gl_FragColor = vec4(mix(pixcol.rgb, sepia, u_Level), pixcol.a);
}
