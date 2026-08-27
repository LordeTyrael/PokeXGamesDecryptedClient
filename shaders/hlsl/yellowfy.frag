sampler2D u_Tex0 : s0;
float u_Level : c0;
float u_ShaderFactor : c1;

static const float3 tint = float3(0.6,0.3,0.0);

struct PixelShaderInput
{
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float4 pixcol = tex2D(u_Tex0, input.v_TexCoord);
    float3 color = pixcol.rgb + tint * u_ShaderFactor;
    return float4(lerp(pixcol.rgb, color, u_Level), pixcol.a);
}
