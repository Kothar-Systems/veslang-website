(function () {
    function findGraphicsChip() {
        var canvas = document.createElement('canvas');
        return Boolean(canvas.getContext('webgl', { failIfMajorPerformanceCaveat : true }));
    };
    function attachShader(gl, program, kind, source) {
        var shader = gl.createShader(kind);
        gl.shaderSource(shader, source);
        gl.compileShader(shader);
        return gl.attachShader(program, shader);
    };
    /** Gives null when the browser can't build it. */
    function buildProgram(gl, vertexSource, fragmentSource) {
        var program = gl.createProgram();
        attachShader(gl, program, gl.VERTEX_SHADER, vertexSource);
        attachShader(gl, program, gl.FRAGMENT_SHADER, fragmentSource);
        gl.linkProgram(program);
        return gl.getProgramParameter(program, gl.LINK_STATUS) ? program : null;
    };
    var hasGraphicsChip = findGraphicsChip();
    window.buildProgram = buildProgram;
    return window.hasGraphicsChip = hasGraphicsChip;
})();
