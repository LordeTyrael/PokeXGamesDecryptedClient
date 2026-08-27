sampler2D u_Tex0 : s0;
float u_GlobalTime : c0;
float2 u_FragCenter : c1;

static const float speed = 8.;
static const float strength = .10;
static const float wavesize = 60.;
static const float wavesize2 = 5.;

struct PixelShaderInput {
    float4 gl_FragCoord : SV_POSITION;
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 cPos = input.gl_FragCoord.xy - u_FragCenter;
    float cLength = length(cPos)*3.;
    float2 uv = input.v_TexCoord.xy + ((cPos/cLength)*sin(cLength/wavesize-u_GlobalTime*speed)/wavesize2)*strength;
    float4 fragColor = tex2D(u_Tex0, uv);
    return fragColor;
}
