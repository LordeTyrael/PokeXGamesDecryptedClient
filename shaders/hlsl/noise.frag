uniform sampler2D u_Tex0 : s0;
uniform float u_Time : c0;
uniform float2 u_Resolution : c1;

static const float PI = 3.1415926535897932;

// speed
static float speed = 0.16;
static float speed_x = 0.13;
static float speed_y = 0.12;

// geometry
static float intensity = 100.;
static int steps = 3;
static float frequency = 100.0;
static int angle = 7; // better when a prime

// reflection and emboss
static float delta = 1000.;
static float intence = 10.2;
static float emboss = 1.;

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
        col = col + cos( (adjc.x*cos(theta) - adjc.y*sin(theta))*frequency)*intensity;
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
    return tex2D(u_Tex0,c1)*(alpha);
}
