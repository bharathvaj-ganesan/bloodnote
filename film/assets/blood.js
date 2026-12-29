// Liquid for the film, drawn with one fragment shader. Every blob is a signed distance, joined with a
// smooth minimum, so drops merge the way thick liquid does. A frame depends only on its parameters.
//
// Lengths are half pixels of the 1920 x 1080 frame (960 x 540). Kinds:
//   curtain  runs down from the top; amount = height of the edge
//   drain    slides off the bottom and leaves streaks; amount = height of the edge
//   burst    a splat around x, y; amount = radius
//   level    everything below amount, waves of height size, tilt = extra
//   drop     a drop at x, y with radius size, stretched by amount; extra 1 ties it to the top edge
//   spray    droplets thrown from x, y; amount = seconds since; size = largest radius; extra = fan in radians
(function () {
  const FRAG = `
precision highp float;
uniform vec4 uA, uB;
uniform vec3 uInk;
uniform float uT, uS;

float bn_h(float n, float s) { return fract(sin(n * 127.1 + s * 311.7) * 43758.5453); }
float bn_smin(float a, float b, float k) {
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}
float bn_cap(vec2 p, vec2 a, vec2 b, float ra, float rb) {
    vec2 pa = p - a; vec2 ba = b - a;
    float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
    return length(pa - ba * h) - mix(ra, rb, h);
}
// Liquid hanging from y = base, one run per column.
float bn_runs(vec2 p, float base, float seed, float reach, float thin) {
    float d = p.y - base - 6.0 * sin(p.x * 0.013 + seed) - 4.0 * sin(p.x * 0.031 + seed * 2.0);
    float w = 46.0;
    float c = floor(p.x / w);
    for (int i = -2; i <= 2; i++) {
        float n = c + float(i);
        float h = bn_h(n, seed); float g = bn_h(n, seed + 7.0);
        float x = (n + 0.5) * w + (g - 0.5) * 26.0;
        float len = reach * (0.12 + 0.88 * h * h) ;
        float r = (6.0 + 11.0 * g) * thin;
        float e = bn_cap(p, vec2(x, base - 40.0), vec2(x, base + len), r * 1.25, r * 0.72);
        float bulb = length((p - vec2(x, base + len)) * vec2(1.0, 0.82)) - r * 1.12;
        d = bn_smin(d, bn_smin(e, bulb, 8.0), 20.0);
    }
    return d;
}
float bn_field(vec2 p) {
    int mode = int(uA.x + 0.5);
    float amt = uA.y; float seed = uA.z; float extra = uA.w;
    vec2 o = vec2(uB.x, uB.y); float size = uB.z;
    float t = uT;
    if (mode == 1) return bn_runs(p, amt, seed, 190.0, 1.0);
    if (mode == 2) return bn_runs(vec2(p.x, -p.y), -amt, seed, 170.0, 0.62);
    if (mode == 3) {
        vec2 q = p - o; float a = atan(q.y, q.x); float r = length(q);
        float R = amt;
        float d = r - R * (0.86 + 0.05 * sin(a * 5.0 + seed) + 0.04 * sin(a * 9.0 + seed * 3.0));
        for (int i = 0; i < 22; i++) {
            float h = bn_h(float(i), seed); float g = bn_h(float(i), seed + 3.0);
            float ang = (float(i) + 0.8 * h) * 0.2856;
            vec2 v = vec2(cos(ang), sin(ang));
            float far = R * (0.98 + 0.42 * g); float w = R * (0.022 + 0.035 * h);
            float e = bn_cap(q, v * R * 0.7, v * far, w * 1.7, w * 0.75);
            float b = length(q - v * far) - w * 1.35;
            d = bn_smin(d, bn_smin(e, b, w), R * 0.07);
            float s = R * (1.18 + 0.55 * h);
            d = min(d, length(q - vec2(cos(ang + 0.14), sin(ang + 0.14)) * s) - w * (0.4 + 0.7 * g));
        }
        return d;
    }
    if (mode == 4) {
        float y = amt + size * (0.6 * sin(p.x * 0.0105 + t * 3.1 + seed) + 0.4 * sin(p.x * 0.0230 - t * 4.3)
            + extra * 0.01 * (p.x - 480.0));
        return y - p.y;
    }
    if (mode == 5) {
        vec2 q = p - o; float s = 1.0 + amt;
        float body = length(q * vec2(1.0 + amt * 0.35, q.y < 0.0 ? 1.0 / s : 1.0)) - size;
        float tip = bn_cap(p, o, o - vec2(0.0, size * (1.35 + 1.9 * amt)), size * 0.80, size * 0.05);
        float d = bn_smin(body, tip, size * 0.35);
        if (extra > 0.5) {
            float top = p.y - 10.0 - 5.0 * sin(p.x * 0.02);
            vec2 a = vec2(o.x, -10.0); float neck = max(size * 0.42 - o.y * 0.045, 2.0);
            d = bn_smin(d, bn_cap(p, a, o, size * 0.9, neck), size * 0.5);
            d = bn_smin(d, top, 60.0);
        }
        return d;
    }
    if (mode == 6) {
        float d = 1.0e5;
        for (int i = 0; i < 46; i++) {
            float h = bn_h(float(i), seed); float g = bn_h(float(i), seed + 5.0); float k = bn_h(float(i), seed + 9.0);
            float ang = -1.5708 + (h - 0.5) * extra;
            vec2 v = vec2(cos(ang), sin(ang)) * (260.0 + 820.0 * g);
            vec2 c = o + v * amt + vec2(0.0, 950.0 * amt * amt);
            vec2 vel = v + vec2(0.0, 1900.0 * amt);
            float r = size * (0.22 + 0.78 * k * k) * smoothstep(1.5, 0.2, amt);
            vec2 tail = c - vel * 0.022;
            d = bn_smin(d, bn_cap(p, c, tail, r, r * 0.25), 5.0);
        }
        return d;
    }
    return 1.0e5;
}

void main() {
  vec2 p = vec2(gl_FragCoord.x, 1080.0 * uS - gl_FragCoord.y) / (2.0 * uS);
  float d = bn_field(p);
  float a = clamp(0.5 - d * 2.0 * uS, 0.0, 1.0);
  if (a <= 0.0) discard;
  vec3 c = uInk;
  // A wet edge: a hard glint towards the light, a shade away from it, flat colour inside.
  if (d > -11.0) {
    float e = 0.75;
    vec2 n = vec2(bn_field(p + vec2(e, 0.0)) - d, bn_field(p + vec2(0.0, e)) - d);
    n /= max(length(n), 0.0001);
    float lit = dot(n, vec2(-0.6, -0.8));
    float band = smoothstep(-3.0, -3.8, d) * smoothstep(-7.2, -6.0, d);
    c = mix(c, vec3(1.0, 0.93, 0.90), 0.72 * band * smoothstep(0.62, 0.80, lit));
    c = mix(c, c * 0.72, smoothstep(0.15, 0.55, -lit) * smoothstep(-6.0, -3.5, d));
  }
  gl_FragColor = vec4(c * a, a);
}`;
  const KIND = { curtain: 1, drain: 2, burst: 3, level: 4, drop: 5, spray: 6 };

  // Drives `canvas` from timeline `tl` for `seconds`; `pour(t)` returns the liquids of that instant.
  window.bnBlood = function (canvas, tl, seconds, pour) {
    const W = (canvas.width = 1920), H = (canvas.height = 1080);
    const gl = canvas.getContext("webgl", { premultipliedAlpha: true, preserveDrawingBuffer: true, antialias: false });
    const prog = gl.createProgram();
    for (const [type, src] of [[gl.VERTEX_SHADER, "attribute vec2 a;void main(){gl_Position=vec4(a,0.,1.);}"], [gl.FRAGMENT_SHADER, FRAG]]) {
      const s = gl.createShader(type);
      gl.shaderSource(s, src);
      gl.compileShader(s);
      if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s));
      gl.attachShader(prog, s);
    }
    gl.linkProgram(prog);
    gl.useProgram(prog);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0);
    gl.bindAttribLocation(prog, 0, "a");
    gl.vertexAttribPointer(gl.getAttribLocation(prog, "a"), 2, gl.FLOAT, false, 0, 0);
    gl.viewport(0, 0, W, H);
    gl.enable(gl.BLEND);
    gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
    const u = (n) => gl.getUniformLocation(prog, n);
    const uA = u("uA"), uB = u("uB"), uInk = u("uInk"), uT = u("uT");
    gl.uniform1f(u("uS"), 1);

    function draw(t) {
      gl.clearColor(0, 0, 0, 0);
      gl.clear(gl.COLOR_BUFFER_BIT);
      for (const l of pour(t) || []) {
        if (!l) continue;
        const c = parseInt(l.ink.slice(1), 16);
        gl.uniform4f(uA, KIND[l.kind], l.amount || 0, l.seed || 1, l.extra || 0);
        gl.uniform4f(uB, l.x || 0, l.y || 0, l.size || 0, 0);
        gl.uniform3f(uInk, (c >> 16) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255);
        gl.uniform1f(uT, l.t === undefined ? t : l.t);
        gl.drawArrays(gl.TRIANGLES, 0, 3);
      }
      gl.finish();
    }
    const clock = { t: 0 };
    tl.fromTo(clock, { t: 0 }, { t: seconds, duration: seconds, ease: "none", onUpdate: () => draw(clock.t) }, 0);
    draw(0);
  };

  // The surface of a level at x (half pixels), the same wave as in the shader.
  window.bnWave = (x, amount, size, t, seed) =>
    amount + size * (0.6 * Math.sin(x * 0.0105 + t * 3.1 + seed) + 0.4 * Math.sin(x * 0.023 - t * 4.3));

  window.bnMath = {
    part: (v, a, b) => Math.min(1, Math.max(0, (v - a) / (b - a))),
    mix: (a, b, u) => a + (b - a) * u,
    snap: (u) => (u >= 1 ? 1 : 1 - Math.pow(2, -10 * u)),
    // How far a drip curtain has run, 0 to 1 becoming above the frame to past its bottom.
    fall: (u) => -240 + 820 * (u * u * 0.55 + u * 0.45),
  };
})();
