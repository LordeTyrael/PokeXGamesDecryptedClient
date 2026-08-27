varying mediump vec2 v_TexCoord;
uniform sampler2D u_Tex0;
uniform lowp float u_Level;

void main() {
    lowp vec4 pixcol = texture2D(u_Tex0, v_TexCoord);
    lowp float gray = dot(pixcol.rgb, vec3(0.299, 0.587, 0.114));
    gl_FragColor = vec4(mix(pixcol.rgb, vec3(gray, gray, gray), u_Level), pixcol.a);
}
