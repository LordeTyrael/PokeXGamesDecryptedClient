sampler2D u_Tex0 : s0;
float u_GlobalTime : c0;
float2 u_TexScale : c1;
float2 u_RectOffset : c2;
float2 u_RectSize : c3;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

static const float speed = 4.0;
static const float width = 1.0/60.0;

float4 main(PixelShaderInput input) : SV_Target
{
  float offset = (1.0+sin(u_GlobalTime*speed))*width;
  float4 pixcol = tex2D(u_Tex0, input.v_TexCoord);
  float x = (input.v_TexCoord.x - u_RectOffset.x) / u_RectSize.x;
  float y = (1.0 - input.v_TexCoord.y - u_RectOffset.y) / u_RectSize.y;

  float waveX = (sin(x))*0.1;
  float waveY = (sin(y))*0.1;

  float size = 30.8 * u_TexScale.y;

  float x1 = step(1.0 - x + waveY, size + offset);
  float y1 = 1.0 - step(y, size + offset);

  float x2 = step(x, 1.0 - size - offset);
  float y2 = step(y + waveX, size + offset);

  float x3 = step(1.0 - x, size + offset);
  float y3 = step(y, size + offset);

  float4 _texture = tex2D(u_Tex0, input.v_TexCoord);

  float4 footTexture = _texture * x1 * y1 +
                     _texture * x2 * y2 +
                     _texture * x3 * y3;

  float4 bodyTexture = tex2D(u_Tex0, input.v_TexCoord) - footTexture;

  footTexture.a = footTexture.a * 0.2;

  float4 fragColor = bodyTexture + footTexture;
  return fragColor;
}
