sampler2D u_Tex0 : s0;
sampler2D u_Tex1 : s1;

float u_GlobalTime : c0;
float u_Level : c1;
float2 u_TexScale : c2;

static const float2 background_direction = float2(-1.0,1.0);
static const float background_speed = 0.10;
static const float background_pressure = 0.5;
static const float background_zoom = 1.0;

static const float4 mistcolor = float4(1.0,1.0,1.0,1.0);
static const float mist_pressure = 0.0;
static const float bg_pressure = 1.0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 b = float2(u_TexScale.y/u_TexScale.x, 1.0);
    float2 background_offset = (input.v_TexCoord * b  + (background_direction * u_GlobalTime * (background_speed * background_zoom)));
    float4 snowcol = tex2D(u_Tex1, background_offset) * background_pressure;
    float4 color = tex2D(u_Tex0,input.v_TexCoord);
    float len = length(input.v_TexCoord)*1.0;
    float4 mistcol = mistcolor * len * mist_pressure;
    float4 outcolor = color * bg_pressure +  snowcol + mistcol;
    return outcolor * u_Level + (1.0 - u_Level) * color;
}
