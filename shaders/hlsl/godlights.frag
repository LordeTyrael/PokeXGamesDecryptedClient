sampler2D u_Tex0 : s0;
sampler2D u_Tex1 : s1;
float2 u_MapCenterCoord : c0;
float u_Level : c1;
float u_Time : c2;

static const float2 zoom = float2(1.0,1.0);
static const float pressure_min = 0.8;
static const float pressure_range = 0.8;
static const float timer = 10.0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float4 bgcol = tex2D(u_Tex0, input.v_TexCoord);
    float3 fogcol = tex2D(u_Tex1, (float2(input.v_TexCoord.x, 1.0-input.v_TexCoord.y) - u_MapCenterCoord + float2(0.5, 0.5))).rgb;
    float3 outcolor = bgcol.rgb + fogcol*(pressure_min + pressure_range * ((sin(u_Time / timer) + 1.0)/2.0));
    return float4(lerp(bgcol.rgb, outcolor, u_Level), bgcol.a);
}
