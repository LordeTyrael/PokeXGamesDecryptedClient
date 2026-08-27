uniform sampler2D u_Tex0;
varying vec2 v_TexCoord;
uniform float u_GlobalTime;
uniform vec4 u_Color;

const vec4 tintColor = vec4(0.40, 0.40, 0.55, 0.50);
const float width = 1.0 / 128.0;
const float speed = 10.0;

void main(void)
{
  float offset = (1.0+sin(u_GlobalTime*speed))*width;
  vec4 col = texture2D(u_Tex0,v_TexCoord);
  col.a = col.a * u_Color.a;
  float a = texture2D(u_Tex0, vec2(v_TexCoord.x + offset, v_TexCoord.y)).a +
            texture2D(u_Tex0, vec2(v_TexCoord.x, v_TexCoord.y - offset)).a +
            texture2D(u_Tex0, vec2(v_TexCoord.x - offset, v_TexCoord.y)).a +
            texture2D(u_Tex0, vec2(v_TexCoord.x, v_TexCoord.y + offset)).a;
  vec4 outlineCol = tintColor;
  outlineCol.a = outlineCol.a * a;
  gl_FragColor = col + outlineCol*(1.0-col.a);
}
