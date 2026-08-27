sampler2D u_Tex0 : s0;
float u_GlobalTime : c0;
float2 u_FragCenter : c1;

static const float4 tintColor = float4(0.0, 0.0, 0.0, 0.0);
static const float speed = 9.0;
static const float strength = 0.35;
static const float wavesize = 1.0;
static const float wavesize2 = 20.0;

struct PixelShaderInput {
    float4 gl_FragCoord : SV_POSITION;
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 cPos = input.gl_FragCoord.xy - u_FragCenter;
    float cLength = length(cPos)*3.0;
    float2 uv = input.v_TexCoord.xy - ((cPos/cLength)*sin(cLength/wavesize-u_GlobalTime*speed)/wavesize2)*strength;
    float4 origCol = tex2D(u_Tex0,input.v_TexCoord);
    float4 col = tex2D(u_Tex0,uv);
    float alpha = origCol.a;
    return origCol + (col+tintColor)*(1.0-origCol.a);
}
