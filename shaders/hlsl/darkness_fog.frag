sampler2D u_Tex0 : s0;
float u_Time : c0;
float2 u_Resolution : c1;

float u_ShaderFactor : c2;

#define iterations 4
#define formuparam2 0.89

#define volsteps 10
#define stepsize 0.190

#define zoom 3.900
#define tile   0.450
#define speed2  0.020

#define brightness 0.2
#define darkmatter 0.400
#define distfading 0.560
#define saturation 0.400

#define transverseSpeed 1.1
#define cloud 0.2

float field(in float3 p)
{

	float strength = 10. + .5 * log(1.e-6 + frac(sin(u_Time) * 4373.11));
	float accum = 0.;
	float prev = 0.;
	float tw = 0.;

	for (int i = 0; i < 6; ++i) {
		float mag = dot(p, p);
		p = abs(p) / mag + float3(-.5, -.8 + 0.1*sin(u_Time*0.2 + 2.0), -1.1+0.3*cos(u_Time*0.15));
		float w = exp(-float(i) / 7.);
		accum += w * exp(-strength * pow(abs(mag - prev), 2.3));
		tw += w;
		prev = mag;
	}
	return max(0., 5. * accum / tw - .7);
}

struct PixelShaderInput {
		float4 gl_FragCoord : SV_POSITION;
    float2 v_TexCoord : TEXCOORD0;
};

float3 mod(float3 x, float3 y)
{
    return x - y * floor(x/y);
}

float mod(float x, float y)
{
    return x - y * floor(x/y);
}

float4 main(PixelShaderInput input) : SV_Target
{
 	float2 uv2 = 2. * input.gl_FragCoord.xy / u_Resolution.xy - 1.;
	float2 uvs = uv2 * u_Resolution.xy / max(u_Resolution.x, u_Resolution.y);
	float time2 = u_Time*1.9;
  float speed = speed2;
  speed = 0.00001 * cos(time2*0.02 + 3.1415926/4.0);

	//speed = 0.0;
	float formuparam = formuparam2;

	//get coords and direction
	float2 uv = uvs;

	//mouse rotation
	float a_xz = 0.9;
	float a_yz = -.6;
	float a_xy = 0.9 + u_Time*0.04;

	float2x2 rot_xz = float2x2(cos(a_xz),sin(a_xz),-sin(a_xz),cos(a_xz));
	float2x2 rot_yz = float2x2(cos(a_yz),sin(a_yz),-sin(a_yz),cos(a_yz));
	float2x2 rot_xy = float2x2(cos(a_xy),sin(a_xy),-sin(a_xy),cos(a_xy));

	float v2 =1.0;
	float3 dir=float3(uv*zoom,1.);
	float3 from=float3(0.0, 0.0,0.0);

  from.x -= .5*(-0.5);
  from.y -= .5*(-0.5);

	float3 forward = float3(0.,0.,1.);

	from.x += transverseSpeed*(1.0)*cos(0.01*u_Time) + 0.001*u_Time;
	from.y += transverseSpeed*(1.0)*sin(0.01*u_Time) + 0.001*u_Time;
	from.z += 0.003*u_Time;

	dir.xy=mul(dir.xy, rot_xy);
	forward.xy = mul(forward.xy, rot_xy);

	dir.xz=mul(dir.xz, rot_xz);
	forward.xz = mul(forward.xz, rot_xz);

	dir.yz= mul(dir.yz, rot_yz);
	forward.yz = mul(forward.yz, rot_yz);

	from.xy=mul(from.xy, -rot_xy);
	from.xz=mul(from.xz, rot_xz);
	from.yz= mul(from.yz, rot_yz);

	//zoom
	float zooom = (time2-13311.)*speed;
	from += forward* zooom;
	float sampleShift = mod( zooom, stepsize );

	float zoffset = -sampleShift;
	sampleShift /= stepsize; // make from 0 to 1

	//volumetric rendering
	float s=0.54;
	float s3 = s + stepsize/2.0;
	float3 v=float3(0.,0.,0.);
	float t3 = 0.0;

	float3 backCol2 = float3(0.,0.,0.);
	for (int r=0; r<volsteps; r++) {
		float3 p2=from+(s+zoffset)*dir;// + float3(0.,0.,zoffset);
		float3 p3=(from+(s3+zoffset)*dir )* (1.9/zoom);// + float3(0.,0.,zoffset);

		p2 = abs(float3(tile,tile,tile)-mod(p2,float3(tile*2.,tile*2.,tile*2.))); // tiling fold
		p3 = abs(float3(tile,tile,tile)-mod(p3,float3(tile*2.,tile*2.,tile*2.))); // tiling fold

		#ifdef cloud
		t3 = field(p3);
		#endif

		float pa,a=pa=0.;
		for (int i=0; i<iterations; i++) {
			p2=abs(p2)/dot(p2,p2)-formuparam; // the magic formula
			//p=abs(p)/max(dot(p,p),0.005)-formuparam; // another interesting way to reduce noise
			float D = abs(length(p2)-pa); // absolute sum of average change

			if (i > 2) {
				a += i > 7 ? min( 12., D) : D;
			}
			pa=length(p2);
		}

		//float dm=max(0.,darkmatter-a*a*.001); //dark matter
		a*=a*a; // add contrast
		//if (r>3) fade*=1.-dm; // dark matter, don't render near
		// brightens stuff up a bit
		float s1 = s+zoffset;
		// need closed form expression for this, now that we shift samples
		float fade = pow(distfading,max(0.,float(r)-sampleShift));

		//t3 += fade;
		v+=fade;

		// fade out samples as they approach the camera
		if( r == 0 )
			fade *= (1. - (sampleShift));
		// fade in samples as they approach from the distance
		if( r == volsteps-1 )
			fade *= sampleShift;
		v+=float3(s1,s1*s1,s1*s1*s1*s1)*a*brightness*fade; // coloring based on distance

		backCol2 += lerp(.6, 1., v2) * float3(0.20 * t3 * t3 * t3, 0.4 * t3 * t3, t3 * 0.7) * fade;
		s+=stepsize;
		s3 += stepsize;
	}

	float lengthv = length(v);
	v=lerp(float3(lengthv,lengthv,lengthv),v,saturation); //color adjust
	float4 forCol2 = float4(v*.01,1.);

	#ifdef cloud
	backCol2 *= cloud*u_ShaderFactor;
	#endif

	backCol2.r *= 1.80;
	backCol2.g *= 0.05;
	backCol2.b *= 0.90;

	backCol2.b = 0.5*lerp(backCol2.b, backCol2.g, 0.2);
	backCol2.g = 0.0;

	backCol2.bg = lerp(backCol2.gb, backCol2.bg, 0.5*(cos(u_Time*0.01) + 1.0));

	return lerp(tex2D(u_Tex0, input.v_TexCoord), float4(backCol2, 1.0), 0.19);
}
