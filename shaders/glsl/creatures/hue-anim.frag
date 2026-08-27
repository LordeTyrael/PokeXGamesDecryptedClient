varying mediump vec2 v_TexCoord;
uniform sampler2D u_Tex0;
uniform float u_GlobalTime;
uniform lowp vec4 u_Color;

const float speed = 5.0;

void main() {
    // rgb => hsl
    highp vec4 color = texture2D(u_Tex0, v_TexCoord);
    // apply hue
    float u = (sin(u_GlobalTime*speed) + 1.0)/2.0;
    highp float angle = (u - 0.5) * 2.0 * 3.14159265;
    highp float s = 1.73205081 * sin(angle), c = cos(angle);
    highp vec3 weights = (vec3(2.0 * c, -s - c, s - c) + 1.0) * 0.33333333;
    color.rgb = vec3(dot(color.rgb, weights.xyz), dot(color.rgb, weights.zxy), dot(color.rgb, weights.yzx));
    color.a *= u_Color.a;
    gl_FragColor = color;
}
