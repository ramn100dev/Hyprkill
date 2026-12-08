#version 300 es
// Parpadeo de Super+W: velo blanco translúcido sobre toda la pantalla (barra incluida).
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

const float OPACIDAD = 0.7; // 0 = invisible, 1 = blanco sólido

void main() {
    vec4 c = texture(tex, v_texcoord);
    fragColor = vec4(mix(c.rgb, vec3(1.0), OPACIDAD), c.a);
}
