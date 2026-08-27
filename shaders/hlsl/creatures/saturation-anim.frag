sampler2D u_Tex0 : s0;
float u_GlobalTime : c0;

static const float speed = 9.0;
static const float offset = 0.5;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    // rgb => hsl
    float u = (sin(u_GlobalTime*speed) + 1.0)/2.0 + offset;
    float4 color = tex2D(u_Tex0, input.v_TexCoord);
    // apply saturation
    float t = dot(color.rgb, float3(0.299, 0.587, 0.114));
    color.rgb = lerp(float3(t, t, t), color.rgb, u * 2.0);
    return color;
}
