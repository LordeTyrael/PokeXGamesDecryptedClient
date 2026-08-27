sampler2D u_Tex0 : s0;
float u_Level : c0;
float2 u_TexScale : c1;
float2 u_MapCenterCoord : c2;

static const float dist = 0.003;
static const float original_pressure = 0.5;
static const float center_pressure = 0.15;
static const float border_pressure = 0.9;
static const int passes = 4;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

//15:45 You see a porygon ground. ID: 12655. Position(X: 3520 Y: 3691 Z: 8). Dat id:11899. Ground id:12655
float4 main(PixelShaderInput input) : SV_Target
{
    float2 uv = float2(input.v_TexCoord.x, 1.0-input.v_TexCoord.y);
    float2 b = float2(u_TexScale.y/u_TexScale.x, 1.0);
    float3 color = tex2D(u_Tex0, input.v_TexCoord).rgb;
    float3 sum = color * original_pressure;
    float len = length(uv - u_MapCenterCoord);
    float percent = (len*len);
    float pp = (center_pressure + (border_pressure/4.0) * percent) / float(passes);
    for(int i=0;i<passes;++i) {
        float2 mul = b*dist*float(i)*(1.0-percent);
        sum += tex2D(u_Tex0, input.v_TexCoord + float2( 0.0, -1.0)*mul).rgb * pp;
        sum += tex2D(u_Tex0, input.v_TexCoord + float2(-1.0,  0.0)*mul).rgb * pp;
        sum += tex2D(u_Tex0, input.v_TexCoord + float2( 0.0,  1.0)*mul).rgb * pp;
        sum += tex2D(u_Tex0, input.v_TexCoord + float2( 1.0,  0.0)*mul).rgb * pp;
    }
    return float4(lerp(color, sum, u_Level),1.0);
}