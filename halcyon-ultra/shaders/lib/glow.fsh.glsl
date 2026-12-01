// Things that give their own light: mob eyes and enchantment glint
uniform sampler2D texture;
varying vec2 texcoord;
varying vec4 glcolor;

/* DRAWBUFFERS:0 */
void main() {
    vec4 c = texture2D(texture, texcoord) * glcolor;
    gl_FragData[0] = vec4(c.rgb * GLOW, c.a);
#ifdef IS_EYES
    gl_FragData[1] = vec4(c.rgb * c.a, c.a);
#endif
}
