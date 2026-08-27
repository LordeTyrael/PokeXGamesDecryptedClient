sampler2D u_Tex0 : s0;
float u_GlobalTime : c0;
float4 u_Color : c1;

float rayStrength(float2 raySource, float2 rayRefDirection, float2 coord, float seedA, float seedB, float speed)
{
    float2 sourceToCoord = coord - raySource;
    float cosAngle = dot(normalize(sourceToCoord), rayRefDirection);

    return clamp(
        (0.45 + 0.15 * sin(cosAngle * seedA + u_GlobalTime * speed)) +
        (0.3 + 0.2 * cos(-cosAngle * seedB + u_GlobalTime * speed)),
        0.0, 1.0) *
        clamp(length(sourceToCoord), 0.5, 1.0);
}

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 uv = input.v_TexCoord.xy;
    uv.y = 1.0 - uv.y;
    float2 coord = float2(input.v_TexCoord.x, 1.0-input.v_TexCoord.y);


    // Set the parameters of the sun rays
    float2 rayPos1 = float2(0.03, 1.0);
    float2 rayRefDir1 = normalize(float2(1.0, -0.116));
    float raySeedA1 = 36.2214;
    float raySeedB1 = 21.11349;
    float raySpeed1 = 1.5;


    // Calculate the colour of the sun rays on the current fragment
    float4 rays1 =
        float4(1.0, 1.0, 1.0, 1.0) *
        rayStrength(rayPos1, rayRefDir1, coord, raySeedA1, raySeedB1, raySpeed1);


    float4 color = rays1 * 0.5;

    // Attenuate brightness towards the bottom, simulating light-loss due to depth.
    // Give the whole thing a blue-green tinge as well.
    float brightness = 1.0 - coord.y;
    color.x *= 0.1 + (brightness * 0.8);
    color.y *= 0.3 + (brightness * 0.6);
    color.z *= 0.5 + (brightness * 0.5);

    return tex2D(u_Tex0, input.v_TexCoord) + color * u_Color;
}
