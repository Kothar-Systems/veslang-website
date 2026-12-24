(function () {
    var canvas = document.getElementById('stars');
    var gl = canvas && canvas.getContext('webgl', { antialias : false });
    var program = null;
    var degree = Math.PI / 180;
    var degreesInASecond = 0.22;
    var startDegrees = 84;
    var leanDegrees = -20;
    var bytesOfAStar = 6;
    var bytesOfAFloat = 4;
    var floatsOfAStar = 8;
    var millisecondsOfAPicture = 66;
    var widePlanet = [[0.501, 0.434, 0.114, 0.227], [0.501, 0.421, 0.261, 0.152]];
    var tallPlanet = [[0.524, 0.408, 0.2, 0.148], [0.524, 0.396, 0.464, 0.106]];
    var saturn = document.querySelector('.sky');
    var narrow = matchMedia('(max-width: 800px)');
    var view = { count : 0,
                 width : 0,
                 height : 0
               };
    var lastPicture = { time : 0, scroll : -1 };
    function findUniform(name) {
        return gl.getUniformLocation(program, name);
    };
    function limitShare(share) {
        return Math.max(0, Math.min(1, share));
    };
    function mixColour(index) {
        var warmth = limitShare((index + 0.2) / 1.8);
        return [(198 + 57 * Math.min(1, warmth * 1.6)) / 255, (214 + 14 * (1 - 2 * Math.abs(warmth - 0.4))) / 255, (255 - 75 * Math.max(0, warmth - 0.25)) / 255];
    };
    function findPlace(right, up) {
        return [Math.cos(up) * Math.cos(right), Math.sin(up), Math.cos(up) * Math.sin(right)];
    };
    /** The size and the light of a star. */
    function findLook(magnitude) {
        return [Math.max(0.8, 3.4 - magnitude * 0.46), Math.max(0.3, Math.min(1, 1.2 - magnitude * 0.15))];
    };
    function readStar(bytes, start) {
        var right = (bytes.getUint16(start, true) / 65535) * 360 * degree;
        var up = (bytes.getInt16(start + 2, true) / 32767) * 90 * degree;
        var magnitude = bytes.getUint8(start + 4) / 30 - 2;
        var colourIndex = bytes.getUint8(start + 5) / 80 - 0.5;
        return findPlace(right, up).concat(findLook(magnitude), mixColour(colourIndex));
    };
    function readStars(buffer) {
        var bytes = new DataView(buffer);
        var stars = [];
        var _js1 = bytes.byteLength;
        for (var start = 0; start < _js1; start += bytesOfAStar) {
            stars.push(readStar(bytes, start));
        };
        return new Float32Array(stars.flat());
    };
    function joinAttribute(name, size, start) {
        var place = gl.getAttribLocation(program, name);
        gl.enableVertexAttribArray(place);
        return gl.vertexAttribPointer(place, size, gl.FLOAT, false, floatsOfAStar * bytesOfAFloat, start * bytesOfAFloat);
    };
    function uploadStars(stars) {
        view.count = stars.length / floatsOfAStar;
        gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
        gl.bufferData(gl.ARRAY_BUFFER, stars, gl.STATIC_DRAW);
        joinAttribute('place', 3, 0);
        joinAttribute('look', 2, 3);
        return joinAttribute('tint', 3, 5);
    };
    function fitCanvas() {
        var dots = Math.min(devicePixelRatio || 1, 2);
        var width = canvas.clientWidth;
        var height = canvas.clientHeight;
        view.width = width;
        view.height = height;
        canvas.width = Math.round(width * dots);
        canvas.height = Math.round(height * dots);
        gl.viewport(0, 0, canvas.width, canvas.height);
        gl.uniform2f(findUniform('span'), width, height);
        gl.uniform1f(findUniform('dots'), dots);
        return gl.uniform1f(findUniform('scale'), Math.max(width, height) * 0.62);
    };
    function placeOval(box, oval) {
        var left = oval[0];
        var top = oval[1];
        var width = oval[2];
        var height = oval[3];
        return [box.left + left * box.width, box.top + top * box.height, width * box.width, height * box.height];
    };
    /** Stars behind the planet stay dark, so the shader has to know where it is. */
    function placePlanet() {
        if (saturn) {
            var box = saturn.getBoundingClientRect();
            var ovals = narrow.matches ? tallPlanet : widePlanet;
            return ovals.flatMap(function (oval) {
                return placeOval(box, oval);
            });
        } else {
            return new Float32Array(8);
        };
    };
    function setAngle(name, angle) {
        return gl.uniform2f(findUniform(name), Math.cos(angle), Math.sin(angle));
    };
    function paintSky(seconds) {
        setAngle('turn', (startDegrees - seconds * degreesInASecond) * degree);
        setAngle('lean', (leanDegrees - (scrollY / view.height) * 1.4) * degree);
        gl.uniform4fv(findUniform('planet'), placePlanet());
        gl.clear(gl.COLOR_BUFFER_BIT);
        return gl.drawArrays(gl.POINTS, 0, view.count);
    };
    function isPictureDue(now) {
        var isCovered = document.body.classList.contains('covered');
        var isLate = now - lastPicture.time > millisecondsOfAPicture;
        var isMoved = scrollY !== lastPicture.scroll;
        return !isCovered && !isMotionHalted() && (isLate || isMoved);
    };
    function runSky(now) {
        if (isPictureDue(now)) {
            lastPicture.time = now;
            lastPicture.scroll = scrollY;
            paintSky(now / 1000);
        };
        return requestAnimationFrame(runSky);
    };
    function refitSky() {
        fitCanvas();
        return paintSky(performance.now() / 1000);
    };
    /** Gives false when the browser can't build the shaders. */
    function prepareSky() {
        program = buildProgram(gl, 'attribute vec3 place;\nattribute vec2 look;\nattribute vec3 tint;\n\nuniform vec2 turn;\nuniform vec2 lean;\nuniform vec2 span;\nuniform float scale;\nuniform float dots;\nuniform vec4 planet[2];\n\nvarying vec4 colour;\nvarying float soft;\n\nvoid main() {\n    float across = place.z * turn.x - place.x * turn.y;\n    float deep = place.x * turn.x + place.z * turn.y;\n    float tall = place.y * lean.x - deep * lean.y;\n    float away = deep * lean.x + place.y * lean.y;\n\n    vec2 at = span / 2.0 - vec2(across, tall) / max(away, 0.01) * scale;\n    bool hidden = away < 0.3;\n\n    for (int i = 0; i < 2; i++) {\n        vec2 far = (at - planet[i].xy) / max(planet[i].zw, vec2(0.001));\n        hidden = hidden || dot(far, far) < 1.0;\n    }\n\n    float size = look.x * dots;\n\n    gl_Position = hidden\n        ? vec4(2.0, 2.0, 2.0, 1.0)\n        : vec4(at.x / span.x * 2.0 - 1.0, 1.0 - at.y / span.y * 2.0, 0.0, 1.0);\n    gl_PointSize = size + 1.0;\n\n    colour = vec4(tint, look.y);\n    soft = 1.0 / (size + 1.0);\n}\n', 'precision mediump float;\n\nvarying vec4 colour;\nvarying float soft;\n\nvoid main() {\n    float far = length(gl_PointCoord - 0.5);\n    float light = colour.a * (1.0 - smoothstep(0.5 - soft, 0.5, far));\n\n    gl_FragColor = vec4(colour.rgb * light, light);\n}\n');
        if (program) {
            gl.useProgram(program);
            gl.enable(gl.BLEND);
            gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
        };
        return Boolean(program);
    };
    /** The graphics chip may have gone away while the stars were on their way. */
    function showStars(stars) {
        if (!gl.isContextLost()) {
            uploadStars(stars);
            refitSky();
            return canvas.classList.add('ready');
        };
    };
    function fetchStars() {
        return fetch(canvas.dataset.src).then(function (answer) {
            return answer.arrayBuffer();
        }).then(readStars);
    };
    function drawAgain() {
        return prepareSky() ? fetchStars().then(showStars) : null;
    };
    function startTurning() {
        window.addEventListener('resize', refitSky);
        return hasGraphicsChip && !isMotionReduced() ? requestAnimationFrame(runSky) : null;
    };
    function startSky() {
        followGraphicsChip(canvas, function () {
            return view.count = 0;
        }, drawAgain);
        return fetchStars().then(function (stars) {
            showStars(stars);
            return startTurning();
        });
    };
    return gl && prepareSky() ? startSky() : null;
})();
