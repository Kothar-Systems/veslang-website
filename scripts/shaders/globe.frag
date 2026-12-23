precision highp float;

varying vec2 at;

uniform sampler2D map;
uniform float turn;
uniform float pixel;
uniform float gamma;
uniform float gain;
uniform vec3 rimColour;
uniform vec3 glowColour;

const float PI = 3.14159265;
const float LEAN = 0.32;

void main() {
    vec2 point = at * 1.04;
    float far = length(point);
    float edge = 1.0 - smoothstep(1.0 - pixel, 1.0 + pixel, far);

    vec3 sun = normalize(vec3(-0.72, 0.34, 0.52));
    float height = sqrt(max(0.0, 1.0 - far * far));
    vec3 normal = vec3(point, height);

    float up = normal.y * cos(LEAN) + normal.z * sin(LEAN);
    vec3 spot = vec3(normal.x, up, normal.z * cos(LEAN) - normal.y * sin(LEAN));

    float across = atan(spot.x, spot.z) / (2.0 * PI) + turn;
    float down = 0.5 - asin(clamp(spot.y, -1.0, 1.0)) / PI;

    vec3 ground = pow(texture2D(map, vec2(across, down), -0.6).rgb, vec3(gamma));
    float light = smoothstep(-0.12, 0.9, dot(normal, sun));
    vec3 colour = ground * light * gain;

    float rim = pow(1.0 - height, 3.0) * max(0.0, dot(normal, sun) + 0.25);
    colour += rimColour * rim;

    colour = pow(colour, vec3(1.0 / 2.1));

    float glow = (1.0 - edge) * exp(-max(far - 1.0, 0.0) * 90.0)
        * max(0.0, dot(normalize(vec3(point, 0.15)), sun));
    vec3 air = glowColour * glow;

    gl_FragColor = vec4(colour * edge + air, max(edge, max(air.r, max(air.g, air.b))));
}
