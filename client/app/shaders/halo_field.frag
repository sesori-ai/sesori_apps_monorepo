// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Round 3: Halo's background in dark and light mode.
//   Dark: ink navy with one slow, domain-warped veil of indigo and teal in the
//   upper third, a vignette and film grain (round 2's Halo field).
//   Light: paper with the same veil as a pale wash.
// uSettle hands off into the chat: the field eases to the chat's own surface
// colour (#141414 dark, #FCFCFC light), so the chat appears with no flash.
#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uFlare;   // 0..1, decays after the computer connects or on success
uniform float uLight;   // 0 dark, 1 light
uniform vec2 uOrb;      // presence centre, logical px
uniform float uOrbGlow; // 0..1
uniform float uSettle;  // 0..1, eases the field into the chat surface
uniform vec3 uTint;     // accent picked up from the chosen AI (premultiplied by amount)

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

// Grain hash without the lattice pattern the value-noise hash shows.
float grainHash(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 uv = frag / uSize;
  vec2 p = vec2(uv.x * uSize.x / uSize.y, uv.y);
  float t = uTime;

  float s = 0.03;
  vec2 q = vec2(fbm(p * 1.3 + vec2(0.0, t * s)), fbm(p * 1.3 + vec2(5.2, 1.3) - vec2(t * s, 0.0)));
  vec2 r = vec2(fbm(p * 1.1 + 2.2 * q + vec2(1.7, 9.2) + t * 0.018), fbm(p * 1.1 + 2.2 * q + vec2(8.3, 2.8)));
  float f = fbm(p * 0.9 + 2.6 * r);
  float upper = 1.0 - smoothstep(0.05, 0.9, uv.y);
  float band = smoothstep(0.35, 0.95, f) * upper;
  float glow = smoothstep(0.2, 0.8, f) * upper * 0.18;
  float veilAmt = band * (0.75 + 0.45 * uFlare) + glow;
  float mixT = clamp(r.x * 1.4 - 0.2, 0.0, 1.0);
  vec2 d = (frag - uOrb) / uSize.y;
  float spill = uOrbGlow * exp(-dot(d, d) * 14.0);
  float v = length((uv - vec2(0.5, 0.42)) * vec2(1.0, 1.15));
  float g = grainHash(frag + floor(t * 24.0) * vec2(17.0, 31.0)) - 0.5;

  vec3 col;
  vec3 chat;
  if (uLight < 0.5) {
    vec3 base = mix(vec3(0.012, 0.015, 0.028), vec3(0.020, 0.024, 0.048), uv.y);
    vec3 veil = mix(vec3(0.16, 0.22, 0.55), vec3(0.06, 0.36, 0.42), mixT);
    veil = mix(veil, uTint, 0.25 * length(uTint));
    col = base + veil * veilAmt;
    col += vec3(0.45, 0.6, 1.0) * spill * 0.22;
    col *= mix(1.0, 0.5, smoothstep(0.35, 1.0, v));
    col += g * 0.030;
    chat = vec3(0.0784);
  } else {
    // Paper, very slightly cool at the top, with a pale veil: the same shapes
    // as the dark field, taken out of white instead of added onto black.
    vec3 base = mix(vec3(0.962, 0.968, 0.985), vec3(0.988, 0.988, 0.988), smoothstep(0.0, 0.8, uv.y));
    vec3 veil = mix(vec3(0.52, 0.42, 0.10), vec3(0.62, 0.20, 0.16), mixT);  // what the veil removes
    veil = mix(veil, vec3(1.0) - uTint * 2.0, 0.2 * length(uTint));
    col = base - veil * veilAmt * 0.5;
    col -= vec3(0.30, 0.18, 0.0) * spill * 0.10;
    col *= mix(1.0, 0.975, smoothstep(0.45, 1.1, v));
    col += g * 0.010;
    chat = vec3(0.988);
  }
  col = mix(col, chat, uSettle);
  fragColor = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
