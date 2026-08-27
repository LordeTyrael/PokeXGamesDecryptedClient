varying mediump vec2 v_TexCoord;
uniform sampler2D u_Tex0;
uniform lowp vec4 u_Color;

void main() {
    highp vec4 color = texture2D(u_Tex0, v_TexCoord);
    float alpha = color.a * u_Color.a;
    gl_FragColor = vec4(0.4,0.3,0.2,alpha);
}
