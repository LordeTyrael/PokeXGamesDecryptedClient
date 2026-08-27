sampler2D u_Tex0 : s0;
float u_GlobalTime : c0;
float2 u_Resolution : c1;
float u_ShaderFactor : c2;
static const float PI = 3.1415926535897932;

// speed
static const float speed = 0.06;
static const float speed_x = 0.03;
static const float speed_y = 0.02;

// geometry
static const float intensity = 30.;
static const int steps = 5;
static const float frequency = 3.0;
static const int angle = 7; // better when a prime

// reflection and emboss
static const float delta = 100.;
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
        adjc.x += cos(theta)*u_GlobalTime*speed + u_GlobalTime * speed_x;
        adjc.y -= sin(theta)*u_GlobalTime*speed - u_GlobalTime * speed_y;
        col = col + cos( (adjc.x*cos(theta) - adjc.y*sin(theta))*frequency*u_ShaderFactor)*intensity*u_ShaderFactor;
    }
    return cos(col);
}

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 p = float2(input.v_TexCoord.x, 1.0-input.v_TexCoord.y), c1 = input.v_TexCoord, c2 = p;
    float cc1 = col(c1);

    c2.x += u_Resolution.x/delta;
    float dx = emboss*(cc1-col(c2))/delta;

    c2.x = p.x;
    c2.y += u_Resolution.y/delta;
    float dy = emboss*(cc1-col(c2))/delta;

    c1.x += dx;
    c1.y += dy;

    float alpha = 1.+dot(dx,dy)*intence;
    return tex2D(u_Tex0, c1)*(alpha);
}
