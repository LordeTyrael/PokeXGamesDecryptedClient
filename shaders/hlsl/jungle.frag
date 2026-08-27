sampler2D u_Tex0 : s0;
float u_Level : c0;
float2 u_MapCenterCoord : c1;
float u_ShaderFactor : c2;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 uv = float2(input.v_TexCoord.x, 1.0-input.v_TexCoord.y);
    float4 color = tex2D(u_Tex0, input.v_TexCoord);
    float4 mist = float4(0.0,0.2,0.0,1);
    float len = length(uv - u_MapCenterCoord)*1.0;
    float4 outcolor = color * (1.0-len) +  mist * len * 1.5 * u_ShaderFactor;
    return outcolor * u_Level + (1.0 - u_Level) * color;
}
