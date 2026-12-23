attribute vec3 place;
attribute vec2 look;
attribute vec3 tint;

uniform vec2 turn;
uniform vec2 lean;
uniform vec2 span;
uniform float scale;
uniform float dots;
uniform vec4 planet[2];

varying vec4 colour;
varying float soft;

void main() {
    float across = place.z * turn.x - place.x * turn.y;
    float deep = place.x * turn.x + place.z * turn.y;
    float tall = place.y * lean.x - deep * lean.y;
    float away = deep * lean.x + place.y * lean.y;

    vec2 at = span / 2.0 - vec2(across, tall) / max(away, 0.01) * scale;
    bool hidden = away < 0.3;

    for (int i = 0; i < 2; i++) {
        vec2 far = (at - planet[i].xy) / max(planet[i].zw, vec2(0.001));
        hidden = hidden || dot(far, far) < 1.0;
    }

    float size = look.x * dots;

    gl_Position = hidden
        ? vec4(2.0, 2.0, 2.0, 1.0)
        : vec4(at.x / span.x * 2.0 - 1.0, 1.0 - at.y / span.y * 2.0, 0.0, 1.0);
    gl_PointSize = size + 1.0;

    colour = vec4(tint, look.y);
    soft = 1.0 / (size + 1.0);
}
