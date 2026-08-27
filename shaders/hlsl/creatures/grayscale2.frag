sampler2D u_Tex0 : s0;
float u_Level : c0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float4 pixcol = tex2D(u_Tex0, input.v_TexCoord);
    float3 sepia = float3(dot(pixcol.rgb, float3(.0, .569, .569)),
                                dot(pixcol.rgb, float3(.0, .486, .486)),
                                dot(pixcol.rgb, float3(.0, .334, .334)));
    return float4(lerp(pixcol.rgb, sepia, u_Level), pixcol.a);
}
