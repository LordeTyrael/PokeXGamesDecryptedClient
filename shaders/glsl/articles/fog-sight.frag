// Fog-sight item shader
// Renders a circular transparent region around nearby creatures so they
// visually "part" the fog.  Supports up to 8 merged circles (player + up to
// 7 other creatures) whose union is computed per-pixel.
//
// Auto-uniforms supplied by the engine:
//   u_Tex0       - item sprite atlas
//   u_Color      - painter colour modulation (u_Color.a = item base opacity)
//   u_Resolution - current framebuffer size in pixels (vec2)
//
// Per-item uniforms set by Item::draw():
//   u_FogCircle0..7 - vec3(centerX, centerY, alpha) per circle
//                     center in framebuffer space (top-left origin),
//                     alpha: fade progress 0..1 (0 = invisible, 1 = full)
//   u_FogRadius     - shared maximum circle radius in pixels (float)
//   u_FogCount      - number of active circles: 1.0 .. 8.0 (float)

varying mediump vec2 v_TexCoord;
uniform sampler2D    u_Tex0;
uniform lowp vec4    u_Color;
uniform mediump vec2 u_Resolution;
uniform float u_Time;

uniform mediump vec3  u_FogCircle0;
uniform mediump vec3  u_FogCircle1;
uniform mediump vec3  u_FogCircle2;
uniform mediump vec3  u_FogCircle3;
uniform mediump vec3  u_FogCircle4;
uniform mediump vec3  u_FogCircle5;
uniform mediump vec3  u_FogCircle6;
uniform mediump vec3  u_FogCircle7;
uniform mediump float u_FogRadius;
uniform mediump float u_FogCount;

// Value noise — produces organic-looking perturbation for the circle border.
mediump float hashNoise(vec2 p) {
    p = fract(p * vec2(127.1, 311.7));
    p += dot(p, p + 74.27);
    return fract(p.x * p.y);
}

mediump float valueNoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f); // smoothstep interpolation
    return mix(
        mix(hashNoise(i),                    hashNoise(i + vec2(1.0, 0.0)), f.x),
        mix(hashNoise(i + vec2(0.0, 1.0)),   hashNoise(i + vec2(1.0, 1.0)), f.x),
        f.y
    );
}

// Returns the fog value [0=clear, 1=opaque] for one circle.
// circle.xy = center, circle.z = alpha (fade progress).
// The circle's clearing radius is scaled by alpha so it grows in over time.
// The border is perturbed with value noise to give an organic, uneven edge.
mediump float circFog(vec2 pixelPos, vec3 circle) {
    float r = u_FogRadius * circle.z;
    if(r <= 0.0) return 1.0;

    // Sample noise relative to circle center so walking/scrolling doesn't
    // affect the pattern — only u_Time drives the animation.
    vec2 localPos = pixelPos - circle.xy;
    vec2 drift1 = vec2(u_Time * 1.5, u_Time * 1.1);
    vec2 drift2 = vec2(u_Time * 2.1, u_Time * 1.7);
    float n  = valueNoise(localPos * 0.030 + drift1);
    n += 0.5 * valueNoise(localPos * 0.065 + drift2);
    n /= 1.5; // normalise back to [0,1]

    // Displace the effective distance — positive noise pushes border outward.
    float disp = (n - 0.5) * 2.0 * (r * 0.18);
    float dist  = length(pixelPos - circle.xy) + disp;

    return smoothstep(r * 0.5, r, dist);
}

void main()
{
    vec4 color = texture2D(u_Tex0, v_TexCoord) * u_Color;

    // gl_FragCoord uses bottom-left origin; flip to top-left to match C++ coords.
    vec2 pixelPos = vec2(gl_FragCoord.x, u_Resolution.y - gl_FragCoord.y);

    // Union of all circles: minimum fog value across all active circles.
    float fog = circFog(pixelPos, u_FogCircle0);
    if(u_FogCount >= 2.0) fog = min(fog, circFog(pixelPos, u_FogCircle1));
    if(u_FogCount >= 3.0) fog = min(fog, circFog(pixelPos, u_FogCircle2));
    if(u_FogCount >= 4.0) fog = min(fog, circFog(pixelPos, u_FogCircle3));
    if(u_FogCount >= 5.0) fog = min(fog, circFog(pixelPos, u_FogCircle4));
    if(u_FogCount >= 6.0) fog = min(fog, circFog(pixelPos, u_FogCircle5));
    if(u_FogCount >= 7.0) fog = min(fog, circFog(pixelPos, u_FogCircle6));
    if(u_FogCount >= 8.0) fog = min(fog, circFog(pixelPos, u_FogCircle7));

    // Smooth transition: fully transparent at center, fully opaque at edge.
    // mix(0.25, 1.0, ...) keeps items 25% visible inside the circle.
    color.a *= mix(0.25, 1.0, fog);
    gl_FragColor = color;
}
