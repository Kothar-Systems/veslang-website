/* Builds a WebGL program out of its two shaders. */

const HAS_GRAPHICS_CHIP = Boolean(
    document.createElement("canvas").getContext("webgl", { failIfMajorPerformanceCaveat: true }),
);

const attachShader = (gl, program, kind, source) => {
    const shader = gl.createShader(kind);

    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    gl.attachShader(program, shader);
};

const buildProgram = (gl, vertexSource, fragmentSource) => {
    const program = gl.createProgram();

    attachShader(gl, program, gl.VERTEX_SHADER, vertexSource);
    attachShader(gl, program, gl.FRAGMENT_SHADER, fragmentSource);
    gl.linkProgram(program);

    return gl.getProgramParameter(program, gl.LINK_STATUS) ? program : null;
};
