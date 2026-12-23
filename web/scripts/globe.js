/* Mars and the Moon turning, from the maps their probes made. */

(() => {
    const GLOBES = {
        mars: {
            start: 0.28,
            gamma: 1.9,
            gain: 2.3,
            rim: [0.34, 0.23, 0.165],
            glow: [0.26, 0.196, 0.158],
        },
        moon: {
            start: 0.02,
            gamma: 2.0,
            gain: 1.5,
            rim: [0, 0, 0],
            glow: [0, 0, 0],
        },
    };

    const SECONDS_OF_A_TURN = 170;
    const WIDEST_SMALL_MAP = 900;

    const VERTEX = `
        attribute vec2 corner;
        varying vec2 at;

        void main() {
            at = corner;
            gl_Position = vec4(corner, 0.0, 1.0);
        }`;

    const FRAGMENT = `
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
        }`;

    /* One triangle that is larger than the canvas covers all of it. */
    const CORNERS = new Float32Array([-1, -1, 3, -1, -1, 3]);

    const setLook = (gl, program, look) => {
        const findUniform = (name) => gl.getUniformLocation(program, name);

        gl.uniform1f(findUniform("gamma"), look.gamma);
        gl.uniform1f(findUniform("gain"), look.gain);
        gl.uniform3fv(findUniform("rimColour"), look.rim);
        gl.uniform3fv(findUniform("glowColour"), look.glow);
    };

    const uploadCorners = (gl, program) => {
        const corner = gl.getAttribLocation(program, "corner");

        gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
        gl.bufferData(gl.ARRAY_BUFFER, CORNERS, gl.STATIC_DRAW);

        gl.enableVertexAttribArray(corner);
        gl.vertexAttribPointer(corner, 2, gl.FLOAT, false, 0, 0);
    };

    const uploadMap = (gl, picture) => {
        gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
        gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB, gl.RGB, gl.UNSIGNED_BYTE, picture);
        gl.generateMipmap(gl.TEXTURE_2D);

        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
    };

    const fetchMap = async (canvas) => {
        const dots = canvas.clientWidth * (devicePixelRatio || 1);
        const { big, small } = canvas.dataset;
        const answer = await fetch(dots > WIDEST_SMALL_MAP ? big : small);

        return createImageBitmap(await answer.blob());
    };

    const showGlobe = (canvas) => {
        const gl = canvas.getContext("webgl", { antialias: true, premultipliedAlpha: true });
        const program = gl && buildProgram(gl, VERTEX, FRAGMENT);

        if (!program) {
            return;
        }

        const look = GLOBES[canvas.id];
        const turn = gl.getUniformLocation(program, "turn");
        const pixel = gl.getUniformLocation(program, "pixel");
        const state = { isNear: false, isAsked: false, isReady: false, isRunning: false };

        const fitCanvas = () => {
            const side = Math.round(canvas.clientWidth * Math.min(devicePixelRatio || 1, 2));

            canvas.width = side;
            canvas.height = side;

            gl.viewport(0, 0, side, side);
            gl.uniform1f(pixel, 2.5 / side);
        };

        const paintGlobe = (seconds) => {
            gl.uniform1f(turn, look.start + seconds / SECONDS_OF_A_TURN);
            gl.drawArrays(gl.TRIANGLES, 0, 3);
        };

        const turnGlobe = (now) => {
            state.isRunning = state.isNear && state.isReady;

            if (!state.isRunning) {
                return;
            }

            if (!isMotionHalted()) {
                paintGlobe(now / 1000);
            }

            requestAnimationFrame(turnGlobe);
        };

        const startTurning = () => {
            if (HAS_GRAPHICS_CHIP && !isMotionReduced()) {
                requestAnimationFrame(turnGlobe);
            }
        };

        const loadGlobe = async () => {
            const picture = await fetchMap(canvas);

            uploadMap(gl, picture);
            picture.close();
            state.isReady = true;

            fitCanvas();
            paintGlobe(0);
            canvas.classList.add("ready");

            startTurning();
        };

        const watchGlobe = ([seen]) => {
            state.isNear = seen.isIntersecting;

            if (state.isNear && !state.isAsked) {
                state.isAsked = true;
                loadGlobe();
            } else if (state.isNear && state.isReady && !state.isRunning) {
                startTurning();
            }
        };

        gl.useProgram(program);
        uploadCorners(gl, program);
        setLook(gl, program, look);

        new IntersectionObserver(watchGlobe, { rootMargin: "60%" }).observe(canvas);

        addEventListener("resize", () => {
            if (state.isReady) {
                fitCanvas();
                paintGlobe(performance.now() / 1000);
            }
        });
    };

    document.querySelectorAll(".globe canvas").forEach(showGlobe);
})();
