sampler2D u_Tex0 : s0;
float u_GlobalTime : c0;
float2 u_Resolution : c1;

static const float PI = 3.1415926535897932;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

// speed
const float speed = 0.16;
static const float speed_x = 0.13;
static const float speed_y = 0.12;

// geometry
static const float intensity = 20.;
static const int steps = 2;
static const float frequency = 100.0;
static const int angle = 7; // better when a prime

// reflection and emboss
static const float delta = 600.;
static const float intence = 30.2;
static const float emboss = 1.;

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
        col = col + cos( (adjc.x*cos(theta) - adjc.y*sin(theta))*frequency)*intensity;
    }
    return cos(col);
}

float4 main(PixelShaderInput input) : SV_Target
{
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
    float4 fragColor = tex2D(u_Tex0,c1)*(alpha);
    return fragColor;
}
