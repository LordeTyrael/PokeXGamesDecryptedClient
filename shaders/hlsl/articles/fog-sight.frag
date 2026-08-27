// Fog-sight item shader (DX9 / HLSL)
// See the GLSL version for full documentation.

sampler2D u_Tex0        : s0;
float4    u_Color       : c0;
float3    u_FogCircle0  : c1;
float3    u_FogCircle1  : c2;
float3    u_FogCircle2  : c3;
float3    u_FogCircle3  : c4;
float3    u_FogCircle4  : c5;
float3    u_FogCircle5  : c6;
float3    u_FogCircle6  : c7;
float3    u_FogCircle7  : c8;
float     u_FogRadius   : c9;
float     u_FogCount    : c10;
float     u_Time        : c11;

struct PixelShaderInput
{
    float4 gl_FragCoord : SV_Position;
    float2 v_TexCoord   : TEXCOORD0;
};

// Value noise — produces organic-looking perturbation for the circle border.
float hashNoise(float2 p)
{
    p = frac(p * float2(127.1, 311.7));
    p += dot(p, p + 74.27);
    return frac(p.x * p.y);
}

float valueNoise(float2 p)
{
    float2 i = floor(p);
    float2 f = frac(p);
    f = f * f * (3.0 - 2.0 * f);
    return lerp(
        lerp(hashNoise(i),                     hashNoise(i + float2(1.0, 0.0)), f.x),
        lerp(hashNoise(i + float2(0.0, 1.0)),  hashNoise(i + float2(1.0, 1.0)), f.x),
        f.y
    );
}

// circle.xy = center, circle.z = alpha (fade progress).
float circFog(float2 pixelPos, float3 circle)
{
    float r = u_FogRadius * circle.z;
    if(r <= 0.0) return 1.0;

    float2 localPos = pixelPos - circle.xy;
    float2 drift1 = float2(u_Time * 1.5, u_Time * 1.1);
    float2 drift2 = float2(u_Time * 2.1, u_Time * 1.7);
    float n  = valueNoise(localPos * 0.030 + drift1);
    n += 0.5 * valueNoise(localPos * 0.065 + drift2);
    n /= 1.5;

    float disp = (n - 0.5) * 2.0 * (r * 0.18);
    float dist  = length(pixelPos - circle.xy) + disp;

    return smoothstep(r * 0.5, r, dist);
}

float4 main(PixelShaderInput input) : SV_Target
{
    float4 color = tex2D(u_Tex0, input.v_TexCoord) * u_Color;

    // DX9 SV_Position is top-left origin — same as our C++ screen coords.
    float2 pixelPos = input.gl_FragCoord.xy;

    float fog = circFog(pixelPos, u_FogCircle0);
    if(u_FogCount >= 2.0) fog = min(fog, circFog(pixelPos, u_FogCircle1));
    if(u_FogCount >= 3.0) fog = min(fog, circFog(pixelPos, u_FogCircle2));
    if(u_FogCount >= 4.0) fog = min(fog, circFog(pixelPos, u_FogCircle3));
    if(u_FogCount >= 5.0) fog = min(fog, circFog(pixelPos, u_FogCircle4));
    if(u_FogCount >= 6.0) fog = min(fog, circFog(pixelPos, u_FogCircle5));
    if(u_FogCount >= 7.0) fog = min(fog, circFog(pixelPos, u_FogCircle6));
    if(u_FogCount >= 8.0) fog = min(fog, circFog(pixelPos, u_FogCircle7));

    color.a *= lerp(0.25, 1.0, fog);
    return color;
}
