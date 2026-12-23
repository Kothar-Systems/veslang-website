/* The 5,023 stars you can see without a telescope, from the Yale Bright Star Catalogue. */

(() => {
    const canvas = document.getElementById("stars");
    const gl = canvas && canvas.getContext("webgl", { antialias: false });

    if (!gl) {
        return;
    }

    const still = matchMedia("(prefers-reduced-motion: reduce)");
    const fast = { failIfMajorPerformanceCaveat: true };
    const hasChip = Boolean(document.createElement("canvas").getContext("webgl", fast));
    const DEGREE = Math.PI / 180;
    const TURN = 0.22 * DEGREE;
    const FLOATS = 8;
    let count = 0;
    let width = 0;
    let height = 0;
    let shift = 0;

    /* The sky turns about its pole. The camera leans 20 degrees and starts on Orion. */
    const VERTEX = `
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
        }`;

    const FRAGMENT = `
        precision mediump float;
        varying vec4 colour;
        varying float soft;

        void main() {
            float far = length(gl_PointCoord - 0.5);
            float light = colour.a * (1.0 - smoothstep(0.5 - soft, 0.5, far));
            gl_FragColor = vec4(colour.rgb * light, light);
        }`;

    const program = gl.createProgram();

    const compile = (kind, text) => {
        const shader = gl.createShader(kind);
        gl.shaderSource(shader, text);
        gl.compileShader(shader);
        gl.attachShader(program, shader);
    };

    compile(gl.VERTEX_SHADER, VERTEX);
    compile(gl.FRAGMENT_SHADER, FRAGMENT);
    gl.linkProgram(program);

    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
        return;
    }

    gl.useProgram(program);
    gl.enable(gl.BLEND);
    gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);

    const uniform = (name) => gl.getUniformLocation(program, name);
    const [turnAt, leanAt, spanAt] = ["turn", "lean", "span"].map(uniform);
    const [scaleAt, dotsAt, planetAt] = ["scale", "dots", "planet"].map(uniform);

    const mix = (index) => {
        const warm = Math.max(0, Math.min(1, (index + 0.2) / 1.8));
        const red = 198 + 57 * Math.min(1, warm * 1.6);
        const green = 214 + 14 * (1 - Math.abs(warm - 0.4) * 2);
        const blue = 255 - 75 * Math.max(0, warm - 0.25);

        return [red / 255, green / 255, blue / 255];
    };

    const read = (buffer) => {
        const view = new DataView(buffer);
        const stars = [];

        for (let at = 0; at < view.byteLength; at += 6) {
            const right = (view.getUint16(at, true) / 65535) * 360 * DEGREE;
            const up = (view.getInt16(at + 2, true) / 32767) * 90 * DEGREE;
            const magnitude = view.getUint8(at + 4) / 30 - 2;
            stars.push(
                Math.cos(up) * Math.cos(right),
                Math.sin(up),
                Math.cos(up) * Math.sin(right),
                Math.max(0.8, 3.4 - magnitude * 0.46),
                Math.max(0.3, Math.min(1, 1.2 - magnitude * 0.15)),
                ...mix(view.getUint8(at + 5) / 80 - 0.5),
            );
        }

        return new Float32Array(stars);
    };

    const upload = (stars) => {
        const bytes = stars.BYTES_PER_ELEMENT;
        count = stars.length / FLOATS;
        gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
        gl.bufferData(gl.ARRAY_BUFFER, stars, gl.STATIC_DRAW);

        for (const [name, size, start] of [["place", 3, 0], ["look", 2, 3], ["tint", 3, 5]]) {
            const at = gl.getAttribLocation(program, name);
            gl.enableVertexAttribArray(at);
            gl.vertexAttribPointer(at, size, gl.FLOAT, false, FLOATS * bytes, start * bytes);
        }
    };

    const fit = () => {
        const dots = Math.min(devicePixelRatio || 1, 2);
        width = canvas.clientWidth;
        height = canvas.clientHeight;
        canvas.width = Math.round(width * dots);
        canvas.height = Math.round(height * dots);
        gl.viewport(0, 0, canvas.width, canvas.height);
        gl.uniform2f(spanAt, width, height);
        gl.uniform1f(dotsAt, dots);
        gl.uniform1f(scaleAt, Math.max(width, height) * 0.62);
    };

    /* Where Saturn and its rings sit in the wide and the tall picture, as shares of its size. */
    const sky = document.querySelector(".sky");
    const narrow = matchMedia("(max-width: 800px)");
    const WIDE = [[0.501, 0.434, 0.114, 0.227], [0.501, 0.421, 0.261, 0.152]];
    const TALL = [[0.524, 0.408, 0.2, 0.148], [0.524, 0.396, 0.464, 0.106]];

    const place = (box) =>
        (narrow.matches ? TALL : WIDE).flatMap(([left, top, wide, tall]) => [
            box.left + left * box.width,
            box.top + top * box.height,
            wide * box.width,
            tall * box.height,
        ]);

    const paint = (seconds) => {
        const turn = 84 * DEGREE - seconds * TURN;
        const lean = -20 * DEGREE + shift;
        gl.uniform2f(turnAt, Math.cos(turn), Math.sin(turn));
        gl.uniform2f(leanAt, Math.cos(lean), Math.sin(lean));
        gl.uniform4fv(planetAt, sky ? place(sky.getBoundingClientRect()) : new Float32Array(8));
        gl.clear(gl.COLOR_BUFFER_BIT);
        gl.drawArrays(gl.POINTS, 0, count);
    };

    const halted = () => document.documentElement.classList.contains("halted");
    let last = 0;
    let before = -1;

    /* The sky moves 3 pixels a second, so 15 pictures a second are enough while nobody scrolls. */
    const tick = (now) => {
        const isDue = now - last > 66 || scrollY !== before;

        if (isDue && !document.body.classList.contains("covered") && !halted()) {
            last = now;
            before = scrollY;
            shift = -(scrollY / height) * 1.4 * DEGREE;
            paint(now / 1000);
        }

        requestAnimationFrame(tick);
    };

    addEventListener("resize", () => {
        fit();
        paint(performance.now() / 1000);
    });

    fetch(canvas.dataset.src)
        .then((answer) => answer.arrayBuffer())
        .then((buffer) => {
            upload(read(buffer));
            fit();
            paint(0);
            canvas.classList.add("ready");

            if (hasChip && !still.matches) {
                requestAnimationFrame(tick);
            }
        });
})();
