
sampler2D u_Tex0 : s0;
float u_Level : c0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float4 pixcol = tex2D(u_Tex0, input.v_TexCoord);
    float gray = dot(pixcol.rgb, float3(0.299, 0.587, 0.114));
    return float4(lerp(pixcol.rgb, float3(gray, gray, gray), u_Level), pixcol.a);
}
