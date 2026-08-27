sampler2D u_Tex0 : s0;
float u_Level : c0;
float2 u_MapCenterCoord : c1;
float u_ShaderFactor : c2;

static const float radius = 3.0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float4 color = tex2D(u_Tex0, input.v_TexCoord);
    float len = pow(length(float2(input.v_TexCoord.x, 1.0 - input.v_TexCoord.y) - u_MapCenterCoord), 2.0) * radius * u_ShaderFactor;
    float3 outcolor = color.rgb * (1.0-len);
    return float4(lerp(color.rgb, outcolor, u_Level), color.a);
}
