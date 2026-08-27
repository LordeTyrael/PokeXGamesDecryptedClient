sampler2D u_Tex0 : s0;
sampler2D u_Tex1 : s1;
float u_Time : c0;
float2 u_MapGlobalCoord : c1;
float2 u_MapCenterCoord : c2;
float2 u_TexScale : c3;
float u_Level : c4;
float u_ShaderFactor : c5;

static const float2 direction = float2(1.0,0.3);
static const float speed = 0.15;
static const float pressure = 0.3;
static const float zoom = 0.5;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 b = float2(u_TexScale.y/u_TexScale.x, -1.0);
    float2 offset = float2(u_MapGlobalCoord.x, 1.0-u_MapGlobalCoord.y) + (input.v_TexCoord * b  + (direction * u_Time * speed));
    float3 bgcol = tex2D(u_Tex0, input.v_TexCoord).xyz;
    float3 fogcol = tex2D(u_Tex1, offset).xyz * float3(0.6, 0.2, 0.0);
    float3 col = bgcol*(1.0-pressure) + fogcol*pressure*u_ShaderFactor;
    float len = length(input.v_TexCoord - u_MapCenterCoord)*1.0;
    float3 mist = float3(0.3,0.1,0.0);
    col = col * (1.0-len*0.2) +  mist * len * 1.0;
    float4 outcolor = float4(col,1.0);
    return outcolor * u_Level + (1.0 - u_Level) * float4(bgcol, 1.0);
}
