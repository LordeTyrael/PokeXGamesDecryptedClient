sampler2D u_Tex0 : s0;
sampler2D u_Tex1 : s1;
float u_Time : c0;
float u_Level : c1;
float2 u_TexScale : c2;
float2 u_MapGlobalCoord : c3;
// float2 _u_MapCnterCoord : c4; change to u_ MapCenterCoord.

static const float2 snow_direction = float2(-1.0,1.0);
static const float snow_speed = 0.10;
static const float snow_pressure = 0.5;
static const float snow_zoom = 1.0;

static const float4 mistcolor = float4(1.0,1.0,1.0,1.0);
static const float mist_pressure = 0.0;
static const float bg_pressure = 1.0;

struct PixelShaderInput
{
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 uv = float2(input.v_TexCoord.x, 1.0 - input.v_TexCoord.y);
    float2 b = float2(u_TexScale.y/u_TexScale.x, 1.0);
    float2 snow_offset = u_MapGlobalCoord + (uv * b  + (snow_direction * u_Time * (snow_speed * snow_zoom)));
    float4 snowcol = tex2D(u_Tex1, snow_offset) * snow_pressure;
    float4 color = tex2D(u_Tex0,input.v_TexCoord);
    /* float len = length(uv - u_MapCnterCoord)*1.0; ps_3_0 compiler optimize and remove u_ MapCenterCoord.
    float4 mistcol = mistcolor * len * mist_pressure; */
    float4 outcolor = color * bg_pressure +  snowcol /*+ mistcol*/;
    return outcolor * u_Level + (1.0 - u_Level) * color;
}
