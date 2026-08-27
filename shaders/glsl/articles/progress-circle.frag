uniform vec4 u_Color;
uniform vec4 u_StrokeColor;
uniform float u_StrokeBorderWidth;
uniform float u_StrokeWidth;
uniform float u_Percent;
uniform float u_Radius;
uniform vec2 u_ProgressOffset;
uniform vec2 u_ProgressSize;
uniform float u_FlipX;
uniform float u_FlipY;

float PI = 3.14159265359;

float antiAliasCircle(float distFromEdge, float sharpness)
{
  return clamp((distFromEdge / sharpness) + 0.5, 0.0, 1.0);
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

  if(u_Percent >= 100.0)
    gl_FragColor = bgColor + progressColor;
  else {
    vec2 angleUV = uv;
    angleUV.x = (u_FlipX < 1.0) ? angleUV.x : -angleUV.x;
    angleUV.y = (u_FlipY < 1.0) ? angleUV.y : -angleUV.y;

    float angle = atan(-angleUV.x, -angleUV.y) + PI;
    float fa = (angle - u_Percent * 0.01 * 2.0 * PI) * dist + 1.0;
    fa = clamp(fa, 0.0, 1.0);

    vec4 color = mix(progressColor + bgColor, bgColor, fa);

    gl_FragColor = color;
  }
}
