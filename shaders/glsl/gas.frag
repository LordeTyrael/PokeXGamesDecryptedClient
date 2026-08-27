uniform float u_Time;
uniform vec2 u_Resolution;
uniform sampler2D u_Tex0;
varying vec2 v_TexCoord;
uniform float u_ShaderFactor;

// smoke
float SMOKE_HEIGHT = .4;
const float SMOKE_CHOPPY = 2.0;
const float SMOKE_FREQ = 0.15;
float SEA_TIME = 21.;
mat2 octave_m = mat2(1.6,1.2,-1.2,1.6);

float hash( vec2 p ) {
    float h = dot(p,vec2(127.1,311.7));
    return fract(sin(h)*43758.5453123);
}

float noise( in vec2 p ) {
    vec2 i = floor( p );
    vec2 f = fract( p );
    vec2 u = f*f*(3.0-2.0*f);
    return -1.0+2.0*mix( mix( hash( i + vec2(0.0,0.0) ),
                     hash( i + vec2(1.0,0.0) ), u.x),
                mix( hash( i + vec2(0.0,1.0) ),
                     hash( i + vec2(1.0,1.0) ), u.x), u.y);
}

float sea_octave(vec2 uv, float choppy) {
    uv += noise(uv);
    vec2 wv = 1.0-abs(sin(uv));
    vec2 swv = abs(cos(uv));
    wv = mix(wv,swv,wv);
    return pow(1.0-pow(wv.x * wv.y,0.65),choppy);
}

float map_detailed(vec3 p) {
    float freq = SMOKE_FREQ;
    float amp = SMOKE_HEIGHT;
    float choppy = SMOKE_CHOPPY;
    vec2 uv = p.xz; uv.x *= 0.75;

    float d, h = 0.0;
    for(int i = 0; i < 3; i++) {
        d = sea_octave((uv+SEA_TIME)*freq,choppy);
        d += sea_octave((uv-SEA_TIME)*freq,choppy);
        h += d * amp;
        uv *= octave_m; freq *= 1.9; amp *= 0.22;
        choppy = mix(choppy,1.0,0.2);
    }
    return p.y - h;
}

void main( void )
{

    SEA_TIME += 21.0+sin(u_Time*0.1)*12.0;
    SMOKE_HEIGHT = (0.5+(sin(u_Time*0.77)*0.5))*0.2;
    SMOKE_HEIGHT += 0.125;

    float noiseVal = (1.0 - gl_FragCoord.y / u_Resolution.y);
    float x =gl_FragCoord.x / 12.-u_Time + sin(gl_FragCoord.x*0.01+u_Time*0.1);
    float y = pow(noiseVal + noise(vec2(1.0,0.0)+gl_FragCoord.xy/u_Resolution) * noiseVal + sin(gl_FragCoord.y*0.0001), 0.6);
    float z = gl_FragCoord.y / 10.-u_Time + cos(gl_FragCoord.x*0.01+u_Time*0.1);

    vec4 fog = vec4( vec3( map_detailed(vec3(x, y, z))), 0.7 );

    float rradd = sin(u_Time*0.4)*2.0;
    rradd = -abs(rradd-0.4);

    fog.r *= 0.6;
    fog.g *= 0.0;
    fog.b *= 1.2;

    gl_FragColor = mix(texture2D(u_Tex0, v_TexCoord), fog, 0.5 * u_ShaderFactor);
}
