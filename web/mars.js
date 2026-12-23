/* Mars turning, from NASA's Viking colour map. */

(() => {
    const canvas = document.getElementById("mars");
    const gl = canvas && canvas.getContext("webgl", { antialias: true, premultipliedAlpha: true });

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
            float u = fract(atan(q.x, q.z) / (2.0 * PI) + turn);
            float v = 0.5 - asin(clamp(q.y, -1.0, 1.0)) / PI;
            vec3 ground = pow(texture2D(map, vec2(u, v), -0.6).rgb, vec3(1.9));
            float light = smoothstep(-0.12, 0.9, dot(n, sun));
            vec3 colour = ground * light * 2.3;
            float rim = pow(1.0 - z, 3.0) * max(0.0, dot(n, sun) + 0.25);
            colour += vec3(0.62, 0.42, 0.3) * rim * 0.55;
            colour = pow(colour, vec3(1.0 / 2.1));
            float glow = (1.0 - edge) * exp(-max(far - 1.0, 0.0) * 90.0)
                * max(0.0, dot(normalize(vec3(p, 0.15)), sun)) * 0.35;
            gl_FragColor = vec4(colour * edge + vec3(0.75, 0.56, 0.45) * glow, max(edge, glow));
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
        gl.uniform1f(turn, 0.28 + seconds / 170);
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

    const load = () => {
        const picture = new Image();
        picture.onload = () => {
            gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
            gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB, gl.RGB, gl.UNSIGNED_BYTE, picture);
            gl.generateMipmap(gl.TEXTURE_2D);
            gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT);
            gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
            gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
            ready = true;
            fit();
            paint(0);
            canvas.classList.add("ready");

            if (!still.matches) {
                requestAnimationFrame(tick);
            }
        };
        const big = canvas.clientWidth * (devicePixelRatio || 1) > 900;
        picture.src = big ? canvas.dataset.big : canvas.dataset.small;
    };

    new IntersectionObserver((seen) => {
        near = seen[0].isIntersecting;

        if (near && !ready && !canvas.dataset.asked) {
            canvas.dataset.asked = "yes";
            load();
        } else if (near && ready && !running && !still.matches) {
            requestAnimationFrame(tick);
        }
    }, { rootMargin: "60%" }).observe(canvas);

    addEventListener("resize", () => {
        if (ready) {
            fit();
            paint(performance.now() / 1000);
        }
    });
})();
