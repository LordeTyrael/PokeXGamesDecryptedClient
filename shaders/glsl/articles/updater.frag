uniform vec4 u_Color;
uniform vec4 u_StrokeColor;
uniform float u_StrokeBorderWidth;
uniform float u_StrokeWidth;
uniform float u_Percent;
uniform vec2 u_ProgressOffset;
uniform vec2 u_ProgressSize;
uniform float u_GlobalTime;
uniform float u_Radius;

float PI = 3.14159265359;

float antiAliasCircle(float distFromEdge, float sharpness)
{
  return clamp((distFromEdge / sharpness) + 0.5, 0.0, 1.0);
}

mat2 rotate(float angle)
{
  return mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle)));
}

vec4 drawCircle(vec4 color, float radius, float w, float dist, float sharpness)
{
  float outer = radius - w * 0.5;
  float inner = radius + w * 0.5;
  return color * (antiAliasCircle(inner - dist, sharpness)
                - antiAliasCircle(outer - dist, sharpness));
}

void main()
{
  vec2 uv = (gl_FragCoord.xy - u_ProgressOffset - u_ProgressSize * 0.5);
  float dist = length(uv);

  float size = min(u_ProgressSize.x, u_ProgressSize.y);
  float radius = size * 0.4 + u_Radius;
  float sharpness = 1.35;

  vec4 bgColor = drawCircle(u_Color, radius, u_StrokeBorderWidth, dist, sharpness);
  vec4 progressColor = drawCircle(u_StrokeColor, radius, u_StrokeWidth, dist, sharpness);
  vec4 outerColor = drawCircle(u_StrokeColor, radius*1.15, 5.0, dist, sharpness);
  vec4 innerColor = drawCircle(u_StrokeColor, radius*0.85, 5.0, dist, sharpness);

  if(u_Percent >= 100.0)
    gl_FragColor = bgColor + progressColor + outerColor + innerColor;
  else {
    float angle = atan(-uv.x, -uv.y) + PI;
    float fa = (angle - u_Percent * 0.01 * 2.0 * PI) * dist + 1.0;
    fa = clamp(fa, 0.0, 1.0);

    vec4 color = mix(progressColor + bgColor, bgColor, fa);

    vec2 outerUV = uv * rotate(u_GlobalTime * 3.0);
    angle = atan(-outerUV.x, -outerUV.y) + PI;
    fa = (angle - u_Percent * 0.01 * 2.0 * PI) * dist + 1.0;
    fa = clamp(fa, 0.0, 1.0);

    outerColor.a *= 1.0-fa;

    vec2 innerUV = uv * rotate(-u_GlobalTime * 3.0);
    angle = atan(-innerUV.x, -innerUV.y) + PI;
    fa = (angle - u_Percent * 0.01 * 2.0 * PI) * dist + 1.0;
    fa = clamp(fa, 0.0, 1.0);

    innerColor.a *= 1.0-fa;

    gl_FragColor = color + outerColor + innerColor;
  }
}
