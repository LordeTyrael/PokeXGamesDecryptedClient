sampler2D u_Tex0 : s0;
float u_Time : c0;

struct PixelShaderInput {
    float2 v_TexCoord : TEXCOORD0;
};

float4 main(PixelShaderInput input) : SV_Target
{
    float2 q = float2(input.v_TexCoord.x, 1.0-input.v_TexCoord.y);
    float2 uv = 0.5 + (q-0.5)*(0.9 + 0.1*sin(0.2*u_Time));

    float3 oricol = tex2D(u_Tex0, input.v_TexCoord).xyz;
    float3 col = oricol;

    col = clamp(col*0.5+0.5*col*col*1.2,0.0,1.0);

    col *= 0.5 + 0.5*16.0*uv.x*uv.y*(1.0-uv.x)*(1.0-uv.y);

    col *= float3(0.8,1.0,0.7);

    col *= 0.9+0.1*sin(10.0*u_Time+uv.y*1000.0);

    col *= 0.97+0.03*sin(110.0*u_Time);

    return float4(col,1.0);
}
