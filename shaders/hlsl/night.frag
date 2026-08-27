
sampler2D u_Tex0 : s0;
float u_Level : c0;

static const float light = 0.8;
static const float3 tint = float3(0.50, 0.50, 0.8) * light;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float4 color = tex2D(u_Tex0, input.v_TexCoord);
    float3 outcolor = float3(color.rgb * tint);
    return float4(lerp(color.rgb, outcolor, u_Level), color.a);
}
