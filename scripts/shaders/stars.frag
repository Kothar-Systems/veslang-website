precision mediump float;

varying vec4 colour;
varying float soft;

void main() {
    float far = length(gl_PointCoord - 0.5);
    float light = colour.a * (1.0 - smoothstep(0.5 - soft, 0.5, far));

    gl_FragColor = vec4(colour.rgb * light, light);
}
