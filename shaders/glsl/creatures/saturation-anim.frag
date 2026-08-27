varying mediump vec2 v_TexCoord;
uniform sampler2D u_Tex0;
uniform float u_GlobalTime;

const float speed = 9.0;
const float offset = 0.5;

void main() {
    // rgb => hsl
    float u = (sin(u_GlobalTime*speed) + 1.0)/2.0 + offset;
    lowp vec4 color = texture2D(u_Tex0, v_TexCoord);
    // apply saturation
    color.rgb = mix(vec3(dot(color.rgb, vec3(0.299, 0.587, 0.114))), color.rgb, u * 2.0);
    gl_FragColor = color;
}
