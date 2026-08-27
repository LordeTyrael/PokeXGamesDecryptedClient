sampler2D u_Tex0 : s0;
float u_Level : c0;
float2 u_MapCenterCoord : c1;
float u_ShaderFactor : c2;

static const float radius = 1.0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float4 color = tex2D(u_Tex0,input.v_TexCoord);
    float4 mist = float4(0.95,0.94,0.44,1);
    float len = pow(length(input.v_TexCoord - float2(u_MapCenterCoord.x, 1.0-u_MapCenterCoord.y))*1.0,2.0) * radius * u_ShaderFactor;
    float4 outcolor = color * (1.0-len) +  mist * len * 1.5;
    return outcolor * u_Level + (1.0 - u_Level) * color;
}
