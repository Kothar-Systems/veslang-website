/* The 5,023 stars you can see without a telescope, from the Yale Bright Star Catalogue. */

(() => {
    const canvas = document.getElementById("stars");
    const gl = canvas && canvas.getContext("webgl", { antialias: false });

    if (!gl) {
        return;
    }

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

    const program = buildProgram(gl, VERTEX, FRAGMENT);

    if (!program) {
        return;
    }

    const DEGREE = Math.PI / 180;
    const DEGREES_IN_A_SECOND = 0.22;
    const START_DEGREES = 84;
    const LEAN_DEGREES = -20;
    const BYTES_OF_A_STAR = 6;
    const FLOATS_OF_A_STAR = 8;

    /* At 3 pixels a second, 15 pictures a second look smooth. */
    const MILLISECONDS_OF_A_PICTURE = 66;

    /* The middle and the half axes of the planet and its rings, as shares of the picture. */
    const WIDE_PLANET = [[0.501, 0.434, 0.114, 0.227], [0.501, 0.421, 0.261, 0.152]];
    const TALL_PLANET = [[0.524, 0.408, 0.2, 0.148], [0.524, 0.396, 0.464, 0.106]];

    const findUniform = (name) => gl.getUniformLocation(program, name);

    const uniforms = {
        turn: findUniform("turn"),
        lean: findUniform("lean"),
        span: findUniform("span"),
        scale: findUniform("scale"),
        dots: findUniform("dots"),
        planet: findUniform("planet"),
    };

    const saturn = document.querySelector(".sky");
    const narrow = matchMedia("(max-width: 800px)");
    const view = { count: 0, width: 0, height: 0 };
    const last = { time: 0, scroll: -1 };

    const mixColour = (index) => {
        const warmth = Math.max(0, Math.min(1, (index + 0.2) / 1.8));

        const red = 198 + 57 * Math.min(1, warmth * 1.6);
        const green = 214 + 14 * (1 - Math.abs(warmth - 0.4) * 2);
        const blue = 255 - 75 * Math.max(0, warmth - 0.25);

        return [red / 255, green / 255, blue / 255];
    };

    const readStar = (bytes, start) => {
        const right = (bytes.getUint16(start, true) / 65535) * 360 * DEGREE;
        const up = (bytes.getInt16(start + 2, true) / 32767) * 90 * DEGREE;
        const magnitude = bytes.getUint8(start + 4) / 30 - 2;
        const colourIndex = bytes.getUint8(start + 5) / 80 - 0.5;

        const place = [
            Math.cos(up) * Math.cos(right),
            Math.sin(up),
            Math.cos(up) * Math.sin(right),
        ];

        const size = Math.max(0.8, 3.4 - magnitude * 0.46);
        const light = Math.max(0.3, Math.min(1, 1.2 - magnitude * 0.15));

        return [...place, size, light, ...mixColour(colourIndex)];
    };

    const readStars = (buffer) => {
        const bytes = new DataView(buffer);
        const stars = [];

        for (let start = 0; start < bytes.byteLength; start += BYTES_OF_A_STAR) {
            stars.push(...readStar(bytes, start));
        }

        return new Float32Array(stars);
    };

    const joinAttribute = (name, size, start) => {
        const place = gl.getAttribLocation(program, name);
        const bytes = Float32Array.BYTES_PER_ELEMENT;

        gl.enableVertexAttribArray(place);
        gl.vertexAttribPointer(
            place, size, gl.FLOAT, false, FLOATS_OF_A_STAR * bytes, start * bytes,
        );
    };

    const uploadStars = (stars) => {
        view.count = stars.length / FLOATS_OF_A_STAR;

        gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
        gl.bufferData(gl.ARRAY_BUFFER, stars, gl.STATIC_DRAW);

        joinAttribute("place", 3, 0);
        joinAttribute("look", 2, 3);
        joinAttribute("tint", 3, 5);
    };

    const fitCanvas = () => {
        const dots = Math.min(devicePixelRatio || 1, 2);

        view.width = canvas.clientWidth;
        view.height = canvas.clientHeight;

        canvas.width = Math.round(view.width * dots);
        canvas.height = Math.round(view.height * dots);

        gl.viewport(0, 0, canvas.width, canvas.height);
        gl.uniform2f(uniforms.span, view.width, view.height);
        gl.uniform1f(uniforms.dots, dots);
        gl.uniform1f(uniforms.scale, Math.max(view.width, view.height) * 0.62);
    };

    const placePlanet = () => {
        if (!saturn) {
            return new Float32Array(8);
        }

        const box = saturn.getBoundingClientRect();
        const planet = narrow.matches ? TALL_PLANET : WIDE_PLANET;

        return planet.flatMap(([left, top, width, height]) => [
            box.left + left * box.width,
            box.top + top * box.height,
            width * box.width,
            height * box.height,
        ]);
    };

    const paintSky = (seconds) => {
        const turn = (START_DEGREES - seconds * DEGREES_IN_A_SECOND) * DEGREE;
        const lean = (LEAN_DEGREES - (scrollY / view.height) * 1.4) * DEGREE;

        gl.uniform2f(uniforms.turn, Math.cos(turn), Math.sin(turn));
        gl.uniform2f(uniforms.lean, Math.cos(lean), Math.sin(lean));
        gl.uniform4fv(uniforms.planet, placePlanet());

        gl.clear(gl.COLOR_BUFFER_BIT);
        gl.drawArrays(gl.POINTS, 0, view.count);
    };

    const isPictureDue = (now) => {
        const isCovered = document.body.classList.contains("covered");
        const isLate = now - last.time > MILLISECONDS_OF_A_PICTURE;

        return !isCovered && !isMotionHalted() && (isLate || scrollY !== last.scroll);
    };

    const runSky = (now) => {
        if (isPictureDue(now)) {
            last.time = now;
            last.scroll = scrollY;

            paintSky(now / 1000);
        }

        requestAnimationFrame(runSky);
    };

    const startSky = (buffer) => {
        uploadStars(readStars(buffer));
        fitCanvas();
        paintSky(0);

        canvas.classList.add("ready");

        if (HAS_GRAPHICS_CHIP && !isMotionReduced()) {
            requestAnimationFrame(runSky);
        }
    };

    gl.useProgram(program);
    gl.enable(gl.BLEND);
    gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);

    addEventListener("resize", () => {
        fitCanvas();
        paintSky(performance.now() / 1000);
    });

    fetch(canvas.dataset.src)
        .then((answer) => answer.arrayBuffer())
        .then(startSky);
})();
