sampler2D u_Tex0 : s0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    return tex2D(u_Tex0, input.v_TexCoord);
}
