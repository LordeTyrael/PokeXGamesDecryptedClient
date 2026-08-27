sampler2D u_Tex0 : s0;
float u_Time : c0;
float2 u_Resolution : c1;
float2 u_MapCenterCoord : c2;
float u_Level : c3;
float u_ShaderFactor : c4;

static const float PI = 3.1415926535897932;

// speed
static const float speed = 0.01;
static const float speed_x = 0.03;
static const float speed_y = 0.02;

// geometry
static const float intensity = 90.;
static const int steps = 2;
static const float frequency = 5.0;
static const int angle = 7; // better when a prime

// reflection and emboss
static const float delta = 300.;
static const float intence = 1.2;
static const float emboss = 0.1;

//---------- crystals effect
float col(float2 coord)
{
    float delta_theta = 2.0 * PI / float(angle);
    float col = 0.0;
    float theta = 0.0;
    for(int i = 0; i < steps; i++) {
        float2 adjc = coord;
        theta = delta_theta*float(i);
        adjc.x += cos(theta)*u_Time*speed + u_Time * speed_x;
        adjc.y -= sin(theta)*u_Time*speed - u_Time * speed_y;
        col = col + cos( (adjc.x*cos(theta) - adjc.y*sin(theta))*frequency*u_ShaderFactor)*intensity*u_ShaderFactor;
    }
    return cos(col);
}

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 uv = float2(input.v_TexCoord.x, 1.0-input.v_TexCoord.y);
    float2 p = input.v_TexCoord, c1 = p, c2 = p;
    float cc1 = col(c1);

    c2.x += u_Resolution.x/delta;
    float dx = emboss*(cc1-col(c2))/delta;

    c2.x = p.x;
    c2.y += u_Resolution.y/delta;
    float dy = emboss*(cc1-col(c2))/delta;

    c1.x += dx;
    c1.y += dy;

    float alpha = 1.+dot(dx,dy)*intence;

    float4 mist = float4(0.3 + 0.2*sin(u_Time*0.5),0.9,0.0,1.0);
    float len = length(uv - u_MapCenterCoord)*1.0;
    float4 outcolor = (tex2D(u_Tex0,c1)*alpha) * 0.9;

    outcolor = outcolor  + mist * len * 0.8 * u_ShaderFactor;
    return outcolor * u_Level + (1.0 - u_Level) * tex2D(u_Tex0, input.v_TexCoord);
}
