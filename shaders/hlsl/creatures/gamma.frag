sampler2D u_Tex0 : s0;
float u_Level : c0;
float u_Size : c2;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float4 pixcol = tex2D(u_Tex0, input.v_TexCoord);
    float3 color = pow(pixcol.rgb, float3(u_Size, u_Size, u_Size));
    return float4(lerp(pixcol.rgb, color, u_Level), pixcol.a);
}
