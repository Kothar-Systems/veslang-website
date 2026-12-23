attribute vec2 corner;
varying vec2 at;

void main() {
    at = corner;
    gl_Position = vec4(corner, 0.0, 1.0);
}
