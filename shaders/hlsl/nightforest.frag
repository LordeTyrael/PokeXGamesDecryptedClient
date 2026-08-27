sampler2D u_Tex0 : s0;
sampler2D u_Tex1 : s1;
float2 u_MapGlobalCoord : c0;
float2 u_TexScale : c1;
float u_Level : c2;
float u_ShaderFactor : c3;

static const float2 zoom = float2(3.0,3.0);
static const float light = 0.8;
static const float3 tint = float3(0.50, 0.50, 0.8) * light;
static const float pressure = 0.3;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 b = float2(u_TexScale.y/u_TexScale.x, 1.0);
    float2 offset = (u_MapGlobalCoord + (float2(input.v_TexCoord.x, 1.0-input.v_TexCoord.y) * b)) * zoom;
    offset.y = 1.0 - offset.y;
    float4 bgcol = tex2D(u_Tex0, input.v_TexCoord);
    float3 fogcol = tex2D(u_Tex1, offset).rgb;
    float3 outcolor = (bgcol.rgb*light + fogcol*pressure*u_ShaderFactor) * tint;
    return float4(lerp(bgcol.rgb, outcolor, u_Level), bgcol.a);
}
