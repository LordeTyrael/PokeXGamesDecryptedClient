#define IS_DISTORTION
sampler2D u_Tex0 : s0;
float u_Time : c0;
float2 u_TexScale : c1;
float2 u_MapCoord : c2;
float u_Level : c3;
float u_ShaderFactor : c4;

static const float speed = 8.0;
static const float waveLength = 200.0;
static const float waveLength2 = 125.0;
static const float strength = 1.5;
static const float centerSize = 300.0;
static const float centerDecay = 3.0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 b = float2(u_TexScale.y/u_TexScale.x, 1.0);
    float2 cPos = ((input.v_TexCoord.xy * b) - float2(u_MapCoord.x, 1.0-u_MapCoord.y) )*1000.0;
    float cLength = length(cPos);
    float2 offuv = ((cPos/cLength)*sin(cLength/waveLength-u_Time*speed*u_ShaderFactor)/waveLength2)*strength*u_ShaderFactor;
    float intensity = clamp(pow(cLength/centerSize, centerDecay), 0.0, u_Level);
    float2 uv = input.v_TexCoord.xy + lerp(float2(0,0), offuv, intensity);
    return tex2D(u_Tex0,uv);
}