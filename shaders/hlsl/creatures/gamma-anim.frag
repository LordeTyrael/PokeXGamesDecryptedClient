sampler2D u_Tex0 : s0;
float u_GlobalTime : c0;
float u_Level : c1;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

static const float speed = 9.0;
static const float x1 = 0.3;
static const float x2 = 2.7;

float4 main(PixelShaderInput input) : SV_Target
{
    float u = (sin(u_GlobalTime*speed) + 1.0)/2.0;
    float v = lerp(x1, x2, u);
    float4 pixcol = tex2D(u_Tex0, input.v_TexCoord);
    float3 color = pow(pixcol.rgb, float3(v, v, v));
    return float4(lerp(pixcol.rgb, color, u_Level), pixcol.a);
}
