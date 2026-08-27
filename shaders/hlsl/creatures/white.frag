sampler2D u_Tex0 : s0;
float4 u_Color : c0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float4 color = tex2D(u_Tex0, input.v_TexCoord);
    float alpha = color.a * u_Color.a;
    return float4(0.4,0.3,0.2,alpha);
}
