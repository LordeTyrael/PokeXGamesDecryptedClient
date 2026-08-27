sampler2D u_Tex0 : s0;
float u_GlobalTime : c0;
float4 u_Color : c1;

static const float4 tintColor = float4(0.40, 0.40, 0.55, 0.50);
static const float width = 1.0 / 128.0;
static const float speed = 10.0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
  float offset = (1.0+sin(u_GlobalTime*speed))*width;
  float4 col = tex2D(u_Tex0,input.v_TexCoord);
  float a = tex2D(u_Tex0, float2(input.v_TexCoord.x + offset, input.v_TexCoord.y)).a +
            tex2D(u_Tex0, float2(input.v_TexCoord.x, input.v_TexCoord.y - offset)).a +
            tex2D(u_Tex0, float2(input.v_TexCoord.x - offset, input.v_TexCoord.y)).a +
            tex2D(u_Tex0, float2(input.v_TexCoord.x, input.v_TexCoord.y + offset)).a;
  float4 outlineCol = tintColor;
  outlineCol.a = outlineCol.a * a;
  float4 fragColor = col + outlineCol*(1.0-col.a);
  fragColor.a *= u_Color.a;
  return fragColor;
}
