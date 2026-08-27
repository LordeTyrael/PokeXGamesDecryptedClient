sampler2D u_Tex0 : s0;
sampler2D u_Tex1 : s1;
sampler2D u_Tex2 : s2;
float u_Time : c0;
float2 u_MapGlobalCoord : c1;
float2 u_TexScale : c2;
float u_Level : c3;
float u_ShaderFactor : c4;

static const float2 direction = float2(1.0,2.0);
static const float speed = 0.5;
static const float pressure = 0.3;
static const float zoom = 0.5;
static const float light = 0.9;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 b = float2(-u_TexScale.y/u_TexScale.x, -1.0);
    float2 b2 = float2(u_TexScale.y/u_TexScale.x, 1.0);
    float2 offset = u_MapGlobalCoord + (input.v_TexCoord * b  + (direction * u_Time * speed));
    float2 offset2 = u_MapGlobalCoord + (input.v_TexCoord * b2  + (direction * u_Time * speed * 0.2));
    float3 bgcol = tex2D(u_Tex0, input.v_TexCoord).xyz;
    float3 raincol = tex2D(u_Tex1, offset).xyz;
    float3 fogcol = tex2D(u_Tex2, offset2).xyz;
    float3 col = bgcol*0.8 + fogcol*pressure*u_ShaderFactor + raincol*pressure*u_ShaderFactor;
    float4 outcolor = float4(col,1.0) * float4(0.55*light, 0.55*light, 0.8*light, 1.0);
    return outcolor * u_Level + (1.0 - u_Level) * float4(bgcol, 1.0);
}
