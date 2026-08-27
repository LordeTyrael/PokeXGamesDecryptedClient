sampler2D u_Tex0 : s0;
float u_GlobalTime : c0;
float4 u_Color : c1;

static const float speed = 5.0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    // rgb => hsl
    float4 color = tex2D(u_Tex0, input.v_TexCoord);
    // apply hue
    float u = (sin(u_GlobalTime*speed) + 1.0)/2.0;
    float angle = (u - 0.5) * 2.0 * 3.14159265;
    float s = 1.73205081 * sin(angle), c = cos(angle);
    float3 weights = (float3(2.0 * c, -s - c, s - c) + 1.0) * 0.33333333;
    color.rgb = float3(dot(color.rgb, weights.xyz), dot(color.rgb, weights.zxy), dot(color.rgb, weights.yzx));
    color.a *= u_Color.a;
    return color;
}
