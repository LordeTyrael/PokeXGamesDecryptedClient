sampler2D u_Tex0 : s0;
float u_Level : c0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float4 pixcol = tex2D(u_Tex0, input.v_TexCoord);
    float3 neg = float3(1.0, 1.0, 1.0) - pixcol.rgb;
    return float4(lerp(pixcol.rgb, neg, u_Level), pixcol.a);
}
