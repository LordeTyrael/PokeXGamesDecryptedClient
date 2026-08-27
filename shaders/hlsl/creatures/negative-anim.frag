sampler2D u_Tex0 : s0;
float u_GlobalTime : c0;

static const float speed = 9.0;
static const float x1 = 0.3;
static const float x2 = 2.7;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float u = (sin(u_GlobalTime*speed) + 1.0)/2.0;
    float4 pixcol = tex2D(u_Tex0, input.v_TexCoord);
    float3 neg = float3(1.0, 1.0, 1.0) - pixcol.rgb;
    return float4(lerp(pixcol.rgb, neg, u), pixcol.a);
}
