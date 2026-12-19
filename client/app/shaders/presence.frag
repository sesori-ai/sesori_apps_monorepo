// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Round 3: Sesori's presence, three directions in one shader.
//   uStyle 0 = Lumen: soft volumetric light with no edge, a living light field.
//   uStyle 1 = Halo ring: a thin luminous ring with colour flowing around it.
//   uStyle 2 = Waves: the three waves of the Sesori mark, drawn as distance
//              fields so they stay crisp at every size.
// The canvas is a square 4 x the presence diameter; R (the body radius) is 1.
// Dark mode outputs light that the caller adds onto the background
// (BlendMode.plus). Light mode outputs premultiplied pigment for srcOver.
#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;        // canvas size, logical px
uniform float uTime;       // seconds; frozen under reduced motion
uniform float uStyle;      // 0 lumen, 1 ring, 2 waves
uniform float uLight;      // 0 dark mode, 1 light mode
uniform float uPx;         // one device pixel, in R units
uniform float uIgnite;     // 0..1 first appearance
uniform float uListen;     // 0..1 listening for the computer
uniform float uArrive;     // 0..1 held "connected / ready" lift
uniform float uFlash;      // 0..1 decaying pulse on arrival and success
uniform float uProgress;   // 0..1 determinate getting-ready progress
uniform float uProgressOn; // 0..1 visibility of the progress
uniform float uVoice;      // 0..1 per-word speaking envelope
uniform float uRipple;     // seconds since the last ripple, < 0 for none
uniform vec3 uTint;        // accent picked up from the chosen AI
uniform float uTintAmt;    // 0..1
uniform float uCalm;       // 0 round-4 speaking motion, 1 the smoother proposal

out vec4 fragColor;

const float PI = 3.14159265;

float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
  float v = 0.0;
  float a = 0.5;
  for (int i = 0; i < 4; i++) {
    v += a * noise(p);
    p = p * 2.02 + vec2(1.7, 9.2);
    a *= 0.5;
  }
  return v;
}

// Clockwise angle from 12 o'clock, 0..1.
float clock01(vec2 p) {
  float a = atan(p.x, -p.y);
  return (a < 0.0 ? a + 2.0 * PI : a) / (2.0 * PI);
}

// The palette: brand azure, a cool cyan and a little violet. Light mode uses
// deeper pigments of the same hues so they hold up on paper.
vec3 azure() { return mix(vec3(0.22, 0.52, 1.00), vec3(0.04, 0.34, 0.98), uLight); }
vec3 cyan() { return mix(vec3(0.30, 0.88, 0.96), vec3(0.00, 0.60, 0.78), uLight); }
vec3 violet() { return mix(vec3(0.62, 0.48, 1.00), vec3(0.40, 0.27, 0.92), uLight); }

vec3 tinted(vec3 c) { return mix(c, uTint, uTintAmt); }

// A determinate ring of light that fills clockwise from 12 o'clock.
float progressArc(vec2 p, float radius) {
  float r = length(p);
  float w = max(0.022, 1.1 * uPx);
  float band = smoothstep(w + uPx, w - uPx, abs(r - radius));
  float f = clock01(p);
  float fill = smoothstep(uProgress + 0.004, uProgress - 0.004, f);
  return band * mix(0.16, 1.0, fill) * uProgressOn;
}

// A slow listening sweep: a comet of light with a long soft tail.
float sweep(vec2 p, float radius, float t) {
  float r = length(p);
  float w = max(0.020, 1.1 * uPx);
  float band = smoothstep(w + uPx, w - uPx, abs(r - radius));
  float head = fract(t / 4.5);
  float behind = fract(head - clock01(p));
  float tail = exp(-behind * 5.0) * smoothstep(0.0, 0.01, behind);
  return band * (0.14 + 0.86 * tail) * uListen;
}

// One soft shell leaving the presence.
float ripple(vec2 p) {
  if (uRipple < 0.0 || uRipple > 1.8) return 0.0;
  float q = uRipple / 1.8;
  float e = 1.0 - pow(1.0 - q, 3.0);
  float radius = 1.05 + 0.85 * e;
  float w = 0.018 + 0.06 * q;
  float d = length(p) - radius;
  return exp(-d * d / (w * w)) * (1.0 - q) * (1.0 - q) * 0.55;
}

// ---------------------------------------------------------------- Lumen

vec4 lumen(vec2 p, float t) {
  float r = length(p);
  vec2 dir = p / max(r, 1e-4);
  float breath = 0.5 + 0.5 * sin(t * 2.0 * PI / 4.2);
  float sp = 0.22 + 0.55 * uVoice + 0.25 * uListen;

  // A soft disc whose edge drifts a little, never a hard circle.
  float wob = noise(dir * 1.2 + vec2(t * 0.15, -t * 0.11)) - 0.5;
  float scale = (0.95 + 0.04 * breath + 0.08 * uFlash + 0.06 * uVoice + 0.03 * uArrive) * uIgnite;
  float rr = r / max(scale * (1.0 + 0.10 * wob), 1e-3);

  // Three coloured lights drift inside it, like a slow mesh gradient. While
  // listening they lean together towards a slowly circling point.
  vec2 lean = 0.28 * uListen * vec2(sin(t * 1.4), -cos(t * 1.4));
  vec2 wp = p / max(scale, 1e-3);
  wp += 0.10 * vec2(noise(wp * 1.3 + vec2(t * 0.2, 0.0)) - 0.5, noise(wp * 1.3 + vec2(7.0, t * 0.2)) - 0.5);
  float a1 = t * sp;
  vec2 c1 = 0.36 * vec2(cos(a1), sin(a1)) + lean;
  vec2 c2 = 0.40 * vec2(cos(-a1 * 0.8 + 2.1), sin(-a1 * 0.8 + 2.1)) + lean;
  vec2 c3 = 0.30 * vec2(cos(a1 * 1.3 + 4.2), sin(a1 * 1.3 + 4.2)) + lean;
  float g1 = exp(-dot(wp - c1, wp - c1) * 2.4);
  float g2 = exp(-dot(wp - c2, wp - c2) * 3.0) * 0.85;
  float g3 = exp(-dot(wp - c3, wp - c3) * 3.4) * 0.65;
  vec3 hue = (azure() * g1 + cyan() * g2 + violet() * g3) / max(g1 + g2 + g3, 1e-3);
  hue = tinted(hue);
  float lights = clamp(g1 + g2 + g3, 0.0, 1.4);

  float env = smoothstep(1.02, 0.10, rr);
  float core = exp(-rr * rr * 3.2);
  float haze = exp(-pow(max(rr - 0.7, 0.0), 2.0) * 7.0) * smoothstep(2.0, 0.9, rr) * 0.16;
  float energy = 1.0 + 0.55 * uFlash + 0.22 * uVoice + 0.12 * uArrive;
  float lines = ripple(p) + sweep(p, 1.42, t) + progressArc(p, 1.42);

  if (uLight < 0.5) {
    vec3 col = hue * (env * (0.55 + 0.55 * lights) + haze) * 1.2 * energy;
    col += vec3(0.90, 0.95, 1.0) * pow(core, 2.2) * (0.20 + 0.30 * uFlash + 0.10 * uVoice);
    col = 1.0 - exp(-col * 1.4);
    col += vec3(0.80, 0.88, 1.0) * lines * 0.85;
    return vec4(col, max(col.r, max(col.g, col.b)));
  }
  // Light mode: coloured light seen through frosted glass on paper. Densest
  // at the rim of the lights, with a paler, luminous centre.
  float a = clamp((env * (0.50 + 0.40 * lights) + haze * 0.8) * energy, 0.0, 0.95);
  vec3 pig = mix(hue, vec3(1.0), pow(core, 1.4) * (0.22 + 0.25 * uFlash + 0.2 * uVoice));
  vec4 mist = vec4(pig * a, a);
  vec3 ink = azure() * 0.9;
  return mist + vec4(ink * lines * 0.8, lines * 0.8) * (1.0 - mist.a);
}

// ---------------------------------------------------------------- Halo ring

vec4 ring(vec2 p, float t) {
  float r = length(p);
  float ang = atan(p.y, p.x);
  float breath = 0.5 + 0.5 * sin(t * 2.0 * PI / 4.2);
  float radius = (0.88 + 0.025 * breath + 0.07 * uFlash + 0.03 * uArrive) * mix(0.6, 1.0, uIgnite);

  // Speaking bends the ring into a soft, slowly changing waveform.
  // The smoother proposal (uCalm 1) keeps the two broad lobes, drops the busy
  // five-lobe one, halves the depth and turns the shape about 2.5 times slower.
  float spd = mix(1.0, 0.4, uCalm);
  float wave = uVoice * mix(1.0, 0.5, uCalm)
             * (0.040 * sin(3.0 * ang + t * 4.1 * spd) + (1.0 - uCalm) * 0.026 * sin(5.0 * ang - t * 6.3)
                + 0.018 * sin(2.0 * ang + t * 2.7 * spd));
  float d = r - radius * (1.0 + wave);
  float w = max(0.030 + mix(0.012, 0.006, uCalm) * uVoice, 1.1 * uPx);
  float line = smoothstep(w + uPx, w - uPx, abs(d));

  // Colour flows around the ring.
  float h = ang - t * 0.45;
  vec3 hue = azure() * (0.5 + 0.5 * cos(h)) + cyan() * (0.5 + 0.5 * cos(h + 2.1))
           + violet() * (0.5 + 0.5 * cos(h + 4.2)) * 0.8;
  hue = tinted(hue / 1.4);

  // Brightness along the ring: a comet while listening, the fill while getting
  // ready, full otherwise.
  float head = fract(t / 4.5);
  float behind = fract(head - clock01(p));
  float comet = 0.22 + 0.78 * exp(-behind * 4.0) * smoothstep(0.0, 0.04, behind);
  float f = clock01(p);
  float fill = mix(0.20, 1.0, smoothstep(uProgress + 0.004, uProgress - 0.004, f));
  float level = mix(1.0, comet, uListen * (1.0 - uArrive)) * mix(1.0, fill, uProgressOn);
  level *= uIgnite;
  // Away from the line the glow uses the ring's average level, so the
  // angular steps of the comet and the fill never show as radial seams.
  float avg = mix(1.0, 0.4, uListen * (1.0 - uArrive)) * mix(1.0, mix(0.2, 1.0, uProgress), uProgressOn) * uIgnite;
  float glowLevel = mix(avg, level, exp(-abs(d) * 18.0));

  float outer = exp(-max(d, 0.0) * (9.0 - mix(3.0, 1.5, uCalm) * uVoice)) * smoothstep(-0.02, 0.0, d);
  float inner = exp(-max(-d, 0.0) * 5.5) * smoothstep(0.02, 0.0, d);
  float glow = (0.30 * outer + 0.22 * inner) * (1.0 + 0.8 * uFlash + mix(0.6, 0.35, uCalm) * uVoice) * glowLevel;
  // A faint inner sky, so the ring holds a space rather than an object.
  float sky = smoothstep(radius, 0.0, r) * 0.07 * uIgnite;

  float rip = ripple(p);
  if (uLight < 0.5) {
    vec3 col = hue * (line * 1.25 * level + glow) + mix(hue, vec3(1.0), 0.6) * line * level * 0.55;
    col += azure() * sky + vec3(0.80, 0.88, 1.0) * rip * 0.8;
    col = 1.0 - exp(-col * 1.25);
    return vec4(col, max(col.r, max(col.g, col.b)));
  }
  float a = clamp(line * 0.95 * level + glow * 0.55 + sky * 0.6 + rip * 0.7, 0.0, 1.0);
  vec3 pig = mix(hue, azure(), rip / max(a, 1e-3) * 0.7);
  return vec4(pig * a, a);
}

// ---------------------------------------------------------------- Waves

// One wave of the mark: centre line and half-thickness at x, for wave i.
float waveY(float x, float i, float t) {
  float drift = 0.10 * sin(t * 1.1 + i * 1.7);
  float listen = uListen * 0.07 * sin(x * 3.2 - t * 3.2 + i * 0.9);
  float speak = uVoice * 0.12 * sin(x * 3.6 - t * 6.0 - i * 1.3) * (0.6 + 0.4 * sin(t * 3.0 + i));
  float settle = 1.0 - 0.6 * uArrive;
  float amp = 0.13 + listen * settle + speak;
  return (i - 1.0) * 0.56 - amp * sin(2.0 * PI * (0.75 * x + 0.40) + drift * settle);
}

float waveHalf(float x, float i) {
  // Tapered like a brush stroke: full on the left of centre, thin at both tips.
  float u = clamp((x + 0.86) / 1.72, 0.0, 1.0);
  float body = pow(sin(PI * pow(u, 0.8)), 0.45) * (1.18 - 0.62 * u);
  return (0.105 + 0.012 * uVoice) * body;
}

vec4 waves(vec2 p, float t) {
  float breath = 0.5 + 0.5 * sin(t * 2.0 * PI / 4.2);
  float k = (1.0 + 0.02 * breath + 0.05 * uFlash) * mix(0.7, 1.0, uIgnite);
  vec2 q = p / (1.05 * k);
  float cov = 0.0;
  float glowAcc = 0.0;
  float sheenAcc = 0.0;
  for (int n = 0; n < 3; n++) {
    float i = float(n);
    float x = q.x;
    float yc = waveY(x, i, t);
    float e = 0.01;
    float slope = (waveY(x + e, i, t) - waveY(x - e, i, t)) / (2.0 * e);
    float d = abs(q.y - yc) / sqrt(1.0 + slope * slope) - waveHalf(x, i);
    // Round the tips: beyond the ends, measure to the end point.
    float tipX = clamp(x, -0.86, 0.86);
    if (abs(x) > 0.86) {
      d = length(vec2(x - tipX, q.y - waveY(tipX, i, t))) - 0.004;
    }
    // Determinate fill: left to right, one wave after another.
    float u = clamp((x + 0.86) / 1.72, 0.0, 1.0);
    float pos = (i + u) / 3.0;
    float fill = mix(1.0, mix(0.22, 1.0, smoothstep(uProgress + 0.01, uProgress - 0.01, pos)), uProgressOn);
    // A sheen that travels across while listening and on success.
    float sx = fract(t / 2.6) * 3.2 - 1.6 - i * 0.12;
    float sheen = exp(-pow((x - sx) / 0.22, 2.0)) * (uListen * 0.7 + uFlash);
    float c = smoothstep(uPx * 1.2, -uPx * 1.2, d) * fill;
    cov = max(cov, c);
    sheenAcc = max(sheenAcc, c * sheen);
    glowAcc += exp(-max(d, 0.0) * 7.0) * fill;
  }
  float ign = uIgnite;
  float glow = glowAcc / 3.0 * (0.35 + 0.35 * uFlash + 0.35 * uVoice + 0.1 * uArrive);
  float gx = clamp(q.x * 0.5 + 0.5, 0.0, 1.0);
  float rip = ripple(p);
  if (uLight < 0.5) {
    vec3 stroke = mix(vec3(0.93, 0.96, 1.0), mix(vec3(0.72, 0.84, 1.0), tinted(cyan()), 0.35), gx);
    stroke = mix(stroke, vec3(1.0), sheenAcc);
    vec3 col = stroke * cov + tinted(azure()) * glow * 0.9 + vec3(0.8, 0.88, 1.0) * rip * 0.8;
    col *= ign;
    col = 1.0 - exp(-col * 1.6);
    return vec4(col, max(col.r, max(col.g, col.b)));
  }
  vec3 inkA = vec3(0.06, 0.09, 0.20);
  vec3 inkB = tinted(azure()) * 0.92;
  vec3 stroke = mix(inkA, inkB, smoothstep(0.1, 1.0, gx) * 0.85);
  stroke = mix(stroke, tinted(cyan()), sheenAcc * 0.8);
  float a = clamp(cov + glow * 0.35 * (1.0 - cov) + rip * 0.6, 0.0, 1.0) * ign;
  vec3 pig = (stroke * cov + tinted(azure()) * (glow * 0.35 + rip * 0.6) * (1.0 - cov)) / max(cov + (glow * 0.35 + rip * 0.6) * (1.0 - cov), 1e-3);
  return vec4(pig * a, a);
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 p = (frag - uSize * 0.5) / (uSize.x / 8.0);
  float t = uTime;
  vec4 c;
  if (uStyle < 0.5) {
    c = lumen(p, t);
  } else if (uStyle < 1.5) {
    c = ring(p, t);
  } else {
    c = waves(p, t);
  }
  // Fade to nothing at the canvas edge, and dither to hide 8-bit banding.
  float edge = smoothstep(2.0, 1.75, length(p));
  float dither = (hash(frag + fract(t) * 13.0) - 0.5) / 255.0;
  c *= edge;
  c.rgb += dither * c.a;
  fragColor = max(c, vec4(0.0));
}
