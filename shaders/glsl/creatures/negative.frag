varying mediump vec2 v_TexCoord;
uniform sampler2D u_Tex0;
uniform lowp float u_Level;

void main() {
    lowp vec4 pixcol = texture2D(u_Tex0, v_TexCoord);
    lowp vec3 neg = vec3(1.0, 1.0, 1.0) - pixcol.rgb;
    gl_FragColor = vec4(mix(pixcol.rgb, neg, u_Level), pixcol.a);
}
