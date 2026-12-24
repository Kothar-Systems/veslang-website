(function () {
    var globes = { mars : { start : 0.28,
                            gamma : 1.9,
                            gain : 2.3,
                            rim : [0.34, 0.23, 0.165],
                            glow : [0.26, 0.196, 0.158]
                          }, moon : { start : 0.02,
                                      gamma : 2,
                                      gain : 1.5,
                                      rim : [0, 0, 0],
                                      glow : [0, 0, 0]
                                    } };
    var secondsOfATurn = 170;
    var widestSmallMap = 900;
    var corners = new Float32Array([-1, -1, 3, -1, -1, 3]);
    function findUniform(globe, name) {
        return globe.gl.getUniformLocation(globe.program, name);
    };
    function setLook(globe) {
        var gl1 = globe.gl;
        var look2 = globe.look;
        gl1.uniform1f(findUniform(globe, 'gamma'), look2.gamma);
        gl1.uniform1f(findUniform(globe, 'gain'), look2.gain);
        gl1.uniform3fv(findUniform(globe, 'rimColour'), look2.rim);
        return gl1.uniform3fv(findUniform(globe, 'glowColour'), look2.glow);
    };
    function uploadCorners(globe) {
        var gl3 = globe.gl;
        var corner = gl3.getAttribLocation(globe.program, 'corner');
        gl3.bindBuffer(gl3.ARRAY_BUFFER, gl3.createBuffer());
        gl3.bufferData(gl3.ARRAY_BUFFER, corners, gl3.STATIC_DRAW);
        gl3.enableVertexAttribArray(corner);
        return gl3.vertexAttribPointer(corner, 2, gl3.FLOAT, false, 0, 0);
    };
    function setMapRule(gl, rule, value) {
        return gl.texParameteri(gl.TEXTURE_2D, rule, value);
    };
    function uploadMap(gl, picture) {
        gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
        gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB, gl.RGB, gl.UNSIGNED_BYTE, picture);
        gl.generateMipmap(gl.TEXTURE_2D);
        setMapRule(gl, gl.TEXTURE_WRAP_S, gl.REPEAT);
        setMapRule(gl, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
        return setMapRule(gl, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
    };
    function pickMap(canvas) {
        return canvas.clientWidth * (devicePixelRatio || 1) > widestSmallMap ? canvas.dataset.big : canvas.dataset.small;
    };
    function fetchMap(canvas) {
        return fetch(pickMap(canvas)).then(function (answer) {
            return answer.blob();
        }).then(function (bytes) {
            return createImageBitmap(bytes);
        });
    };
    function fitCanvas(globe) {
        var canvas4 = globe.canvas;
        var side = Math.round(canvas4.clientWidth * Math.min(devicePixelRatio || 1, 2));
        canvas4.width = side;
        canvas4.height = side;
        globe.gl.viewport(0, 0, side, side);
        return globe.gl.uniform1f(findUniform(globe, 'pixel'), 2.5 / side);
    };
    function paintGlobe(globe) {
        var gl5 = globe.gl;
        var turn = globe.look.start + globe.turnedSeconds / secondsOfATurn;
        gl5.uniform1f(findUniform(globe, 'turn'), turn);
        return gl5.drawArrays(gl5.TRIANGLES, 0, 3);
    };
    function isWanted(globe) {
        return globe.isNear && globe.isReady;
    };
    function turnGlobe(globe, passedMilliseconds) {
        globe.turnedSeconds += passedMilliseconds / 1000;
        return paintGlobe(globe);
    };
    function runGlobe(globe, earlier, now) {
        globe.isRunning = isWanted(globe);
        if (globe.isRunning) {
            if (!isMotionHalted()) {
                turnGlobe(globe, now - earlier);
            };
            return requestAnimationFrame(function (later) {
                return runGlobe(globe, now, later);
            });
        };
    };
    function startTurning(globe) {
        if (isWanted(globe) && !globe.isRunning && hasGraphicsChip && !isMotionReduced()) {
            globe.isRunning = true;
            return requestAnimationFrame(function (now) {
                return runGlobe(globe, now, now);
            });
        };
    };
    /** The chip may have gone away while the map was on its way. */
    function showMap(globe, picture) {
        if (!globe.gl.isContextLost()) {
            uploadMap(globe.gl, picture);
            globe.isReady = true;
            fitCanvas(globe);
            paintGlobe(globe);
            globe.canvas.classList.add('ready');
            startTurning(globe);
        };
        return picture.close();
    };
    function loadMap(globe) {
        globe.isAsked = true;
        return fetchMap(globe.canvas).then(function (picture) {
            return showMap(globe, picture);
        });
    };
    function noteNear(globe, isNear) {
        globe.isNear = isNear;
        return isNear && !globe.isAsked ? loadMap(globe) : startTurning(globe);
    };
    function refitGlobe(globe) {
        if (globe.isReady) {
            fitCanvas(globe);
            return paintGlobe(globe);
        };
    };
    function makeGlobe(canvas, gl) {
        return { canvas : canvas,
                 gl : gl,
                 program : null,
                 look : globes[canvas.id],
                 turnedSeconds : 0,
                 isNear : false,
                 isAsked : false,
                 isReady : false,
                 isRunning : false
               };
    };
    /** Gives false when the browser can't build the shaders. */
    function prepareGlobe(globe) {
        var program = buildProgram(globe.gl, 'attribute vec2 corner;\nvarying vec2 at;\n\nvoid main() {\n    at = corner;\n    gl_Position = vec4(corner, 0.0, 1.0);\n}\n', 'precision highp float;\n\nvarying vec2 at;\n\nuniform sampler2D map;\nuniform float turn;\nuniform float pixel;\nuniform float gamma;\nuniform float gain;\nuniform vec3 rimColour;\nuniform vec3 glowColour;\n\nconst float PI = 3.14159265;\nconst float LEAN = 0.32;\n\nvoid main() {\n    vec2 point = at * 1.04;\n    float far = length(point);\n    float edge = 1.0 - smoothstep(1.0 - pixel, 1.0 + pixel, far);\n\n    vec3 sun = normalize(vec3(-0.72, 0.34, 0.52));\n    float height = sqrt(max(0.0, 1.0 - far * far));\n    vec3 normal = vec3(point, height);\n\n    float up = normal.y * cos(LEAN) + normal.z * sin(LEAN);\n    vec3 spot = vec3(normal.x, up, normal.z * cos(LEAN) - normal.y * sin(LEAN));\n\n    float across = atan(spot.x, spot.z) / (2.0 * PI) + turn;\n    float down = 0.5 - asin(clamp(spot.y, -1.0, 1.0)) / PI;\n\n    vec3 ground = pow(texture2D(map, vec2(across, down), -0.6).rgb, vec3(gamma));\n    float light = smoothstep(-0.12, 0.9, dot(normal, sun));\n    vec3 colour = ground * light * gain;\n\n    float rim = pow(1.0 - height, 3.0) * max(0.0, dot(normal, sun) + 0.25);\n    colour += rimColour * rim;\n\n    colour = pow(colour, vec3(1.0 / 2.1));\n\n    float glow = (1.0 - edge) * exp(-max(far - 1.0, 0.0) * 90.0)\n        * max(0.0, dot(normalize(vec3(point, 0.15)), sun));\n    vec3 air = glowColour * glow;\n\n    gl_FragColor = vec4(colour * edge + air, max(edge, max(air.r, max(air.g, air.b))));\n}\n');
        if (program) {
            globe.program = program;
            globe.gl.useProgram(program);
            uploadCorners(globe);
            setLook(globe);
        };
        return Boolean(program);
    };
    /** The globe turns on from the still picture, which stands there until it is drawn again. */
    function forgetMap(globe) {
        globe.isReady = false;
        globe.isAsked = false;
        return globe.turnedSeconds = 0;
    };
    function drawAgain(globe) {
        return prepareGlobe(globe) ? noteNear(globe, globe.isNear) : null;
    };
    function followGlobe(globe) {
        var watcher = new IntersectionObserver(function (entries) {
            return entries.forEach(function (entry) {
                return noteNear(globe, entry.isIntersecting);
            });
        }, { rootMargin : '60%' });
        watcher.observe(globe.canvas);
        followGraphicsChip(globe.canvas, function () {
            return forgetMap(globe);
        }, function () {
            return drawAgain(globe);
        });
        return window.addEventListener('resize', function () {
            return refitGlobe(globe);
        });
    };
    /** A browser without WebGL keeps the still picture. */
    function startGlobe(canvas) {
        var gl = canvas.getContext('webgl', { antialias : true, premultipliedAlpha : true });
        var globe = makeGlobe(canvas, gl);
        return gl && prepareGlobe(globe) ? followGlobe(globe) : null;
    };
    return Array.from(document.querySelectorAll('.globe canvas')).forEach(function (canvas) {
        return startGlobe(canvas);
    });
})();
