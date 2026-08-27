sampler2D u_Tex0 : s0;
float u_Level : c0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float4 pixcol = tex2D(u_Tex0, input.v_TexCoord);
    float3 sepia = float3(dot(pixcol.rgb, float3(.393, .769, .189)),
                                dot(pixcol.rgb, float3(.349, .686, .168)),
                                dot(pixcol.rgb, float3(.272, .534, .131)));
    return float4(lerp(pixcol.rgb, sepia, u_Level), pixcol.a);
}
