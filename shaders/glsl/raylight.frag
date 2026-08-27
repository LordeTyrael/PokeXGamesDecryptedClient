uniform float u_GlobalTime;
uniform sampler2D u_Tex0;
varying vec2 v_TexCoord;
uniform lowp vec4 u_Color;

float rayStrength(vec2 raySource, vec2 rayRefDirection, vec2 coord, float seedA, float seedB, float speed)
{
    vec2 sourceToCoord = coord - raySource;
    float cosAngle = dot(normalize(sourceToCoord), rayRefDirection);

    return clamp(
        (0.45 + 0.15 * sin(cosAngle * seedA + u_GlobalTime * speed)) +
        (0.3 + 0.2 * cos(-cosAngle * seedB + u_GlobalTime * speed)),
        0.0, 1.0) *
        clamp(length(sourceToCoord), 0.5, 1.0);
}

void main()
{
    vec2 uv = v_TexCoord.xy;
    uv.y = 1.0 - uv.y;
    vec2 coord = vec2(v_TexCoord.x, v_TexCoord.y);


    // Set the parameters of the sun rays
    vec2 rayPos1 = vec2(0.03, 1.0);
    vec2 rayRefDir1 = normalize(vec2(1.0, -0.116));
    float raySeedA1 = 36.2214;
    float raySeedB1 = 21.11349;
    float raySpeed1 = 1.5;


    // Calculate the colour of the sun rays on the current fragment
    vec4 rays1 =
        vec4(1.0, 1.0, 1.0, 1.0) *
        rayStrength(rayPos1, rayRefDir1, coord, raySeedA1, raySeedB1, raySpeed1);


    vec4 color = rays1 * 0.5;

    // Attenuate brightness towards the bottom, simulating light-loss due to depth.
    // Give the whole thing a blue-green tinge as well.
    float brightness = 1.0 - coord.y;
    color.x *= 0.1 + (brightness * 0.8);
    color.y *= 0.3 + (brightness * 0.6);
    color.z *= 0.5 + (brightness * 0.5);

    gl_FragColor = texture2D(u_Tex0, v_TexCoord) + color * u_Color;
}
