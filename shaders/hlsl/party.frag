sampler2D u_Tex0 : s0;
float u_GlobalTime : c0;
float u_Level : c1;
float u_ShaderFactor : c2;

static const float duration = 5.0;
static const float PI = 3.1415926535897932384626433832795;
static const float m = 8.0;
static const float q = 0.8;

float3 effect(float2 fragCoord)
{
    float2 p = -1.0 + 2.0 * fragCoord;
    float tm1 = (1.0 + cos(u_GlobalTime * duration))/2.0;
    float tm2 = (1.0 + cos(u_GlobalTime * duration*0.8))/2.0;
    float tm3 = (1.0 + cos(u_GlobalTime * duration*0.6))/2.0;
    float tm4 = (1.0 + cos(u_GlobalTime * duration*0.4))/2.0;
    float3 gradient = float3(0.0,0.0,0.0);
    float2 star_pos1 = float2( 1.0,-1.0);
    float2 star_pos2 = float2(-1.0, 1.0);
    float2 star_pos3 = float2( 1.0, 1.0);
    float2 star_pos4 = float2(-1.0,-1.0);
    gradient += float3(0.09,0.06,0.03) * (tm1 / (pow(abs(length(star_pos1 - p)), q * u_ShaderFactor))) * m;
    gradient += float3(0.03,0.09,0.06) * (tm2 / (pow(abs(length(star_pos2 - p)), q * u_ShaderFactor))) * m;
    gradient += float3(0.06,0.03,0.09) * (tm3 / (pow(abs(length(star_pos3 - p)), q * u_ShaderFactor))) * m;
    gradient += float3(0.09,0.03,0.09) * (tm4 / (pow(abs(length(star_pos4 - p)), q * u_ShaderFactor))) * m;
    return gradient;
}

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float3 col = tex2D(u_Tex0, input.v_TexCoord).rgb;
    float3 ocol = pow(abs(pow(abs(col),float3(0.4545,0.4545,0.4545)) * effect(float2(input.v_TexCoord.x, 1.0-input.v_TexCoord.y))), float3(2.2, 2.2, 2.2)) * u_ShaderFactor;
    return float4(lerp(col, ocol, u_Level),1.0);
}
