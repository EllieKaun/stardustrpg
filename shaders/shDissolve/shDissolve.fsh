
varying vec2 v_vTexcoord;
varying vec4 v_vColour;

uniform sampler2D u_mask;
uniform vec4 u_spriteUV;
uniform vec4 u_spriteTrim;
uniform vec4 u_maskUV;
uniform vec4 u_maskTrim;

void main()
{
    vec4 baseColour = v_vColour * texture2D(gm_BaseTexture, v_vTexcoord);

    vec2 local = (v_vTexcoord - u_spriteUV.xy) / (u_spriteUV.zw - u_spriteUV.xy);
    vec2 framePos = u_spriteTrim.xy + local * u_spriteTrim.zw;
    vec2 maskLocal = (framePos - u_maskTrim.xy) / u_maskTrim.zw;

    float maskAlpha = 0.0;
    if (all(greaterThanEqual(maskLocal, vec2(0.0))) && all(lessThanEqual(maskLocal, vec2(1.0)))) {
        maskAlpha = texture2D(u_mask, mix(u_maskUV.xy, u_maskUV.zw, maskLocal)).a;
    }

    gl_FragColor = vec4(baseColour.rgb, baseColour.a * (1.0 - maskAlpha));
}
