sampler2D u_Tex0 : s0;
sampler2D u_Tex1 : s1;
float2 u_MapGlobalCoord : c0;
float2 u_TexScale : c1;
float u_Level : c2;

static const float2 zoom = float2(3.0,3.0);

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 uv = float2(input.v_TexCoord.x, 1.0-input.v_TexCoord.y);
    float2 b = float2(u_TexScale.y/u_TexScale.x, 1.0);
    float2 offset = (u_MapGlobalCoord + uv * b) * zoom;

    float3 bgcol = tex2D(u_Tex0, input.v_TexCoord).xyz;
    offset.y = 1.0 - offset.y;
    float3 fogcol = tex2D(u_Tex1, offset).xyz;
    float3 col = bgcol * fogcol;
    float4 outcolor = float4(col,1.0);
    return outcolor * u_Level + (1.0 - u_Level) * float4(bgcol, 1.0);
}