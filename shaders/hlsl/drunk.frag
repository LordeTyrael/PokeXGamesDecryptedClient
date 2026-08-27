sampler2D u_Tex0 : s0;
float u_GlobalTime : c0;
float u_Level : c1;
float u_ShaderFactor : c2;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float factor = pow(u_ShaderFactor, 2.0);
    float sq = sin(sin(u_GlobalTime / u_ShaderFactor) * 0.02 * factor);
    float4 tc = tex2D(u_Tex0,input.v_TexCoord);
    float4 tl = tex2D(u_Tex0,input.v_TexCoord - float2(sq,0.0));
    float4 tR = tex2D(u_Tex0,input.v_TexCoord + float2(sq,0.0));
    float4 tD = tex2D(u_Tex0,input.v_TexCoord - float2(0.0,sq));
    float4 tU = tex2D(u_Tex0,input.v_TexCoord + float2(0.0,sq));
    float4 outcolor = (tc + tl + tR + tD + tU)/5.0;
    return lerp(tc, outcolor, u_Level);
}
