(function () {
  var host = document.querySelector(".sky");
  if (!host) {
    return;
  }
  var canvas = document.createElement("canvas");
  var gl = canvas.getContext("webgl", { alpha: false, antialias: false });
  if (!gl) {
    return;
  }
  var HALFTONE = [
    24, 10, 12, 26, 35, 47, 49, 37, 8, 0, 2, 14, 45, 59, 61, 51,
    22, 6, 4, 16, 43, 57, 63, 53, 30, 20, 18, 28, 33, 41, 55, 39,
    34, 46, 48, 36, 25, 11, 13, 27, 44, 58, 60, 50, 9, 1, 3, 15,
    42, 56, 62, 52, 23, 7, 5, 17, 32, 40, 54, 38, 31, 21, 19, 29
  ];
  var VERT = "attribute vec2 position; void main() { gl_Position = vec4(position, 0.0, 1.0); }";
  var FRAG = `precision highp float;
uniform sampler2D map;
uniform vec2 res;
uniform float time;
uniform float density;

float hash(vec3 p) {
  p = fract(p * 0.3183099 + 0.1);
  p *= 17.0;
  return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
  vec3 i = floor(x);
  vec3 f = fract(x);
  f = f * f * (3.0 - 2.0 * f);
  float a = mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x);
  float b = mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x);
  float c = mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x);
  float d = mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x);
  return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

float fbm(vec3 p) {
  float sum = 0.0;
  float gain = 0.5;
  for (int i = 0; i < 6; i++) {
    sum += gain * noise(p);
    p = p * 2.03 + vec3(1.7, 9.2, 3.1);
    gain *= 0.5;
  }
  return sum;
}

vec3 planet(vec2 q, vec3 light) {
  float z = sqrt(1.0 - dot(q, q));
  vec3 n = vec3(q, z);
  float turn = time * 0.012 + 0.6;
  float tilt = 0.44;
  vec3 t = vec3(n.x, n.y * cos(tilt) - n.z * sin(tilt), n.y * sin(tilt) + n.z * cos(tilt));
  vec3 s = vec3(t.x * cos(turn) + t.z * sin(turn), t.y, t.z * cos(turn) - t.x * sin(turn));
  float land = fbm(s * 2.4 + 4.0) + 0.3 * (fbm(s * 7.0 + 1.0) - 0.5);
  float fine = fbm(s * 18.0);
  float dark = smoothstep(0.44, 0.6, land);
  vec3 dust = vec3(0.8, 0.52, 0.36);
  vec3 rock = vec3(0.34, 0.22, 0.18);
  vec3 ground = mix(dust, rock, dark) * (0.6 + 0.8 * fine);
  float cap = smoothstep(0.86, 0.92, abs(s.y) + 0.1 * (fine - 0.5));
  ground = mix(ground, vec3(0.95, 0.93, 0.9), cap);
  float lit = max(dot(n, light), 0.0);
  return ground * pow(lit, 0.85) * 1.3 * mix(0.65, 1.0, z);
}

vec3 scene(vec2 uv, vec2 cell) {
  float aspect = res.x / res.y;
  vec2 p = vec2((uv.x - 0.5) * aspect, uv.y - 0.5);
  vec2 centre = vec2(0.24 * aspect, 0.1);
  float radius = 0.52;
  vec2 q = (p - centre) / radius;
  float far = dot(q, q);
  vec3 light = normalize(vec3(0.7, 0.5, 0.42));
  if (far < 1.0) {
    return planet(q, light);
  }
  float rim = exp(-(sqrt(far) - 1.0) * 46.0) * max(dot(normalize(vec3(q, 0.0)), light), 0.0);
  vec3 air = vec3(0.62, 0.42, 0.34) * rim * 0.55;
  vec2 block = floor(cell / 3.0);
  float star = step(0.9972, hash(vec3(block, 7.0)));
  float bright = 0.35 + 0.65 * hash(vec3(block, 3.0));
  return air + vec3(0.86, 0.88, 0.95) * star * bright;
}

void main() {
  vec2 cell = floor(gl_FragCoord.xy / density);
  vec2 uv = (cell + 0.5) * density / res;
  vec3 picture = scene(uv, cell);
  float lum = dot(picture, vec3(0.299, 0.587, 0.114));
  vec3 ink = (vec3(lum) + (picture - lum) * 0.9) * 0.95 * pow(max(lum, 0.05), -0.38);
  ink = clamp(ink, 0.0, 1.0);
  float shaped = pow(lum, 0.62);
  shaped *= smoothstep(0.0, 0.34, uv.y);
  shaped *= 1.0 - smoothstep(0.86, 1.0, uv.y) * 0.6;
  float limit = texture2D(map, (mod(cell, 8.0) + 0.5) / 8.0).r;
  vec3 ground = vec3(23.0, 24.0, 26.0) / 255.0;
  gl_FragColor = vec4(mix(ground, ink, step(limit + 0.034, shaped)), 1.0);
}`;

  var program = gl.createProgram();
  var parts = [[gl.VERTEX_SHADER, VERT], [gl.FRAGMENT_SHADER, FRAG]];
  parts.forEach(function (part) {
    var shader = gl.createShader(part[0]);
    gl.shaderSource(shader, part[1]);
    gl.compileShader(shader);
    gl.attachShader(program, shader);
  });
  gl.linkProgram(program);
  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
    return;
  }
  gl.useProgram(program);
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
  var position = gl.getAttribLocation(program, "position");
  gl.enableVertexAttribArray(position);
  gl.vertexAttribPointer(position, 2, gl.FLOAT, false, 0, 0);

  var bytes = new Uint8Array(HALFTONE.length * 4);
  HALFTONE.forEach(function (v, i) {
    var level = Math.round((v / 64) * 255);
    bytes[i * 4] = level;
    bytes[i * 4 + 1] = level;
    bytes[i * 4 + 2] = level;
    bytes[i * 4 + 3] = 255;
  });
  gl.activeTexture(gl.TEXTURE0);
  gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 8, 8, 0, gl.RGBA, gl.UNSIGNED_BYTE, bytes);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.REPEAT);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.REPEAT);
  gl.uniform1i(gl.getUniformLocation(program, "map"), 0);
  var uRes = gl.getUniformLocation(program, "res");
  var uTime = gl.getUniformLocation(program, "time");
  var uDensity = gl.getUniformLocation(program, "density");
  host.insertBefore(canvas, host.firstChild);

  function fit() {
    var density = Math.min(window.devicePixelRatio || 1, 2);
    var w = Math.max(1, Math.round(canvas.clientWidth * density));
    var h = Math.max(1, Math.round(canvas.clientHeight * density));
    if (canvas.width !== w || canvas.height !== h) {
      canvas.width = w;
      canvas.height = h;
      gl.viewport(0, 0, w, h);
    }
    gl.uniform2f(uRes, w, h);
    gl.uniform1f(uDensity, density);
  }

  function draw(now) {
    fit();
    gl.uniform1f(uTime, now / 1000);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }

  var still = window.matchMedia && matchMedia("(prefers-reduced-motion: reduce)").matches;
  var seen = true;
  var last = 0;
  function tick(now) {
    if (seen && !document.hidden && now - last > 40) {
      last = now;
      draw(now);
    }
    requestAnimationFrame(tick);
  }
  draw(0);
  window.addEventListener("resize", function () {
    draw(last);
  });
  if (still) {
    return;
  }
  if (window.IntersectionObserver) {
    new IntersectionObserver(function (entries) {
      seen = entries[0].isIntersecting;
    }).observe(host);
  }
  requestAnimationFrame(tick);
})();
