varying mediump vec2 v_TexCoord;
uniform sampler2D u_Tex0;
uniform float u_GlobalTime;
uniform lowp float u_Level;

const float speed = 9.0;
const float x1 = 0.3;
const float x2 = 2.7;

void main() {
    float u = (sin(u_GlobalTime*speed) + 1.0)/2.0;
    float v = mix(x1, x2, u);
    lowp vec4 pixcol = texture2D(u_Tex0, v_TexCoord);
    lowp vec3 color = pow(pixcol.rgb, vec3(v));
    gl_FragColor = vec4(mix(pixcol.rgb, color, u_Level), pixcol.a);
}
