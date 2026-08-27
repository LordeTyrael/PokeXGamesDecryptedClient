varying mediump vec2 v_TexCoord;
uniform sampler2D u_Tex0;
uniform float u_GlobalTime;
uniform vec2 u_TexScale;
uniform vec2 u_RectOffset;
uniform vec2 u_RectSize;

const float speed = 4.0;
const float width = 1.0/60.0;

void main() {

  float offset = (1.0+sin(u_GlobalTime*speed))*width;
  vec4 pixcol = texture2D(u_Tex0, v_TexCoord);
  float x = (v_TexCoord.x - u_RectOffset.x) / u_RectSize.x;
  float y = (v_TexCoord.y - u_RectOffset.y) / u_RectSize.y;

  float waveX = (sin(x))*0.1;
  float waveY = (sin(y))*0.1;

  float size = 30.8 * u_TexScale.y;

  float x1 = step(1.0 - x + waveY, size + offset);
  float y1 = 1.0 - step(y, size + offset);

  float x2 = step(x, 1.0 - size - offset);
  float y2 = step(y + waveX, size + offset);

  float x3 = step(1.0 - x, size + offset);
  float y3 = step(y, size + offset);

  vec4 texture = texture2D(u_Tex0, vec2(v_TexCoord.x, v_TexCoord.y));

  vec4 footTexture = texture * x1 * y1 +
                     texture * x2 * y2 +
                     texture * x3 * y3;

  vec4 bodyTexture = texture2D(u_Tex0, v_TexCoord) - footTexture;

  footTexture.a = footTexture.a * 0.2;

  gl_FragColor = bodyTexture + footTexture;
}
