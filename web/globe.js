/* Mars and the Moon turning, from the maps their probes made. */

const GLOBES = {
    mars: {
        start: 0.28, gamma: 1.9, gain: 2.3, rim: [0.34, 0.23, 0.165], glow: [0.26, 0.196, 0.158],
    },
    moon: { start: 0.02, gamma: 2.0, gain: 1.5, rim: [0, 0, 0], glow: [0, 0, 0] },
};

const fast = { failIfMajorPerformanceCaveat: true };
const hasChip = Boolean(document.createElement("canvas").getContext("webgl", fast));

const showGlobe = (canvas) => {
    const look = GLOBES[canvas.id];
    const gl = canvas.getContext("webgl", { antialias: true, premultipliedAlpha: true });

    if (!gl) {
        return;
    }

    const still = matchMedia("(prefers-reduced-motion: reduce)");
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
            vec2 p = at * 1.04;
            float far = length(p);
            float edge = 1.0 - smoothstep(1.0 - pixel, 1.0 + pixel, far);
            vec3 sun = normalize(vec3(-0.72, 0.34, 0.52));
            float z = sqrt(max(0.0, 1.0 - far * far));
            vec3 n = vec3(p, z);
            float up = n.y * cos(LEAN) + n.z * sin(LEAN);
            vec3 q = vec3(n.x, up, n.z * cos(LEAN) - n.y * sin(LEAN));
            float u = atan(q.x, q.z) / (2.0 * PI) + turn;
            float v = 0.5 - asin(clamp(q.y, -1.0, 1.0)) / PI;
            vec3 ground = pow(texture2D(map, vec2(u, v), -0.6).rgb, vec3(gamma));
            float light = smoothstep(-0.12, 0.9, dot(n, sun));
            vec3 colour = ground * light * gain;
            float rim = pow(1.0 - z, 3.0) * max(0.0, dot(n, sun) + 0.25);
            colour += rimColour * rim;
            colour = pow(colour, vec3(1.0 / 2.1));
            float glow = (1.0 - edge) * exp(-max(far - 1.0, 0.0) * 90.0)
                * max(0.0, dot(normalize(vec3(p, 0.15)), sun));
            vec3 air = glowColour * glow;
            gl_FragColor = vec4(colour * edge + air, max(edge, max(air.r, max(air.g, air.b))));
        }`;

    const compile = (kind, text) => {
        const shader = gl.createShader(kind);
        gl.shaderSource(shader, text);
        gl.compileShader(shader);
        gl.attachShader(program, shader);
    };

    const program = gl.createProgram();
    compile(gl.VERTEX_SHADER, VERTEX);
    compile(gl.FRAGMENT_SHADER, FRAGMENT);
    gl.linkProgram(program);

    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
        return;
    }

    gl.useProgram(program);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0);
    gl.bindAttribLocation(program, 0, "corner");
    gl.vertexAttribPointer(gl.getAttribLocation(program, "corner"), 2, gl.FLOAT, false, 0, 0);

    const turn = gl.getUniformLocation(program, "turn");
    const pixel = gl.getUniformLocation(program, "pixel");
    gl.uniform1f(gl.getUniformLocation(program, "gamma"), look.gamma);
    gl.uniform1f(gl.getUniformLocation(program, "gain"), look.gain);
    gl.uniform3fv(gl.getUniformLocation(program, "rimColour"), look.rim);
    gl.uniform3fv(gl.getUniformLocation(program, "glowColour"), look.glow);

    let near = false;
    let ready = false;
    let running = false;

    const fit = () => {
        const side = Math.round(canvas.clientWidth * Math.min(devicePixelRatio || 1, 2));
        canvas.width = side;
        canvas.height = side;
        gl.viewport(0, 0, side, side);
        gl.uniform1f(pixel, 2.5 / side);
    };

    const paint = (seconds) => {
        gl.uniform1f(turn, look.start + seconds / 170);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
    };

    const tick = (now) => {
        running = near && ready;

        if (running) {
            if (!document.documentElement.classList.contains("halted")) {
                paint(now / 1000);
            }

            requestAnimationFrame(tick);
        }
    };

    /* The picture is unpacked away from the page, so scrolling stays smooth. */
    const load = async () => {
        const isBig = canvas.clientWidth * (devicePixelRatio || 1) > 900;
        const answer = await fetch(isBig ? canvas.dataset.big : canvas.dataset.small);
        const picture = await createImageBitmap(await answer.blob());
        gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
        gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB, gl.RGB, gl.UNSIGNED_BYTE, picture);
        gl.generateMipmap(gl.TEXTURE_2D);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
        gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
        picture.close();
        ready = true;
        fit();
        paint(0);
        canvas.classList.add("ready");

        if (hasChip && !still.matches) {
            requestAnimationFrame(tick);
        }
    };

    new IntersectionObserver((seen) => {
        near = seen[0].isIntersecting;

        if (near && !ready && !canvas.dataset.asked) {
            canvas.dataset.asked = "yes";
            load();
        } else if (near && ready && !running && hasChip && !still.matches) {
            requestAnimationFrame(tick);
        }
    }, { rootMargin: "60%" }).observe(canvas);

    addEventListener("resize", () => {
        if (ready) {
            fit();
            paint(performance.now() / 1000);
        }
    });
};

document.querySelectorAll(".globe canvas").forEach(showGlobe);
