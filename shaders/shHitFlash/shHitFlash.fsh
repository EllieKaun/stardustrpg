
varying vec2 v_vTexcoord;
varying vec4 v_vColour;

uniform float u_flash;

void main()
{
    vec4 baseColour = v_vColour * texture2D(gm_BaseTexture, v_vTexcoord);
    gl_FragColor = vec4(mix(baseColour.rgb, vec3(1.0), clamp(u_flash, 0.0, 1.0)), baseColour.a);
}
