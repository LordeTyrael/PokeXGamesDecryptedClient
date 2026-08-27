float4 u_Color : c0;
float4 u_StrokeColor: c1;
float u_StrokeBorderWidth : c2;
float u_StrokeWidth : c3;
float u_Percent : c4;
float2 u_ProgressOffset : c5;
float2 u_ProgressSize : c6;
float u_GlobalTime : c7;
float u_Radius : c8;

#define PI 3.14159265359

float antiAliasCircle(float distFromEdge, float sharpness)
{
  return saturate((distFromEdge / sharpness) + 0.5);
}

float2x2 rotate(float angle) {
    return float2x2(float2(cos(angle), -sin(angle)), float2(sin(angle), cos(angle)));
}

float4 drawCircle(float4 color, float radius, float w, float dist, float sharpness)
{
  float outer = radius - w * 0.5;
  float inner = radius + w * 0.5;
  return color * (antiAliasCircle(inner - dist, sharpness)
                - antiAliasCircle(outer - dist, sharpness));
}

struct PixelShaderInput {
  float4 gl_FragCoord : SV_Position;
};

float4 main(PixelShaderInput input) : SV_Target
{
  float2 uv = (input.gl_FragCoord.xy - u_ProgressOffset - u_ProgressSize * 0.5);
  float dist = length(uv);

  float size = min(u_ProgressSize.x, u_ProgressSize.y);
  float radius = size * 0.4 + u_Radius;
  float sharpness = 1.35;
  
  float4 bgColor = drawCircle(u_Color, radius, u_StrokeBorderWidth, dist, sharpness);
  float4 progressColor = drawCircle(u_StrokeColor, radius, u_StrokeWidth, dist, sharpness);
  float4 outerColor = drawCircle(u_StrokeColor, radius*1.15, 5, dist, sharpness);
  float4 innerColor = drawCircle(u_StrokeColor, radius*0.85, 5, dist, sharpness);

  if(u_Percent >= 100.0)
    return bgColor + progressColor + outerColor + innerColor;
  else {
    float angle = atan2(-uv.x, uv.y) + PI;
    float fa = (angle - u_Percent * 0.01 * 2.0 * PI) * dist + 1.0;
    fa = clamp(fa, 0.0, 1.0);

    float4 color = lerp(progressColor + bgColor, bgColor, fa);

    float2 outerUV = mul(uv, rotate(u_GlobalTime * 3.0));
    angle = atan2(-outerUV.x, outerUV.y) + PI;
    fa = (angle - u_Percent * 0.01 * 2.0 * PI) * dist + 1.0;
    fa = clamp(fa, 0.0, 1.0);

    outerColor.a *= 1.0-fa;

    float2 innerUV = mul(uv, rotate(-u_GlobalTime * 3.0));
    angle = atan2(-innerUV.x, innerUV.y) + PI;
    fa = (angle - u_Percent * 0.01 * 2.0 * PI) * dist + 1.0;
    fa = clamp(fa, 0.0, 1.0);

    innerColor.a *= 1.0-fa;

    return color + outerColor + innerColor;
  }
}
