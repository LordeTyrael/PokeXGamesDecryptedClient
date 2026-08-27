grayscale:
  fragment-shader: |
    varying mediump vec2 v_TexCoord;
    uniform sampler2D u_Tex0;
    uniform lowp float u_Level;
    uniform lowp vec4 u_Color;
    void main() {
        lowp vec4 pixcol = texture2D(u_Tex0, v_TexCoord);
        lowp float gray = dot(pixcol.rgb, vec3(0.299, 0.587, 0.114));
        gl_FragColor = vec4(mix(pixcol.rgb, vec3(gray, gray, gray), u_Level), pixcol.a) * u_Color;
    }

// filters
filter-negative: |
  varying mediump vec2 v_TexCoord;
  uniform sampler2D u_Tex0;
  uniform lowp float u_Level;
  void main() {
      lowp vec4 pixcol = texture2D(u_Tex0, v_TexCoord);
      lowp vec3 neg = vec3(1.0, 1.0, 1.0) - pixcol.rgb;
      gl_FragColor = vec4(mix(pixcol.rgb, neg, u_Level), pixcol.a);
  }

filter-grayscale: |
  varying mediump vec2 v_TexCoord;
  uniform sampler2D u_Tex0;
  uniform lowp float u_Level;
  void main() {
      lowp vec4 pixcol = texture2D(u_Tex0, v_TexCoord);
      lowp float gray = dot(pixcol.rgb, vec3(0.299, 0.587, 0.114));
      gl_FragColor = vec4(mix(pixcol.rgb, vec3(gray, gray, gray), u_Level), pixcol.a);
  }

filter-sepia: |
  varying mediump vec2 v_TexCoord;
  uniform sampler2D u_Tex0;
  uniform lowp float u_Level;
  void main() {
      lowp vec4 pixcol = texture2D(u_Tex0, v_TexCoord);
      lowp vec3 sepia = vec3(dot(pixcol.rgb, vec3(.393, .769, .189)),
                                  dot(pixcol.rgb, vec3(.349, .686, .168)),
                                  dot(pixcol.rgb, vec3(.272, .534, .131)));
      gl_FragColor = vec4(mix(pixcol.rgb, sepia, u_Level), pixcol.a);
  }

filter-gamma: |
  varying mediump vec2 v_TexCoord;
  uniform sampler2D u_Tex0;
  uniform lowp float u_Level;
  uniform lowp float u_Size;
  void main() {
      lowp vec4 pixcol = texture2D(u_Tex0, v_TexCoord);
      lowp vec3 color = pow(pixcol.rgb, vec3(u_Size));
      gl_FragColor = vec4(mix(pixcol.rgb, color, u_Level), pixcol.a);
  }

filter-bleach: |
  varying mediump vec2 v_TexCoord;
  uniform sampler2D u_Tex0;
  uniform lowp float u_Level;
  void main() {
      vec4 base = texture2D(u_Tex0, v_TexCoord);
      vec3 lumCoeff = vec3(0.25, 0.65, 0.1);
      float lum = dot(lumCoeff, base.rgb);
      vec3 blend = vec3(lum);
      float L = min(1.0, max(0.0, 10.0 * (lum - 0.45 )));
      vec3 result1 = 2.0 * base.rgb * blend;
      vec3 result2 = 1.0 - 2.0 * (1.0 - blend) * (1.0 - base.rgb);
      vec3 newColor = mix(result1, result2, L);
      float opacity = 1.0;
      float A2 = opacity * base.a;
      gl_FragColor = vec4(mix(base.rgb, newColor, u_Level), base.a);
  }

h: |
  varying mediump vec2 v_TexCoord;
  uniform sampler2D u_Tex0;
  uniform lowp vec4 u_Color;
  void main() {
      // rgb => hsl
      highp vec4 color = texture2D(u_Tex0, v_TexCoord);
      // apply hue
      highp float angle = (u_Color.r - 0.5) * 2.0 * 3.14159265;
      highp float s = 1.73205081 * sin(angle), c = cos(angle);
      highp vec3 weights = (vec3(2.0 * c, -s - c, s - c) + 1.0) * 0.33333333;
      color.rgb = vec3(dot(color.rgb, weights.xyz), dot(color.rgb, weights.zxy), dot(color.rgb, weights.yzx));
      color.a *= u_Color.a;
      gl_FragColor = color;
  }

s: |
  varying mediump vec2 v_TexCoord;
  uniform sampler2D u_Tex0;
  uniform lowp vec4 u_Color;
  void main() {
      // rgb => hsl
      lowp vec4 color = texture2D(u_Tex0, v_TexCoord);
      // apply saturation
      color.rgb = mix(vec3(dot(color.rgb, vec3(0.299, 0.587, 0.114))), color.rgb, u_Color.g * 2.0);
      color.a *= u_Color.a;
      gl_FragColor = color;
  }

l: |
  varying mediump vec2 v_TexCoord;
  uniform sampler2D u_Tex0;
  uniform lowp vec4 u_Color;
  void main() {
      // rgb => hsl
      lowp vec4 color = texture2D(u_Tex0, v_TexCoord);
      // apply lightness
      color.rgb += vec3(u_Color.b - 0.5);
      color.a *= u_Color.a;
      gl_FragColor = color;
  }

hs: |
  varying mediump vec2 v_TexCoord;
  uniform sampler2D u_Tex0;
  uniform lowp vec4 u_Color;
  void main() {
      // rgb => hsl
      highp vec4 color = texture2D(u_Tex0, v_TexCoord);
      // apply hue
      highp float angle = (u_Color.r - 0.5) * 2.0 * 3.14159265;
      highp float s = 1.73205081 * sin(angle), c = cos(angle);
      highp vec3 weights = (vec3(2.0 * c, -s - c, s - c) + 1.0) * 0.33333333;
      color.rgb = vec3(dot(color.rgb, weights.xyz), dot(color.rgb, weights.zxy), dot(color.rgb, weights.yzx));
      // apply saturation
      color.rgb = mix(vec3(dot(color.rgb, vec3(0.299, 0.587, 0.114))), color.rgb, u_Color.g * 2.0);
      color.a *= u_Color.a;
      gl_FragColor = color;
  }

hl: |
  varying mediump vec2 v_TexCoord;
  uniform sampler2D u_Tex0;
  uniform lowp vec4 u_Color;
  void main() {
      // rgb => hsl
      highp vec4 color = texture2D(u_Tex0, v_TexCoord);
      // apply hue
      highp float angle = (u_Color.r - 0.5) * 2.0 * 3.14159265;
      highp float s = 1.73205081 * sin(angle), c = cos(angle);
      highp vec3 weights = (vec3(2.0 * c, -s - c, s - c) + 1.0) * 0.33333333;
      color.rgb = vec3(dot(color.rgb, weights.xyz), dot(color.rgb, weights.zxy), dot(color.rgb, weights.yzx));
      // apply lightness
      color.rgb += vec3(u_Color.b - 0.5);
      color.a *= u_Color.a;
      gl_FragColor = color;
  }

hsl: |
  varying mediump vec2 v_TexCoord;
  uniform sampler2D u_Tex0;
  uniform lowp vec4 u_Color;
  void main() {
      // rgb => hsl
      highp vec4 color = texture2D(u_Tex0, v_TexCoord);
      // apply hue
      highp float angle = (u_Color.r - 0.5) * 2.0 * 3.14159265;
      highp float s = 1.73205081 * sin(angle), c = cos(angle);
      highp vec3 weights = (vec3(2.0 * c, -s - c, s - c) + 1.0) * 0.33333333;
      color.rgb = vec3(dot(color.rgb, weights.xyz), dot(color.rgb, weights.zxy), dot(color.rgb, weights.yzx));
      // apply saturation
      color.rgb = mix(vec3(dot(color.rgb, vec3(0.299, 0.587, 0.114))), color.rgb, u_Color.g * 2.0);
      // apply lightness
      color.rgb += vec3(u_Color.b - 0.5);
      color.a *= u_Color.a;
      gl_FragColor = color;
  }
