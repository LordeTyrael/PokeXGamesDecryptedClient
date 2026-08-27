sampler2D u_Tex0 : s0;
float u_Level : c0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float4 base = tex2D(u_Tex0, input.v_TexCoord);
    float3 lumCoeff = float3(0.25, 0.65, 0.1);
    float lum = dot(lumCoeff, base.rgb);
    float3 blend = float3(lum, lum, lum);
    float L = min(1.0, max(0.0, 10.0 * (lum - 0.45 )));
    float3 result1 = 2.0 * base.rgb * blend;
    float3 result2 = 1.0 - 2.0 * (1.0 - blend) * (1.0 - base.rgb);
    float3 newColor = lerp(result1, result2, L);
    float opacity = 1.0;
    float A2 = opacity * base.a;
    return float4(lerp(base.rgb, newColor, u_Level), base.a);
}
