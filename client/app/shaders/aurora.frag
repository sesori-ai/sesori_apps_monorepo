// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Background field for the two round-2 aurora variants.
//   uVariant 0 = Halo (calm, editorial): a slow domain-warped veil, ink navy.
//   uVariant 1 = Bloom (alive, playful): drifting aurora curtains, plum black.
// Both add light spill from Sesori's orb, a vignette and fine film grain.
#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uFlare;    // 0..1, decays after the computer connects or on success
uniform float uVariant;  // 0 halo, 1 bloom
uniform vec2 uOrb;       // orb centre, logical px
uniform float uOrbGlow;  // 0..1
uniform float uDim;      // 0..1, quietens the field behind dense content
uniform vec3 uTint;      // accent picked up from the chosen harness

out vec4 fragColor;

float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
  float v = 0.0;
  float a = 0.5;
  for (int i = 0; i < 5; i++) {
    v += a * noise(p);
    p = p * 2.03 + vec2(1.7, 9.2);
    a *= 0.5;
  }
  return v;
}

vec3 halo(vec2 uv, vec2 p, float t) {
  float s = 0.03;
  vec2 q = vec2(fbm(p * 1.3 + vec2(0.0, t * s)), fbm(p * 1.3 + vec2(5.2, 1.3) - vec2(t * s, 0.0)));
  vec2 r = vec2(fbm(p * 1.1 + 2.2 * q + vec2(1.7, 9.2) + t * 0.018), fbm(p * 1.1 + 2.2 * q + vec2(8.3, 2.8)));
  float f = fbm(p * 0.9 + 2.6 * r);
  vec3 base = mix(vec3(0.012, 0.015, 0.028), vec3(0.020, 0.024, 0.048), uv.y);
  vec3 ink = vec3(0.16, 0.22, 0.55);
  vec3 teal = vec3(0.06, 0.36, 0.42);
  vec3 veil = mix(ink, teal, clamp(r.x * 1.4 - 0.2, 0.0, 1.0));
  veil = mix(veil, uTint, 0.25 * length(uTint));
  float upper = 1.0 - smoothstep(0.05, 0.9, uv.y);
  float band = smoothstep(0.35, 0.95, f) * upper;
  float glow = smoothstep(0.2, 0.8, f) * upper * 0.18;
  return base + veil * (band * (0.75 + 0.45 * uFlare) + glow);
}

vec3 bloom(vec2 uv, vec2 p, float t) {
  vec3 base = mix(vec3(0.028, 0.016, 0.050), vec3(0.010, 0.012, 0.030), uv.y);
  vec3 cols[3];
  cols[0] = vec3(0.55, 0.28, 1.00);
  cols[1] = vec3(0.00, 0.82, 0.72);
  cols[2] = vec3(1.00, 0.42, 0.52);
  vec3 acc = vec3(0.0);
  for (int i = 0; i < 3; i++) {
    float fi = float(i);
    float wave = 0.10 * sin(p.x * 1.8 + t * (0.42 + 0.07 * fi) + fi * 2.1)
               + 0.12 * (fbm(vec2(p.x * 1.2 + fi * 3.0, t * 0.12)) - 0.5);
    float yc = 0.20 + 0.17 * fi + wave;
    float width = 0.09 + 0.05 * fbm(vec2(p.x * 2.0 - t * 0.1, fi));
    float curtain = exp(-pow((uv.y - yc) / width, 2.0));
    // vertical rays give the curtain its texture
    float rays = 0.55 + 0.45 * noise(vec2(p.x * 14.0 + fi * 7.0, t * 0.35));
    float tail = smoothstep(yc + 0.35, yc, uv.y) * smoothstep(yc - 0.02, yc + 0.06, uv.y);
    acc += cols[i] * (curtain * rays * 0.55 + tail * rays * 0.10);
  }
  acc = mix(acc, acc + uTint * 0.4, 0.5 * length(uTint));
  return base + acc * (0.55 + 0.6 * uFlare);
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 uv = frag / uSize;
  vec2 p = vec2(uv.x * uSize.x / uSize.y, uv.y);
  float t = uTime;

  vec3 col = uVariant < 0.5 ? halo(uv, p, t) : bloom(uv, p, t);
  col = mix(col, col * 0.45, uDim);

  // light spill from the orb
  vec2 d = (frag - uOrb) / uSize.y;
  vec3 spill = uVariant < 0.5 ? vec3(0.55, 0.65, 1.0) : vec3(0.75, 0.55, 1.0);
  col += spill * uOrbGlow * exp(-dot(d, d) * 14.0) * 0.30;

  // vignette
  float v = length((uv - vec2(0.5, 0.42)) * vec2(1.0, 1.15));
  col *= mix(1.0, 0.5, smoothstep(0.35, 1.0, v));

  // film grain, re-seeded at 24 fps so it shimmers like film, not TV static
  float g = hash(frag + floor(t * 24.0) * vec2(17.0, 31.0)) - 0.5;
  col += g * (uVariant < 0.5 ? 0.030 : 0.022);

  fragColor = vec4(max(col, vec3(0.0)), 1.0);
}
