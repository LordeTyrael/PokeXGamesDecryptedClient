sampler2D u_Tex0 : s0;
float u_Time : c0;
float u_Level : c1;
float2 u_MapCenterCoord : c2;
float u_ShaderFactor : c3;

static const float2 dir45 = float2(1.0, 1.0);
static const float init = 0.01;
static const float range = 0.1;
static const float motion_range = 0.3;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float fade = u_Level + u_Level * sin(u_Time) * motion_range;
    float2 dir = u_MapCenterCoord - input.v_TexCoord;
    float dist = sqrt(dir.x*dir.x + dir.y*dir.y) * u_ShaderFactor;
    float scale = (1.0 - (init * fade)) + (dist*dist*range*fade);
    float4 color = tex2D(u_Tex0, -(dir*scale - u_MapCenterCoord));
    return color;
}
