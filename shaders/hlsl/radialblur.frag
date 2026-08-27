sampler2D u_Tex0 : s0;
float2 u_MapCenterCoord : c1;
float u_Level : c2;
float u_ShaderFactor : c3;

// some static const, tweak for best look
static const float sampleDist = 1.0;
static const float sampleStrength = 1.5;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    // 0.5,0.5 is the center of the screen
    // so substracting v_TexCoord from it will result in
    // a vector pointing to the middle of the screen
    float2 dir = float2(u_MapCenterCoord.x, 1.0-u_MapCenterCoord.y) - input.v_TexCoord.xy;

    // calculate the distance to the center of the screen
    float dist = sqrt(dir.x*dir.x + dir.y*dir.y);

    // normalize the direction (reuse the distance)
    dir = dir/dist;

    // this is the original colour of this fragment
    // using only this would result in a nonblurred version
    float4 color = tex2D(u_Tex0, input.v_TexCoord);

    float4 sum = color;

    // take 10 additional blur samples in the direction towards
    // the center of the screen
    sum += tex2D(u_Tex0, input.v_TexCoord - 0.08 * dir * sampleDist);
    sum += tex2D(u_Tex0, input.v_TexCoord - 0.05 * dir * sampleDist);
    sum += tex2D(u_Tex0, input.v_TexCoord - 0.03 * dir * sampleDist);
    sum += tex2D(u_Tex0, input.v_TexCoord - 0.02 * dir * sampleDist);
    sum += tex2D(u_Tex0, input.v_TexCoord - 0.01 * dir * sampleDist);
    sum += tex2D(u_Tex0, input.v_TexCoord + 0.01 * dir * sampleDist);
    sum += tex2D(u_Tex0, input.v_TexCoord + 0.02 * dir * sampleDist);
    sum += tex2D(u_Tex0, input.v_TexCoord + 0.03 * dir * sampleDist);
    sum += tex2D(u_Tex0, input.v_TexCoord + 0.05 * dir * sampleDist);
    sum += tex2D(u_Tex0, input.v_TexCoord + 0.08 * dir * sampleDist);

    // we have taken eleven samples
    sum *= 1.0/11.0;

    // weighten the blur effect with the distance to the
    // center of the screen ( further out is blurred more)
    float t = dist * sampleStrength * u_Level * u_ShaderFactor;
    t = clamp(t ,0.0,1.0); //0 &lt;= t &lt;= 1

    //Blend the original color with the averaged pixels
    return lerp(color, sum, t);
}