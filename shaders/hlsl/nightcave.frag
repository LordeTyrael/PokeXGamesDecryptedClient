sampler2D u_Tex0 : s0;
float u_Level : c0;
float2 u_MapCenterCoord : c1;
float u_ShaderFactor : c2;

static const float light = 1.3;
static const float radius  = 4.0;
static const float3 tint = float3(0.50, 0.50, 0.7) * light;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 uv = float2(input.v_TexCoord.x, 1.0-input.v_TexCoord.y);
    float4 color = tex2D(u_Tex0, input.v_TexCoord);
    float len = pow(length(uv - u_MapCenterCoord), 2.0) * radius * u_ShaderFactor;
    float3 outcolor = (color.rgb * tint) * (1.0-len);
    return float4(lerp(color.rgb, outcolor, u_Level), color.a);
}
