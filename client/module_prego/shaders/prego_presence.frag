// Sesori's presence: the Halo ring, a thin ring of flowing light.
//
// Drawn as a distance field so the line stays one device pixel sharp at every
// size, with colour flowing round it and a soft glow inside and out.
//   - Resting: a slow 4.2 s breath.
//   - Listening: a comet of light travels round the ring every 4.5 s.
//   - Arrival: the ring closes, flashes and sends one ripple out, then holds a
//     slight lift.
//   - Speaking: the line stays where it is. The halo widens and lifts, a
//     bright sweep travels round it with a quick shimmer, and the colours
//     run round the ring from azure through cyan to violet. Every speaking
//     value is a VOICE_ constant below.
//
// The canvas is a square twice the presence diameter; R (the ring's resting
// radius) is 1, so the canvas spans -2..2. Dark mode outputs light that the
// caller adds onto the background (BlendMode.plus). Light mode outputs
// premultiplied pigment for srcOver.
#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;     // canvas size, logical px
uniform float uTime;    // seconds; frozen under reduced motion
uniform float uLight;   // 0 dark mode, 1 light mode
uniform float uPx;      // one device pixel, in R units
uniform float uIgnite;  // 0..1 first appearance
uniform float uListen;  // 0..1 listening
uniform float uArrive;  // 0..1 held "arrived" lift
uniform float uFlash;   // 0..1 decaying pulse on arrival
uniform float uRipple;  // seconds since the arrival ripple started, < 0 for none
uniform float uVoiceGlow; // 0..1 speaking, for the halo; 0 under reduced motion
uniform float uVoiceTint; // 0..1 speaking, for the colour
uniform vec3 uAzure;    // the three hues of the ring, from the theme
uniform vec3 uCyan;
uniform vec3 uViolet;

out vec4 fragColor;

const float PI = 3.14159265;
const float RIPPLE_SECONDS = 1.8;

// Speaking, tuned in one place.
const float VOICE_SWEEP_SECONDS = 1.8;      // one lap of the bright sweep
const float VOICE_SHIMMER_SECONDS = 0.9;    // the whole halo's quick shimmer
const float VOICE_HUE_SECONDS = 2.4;        // one lap of the travelling colours
const float VOICE_HUE_MIX = 0.8;            // how far the colours turn to the travelling ones
const float VOICE_LEAN = 1.0;               // how far they lean from azure to cyan and violet
const float VOICE_GLOW_LIFT = 0.5;          // steady halo lift
const float VOICE_GLOW_SHIMMER = 0.5;       // shimmer's share of the lift
const float VOICE_GLOW_SWEEP = 1.6;         // sweep's share of the lift
const float VOICE_LINE_SWEEP = 0.35;        // how much the sweep brightens the line
const float VOICE_OUTER_FALLOFF = 4.5;      // halo falloff outside (9 at rest; lower is wider)
const float VOICE_INNER_FALLOFF = 3.8;      // halo falloff inside (5.5 at rest)
const float VOICE_SKY = 0.8;                // inner sky lift
// Light mode speaks more quietly: pigment on paper reads stronger than light on
// black, so these keep it from ever feeling louder than dark mode.
const float VOICE_LIGHT_GLOW_ALPHA = 0.65;  // halo opacity while speaking, just above rest (0.55) so it still lifts
const float VOICE_LIGHT_HUE_MIX = 0.25;     // colour turn, well under VOICE_HUE_MIX
const float VOICE_LIGHT_LEAN = 0.35;        // lean to cyan and violet, well under VOICE_LEAN

float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}

// Clockwise angle from 12 o'clock, 0..1.
float clock01(vec2 p) {
  float a = atan(p.x, -p.y);
  return (a < 0.0 ? a + 2.0 * PI : a) / (2.0 * PI);
}

// One soft shell leaving the ring.
float ripple(vec2 p) {
  if (uRipple < 0.0 || uRipple > RIPPLE_SECONDS) return 0.0;
  float q = uRipple / RIPPLE_SECONDS;
  float e = 1.0 - pow(1.0 - q, 3.0);
  float radius = 1.05 + 0.85 * e;
  float w = 0.018 + 0.06 * q;
  float d = length(p) - radius;
  return exp(-d * d / (w * w)) * (1.0 - q) * (1.0 - q) * 0.55;
}

// The ring's three hues at angle h; lean moves weight from azure to cyan and
// violet. lean 0 is the resting palette.
vec3 palette(float h, float lean) {
  return (uAzure * (0.5 + 0.5 * cos(h)) * (1.0 - 0.35 * lean)
        + uCyan * (0.5 + 0.5 * cos(h + 2.1)) * (1.0 + 0.25 * lean)
        + uViolet * (0.5 + 0.5 * cos(h + 4.2)) * (0.8 + 0.35 * lean)) / 1.4;
}

vec4 ring(vec2 p, float t) {
  float r = length(p);
  float ang = atan(p.y, p.x);
  float breath = 0.5 + 0.5 * sin(t * 2.0 * PI / 4.2);
  float radius = (0.88 + 0.025 * breath + 0.07 * uFlash + 0.03 * uArrive) * mix(0.6, 1.0, uIgnite);

  float d = r - radius;
  float w = max(0.030, 1.1 * uPx);
  float line = smoothstep(w + uPx, w - uPx, abs(d));

  // Colour flows slowly round the ring; speaking turns it to colours that
  // travel round quickly, leaning to cyan and violet. Only the mix eases, so
  // nothing jumps.
  vec3 hue = palette(ang - t * 0.45, 0.0);
  // On paper the colours turn and lean less, so the pigment never shouts.
  vec3 voiced = palette(ang - t * 2.0 * PI / VOICE_HUE_SECONDS, mix(VOICE_LEAN, VOICE_LIGHT_LEAN, uLight));
  hue = mix(hue, voiced, uVoiceTint * mix(VOICE_HUE_MIX, VOICE_LIGHT_HUE_MIX, uLight));

  // While speaking, a bright sweep travels round the ring and the whole halo
  // shimmers.
  float voice = uVoiceGlow;
  float sweep = 0.5 + 0.5 * cos(ang - t * 2.0 * PI / VOICE_SWEEP_SECONDS);
  float shimmer = 0.5 + 0.5 * sin(t * 2.0 * PI / VOICE_SHIMMER_SECONDS);

  // Brightness along the ring: a comet while listening, full otherwise.
  float head = fract(t / 4.5);
  float behind = fract(head - clock01(p));
  float comet = 0.22 + 0.78 * exp(-behind * 4.0) * smoothstep(0.0, 0.04, behind);
  float listening = uListen * (1.0 - uArrive);
  float level = mix(1.0, comet, listening) * uIgnite * (1.0 + voice * VOICE_LINE_SWEEP * sweep);
  // Away from the line the glow uses the ring's average level, so the comet's
  // angular steps never show as radial seams.
  float avg = mix(1.0, 0.4, listening) * uIgnite;
  float glowLevel = mix(avg, level, exp(-abs(d) * 18.0));

  // Speaking widens the halo and lifts it; the line itself never moves.
  float outer = exp(-max(d, 0.0) * mix(9.0, VOICE_OUTER_FALLOFF, voice)) * smoothstep(-0.02, 0.0, d);
  float inner = exp(-max(-d, 0.0) * mix(5.5, VOICE_INNER_FALLOFF, voice)) * smoothstep(0.02, 0.0, d);
  float lift = VOICE_GLOW_LIFT + VOICE_GLOW_SHIMMER * shimmer + VOICE_GLOW_SWEEP * sweep;
  float glow = (0.30 * outer + 0.22 * inner) * (1.0 + 0.8 * uFlash) * glowLevel * (1.0 + voice * lift);
  // A faint inner sky, so the ring holds a space rather than an object.
  float sky = smoothstep(radius, 0.0, r) * 0.07 * uIgnite * (1.0 + VOICE_SKY * voice);

  float rip = ripple(p);
  if (uLight < 0.5) {
    vec3 col = hue * (line * 1.25 * level + glow) + mix(hue, vec3(1.0), 0.6) * line * level * 0.55;
    col += uAzure * sky + vec3(0.80, 0.88, 1.0) * rip * 0.8;
    // Tone-map, so the light never clips to flat white.
    col = 1.0 - exp(-col * 1.25);
    return vec4(col, max(col.r, max(col.g, col.b)));
  }
  float a = clamp(line * 0.95 * level + glow * mix(0.55, VOICE_LIGHT_GLOW_ALPHA, voice) + sky * 0.6 + rip * 0.7,
                  0.0, 1.0);
  vec3 pigment = mix(hue, uAzure, rip / max(a, 1e-3) * 0.7);
  return vec4(pigment * a, a);
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 p = (frag - uSize * 0.5) / (uSize.x / 4.0);
  vec4 c = ring(p, uTime);
  // Fade to nothing before the canvas edge, and dither to hide 8-bit banding.
  float edge = smoothstep(2.0, 1.75, length(p));
  float dither = (hash(frag + fract(uTime) * 13.0) - 0.5) / 255.0;
  c *= edge;
  c.rgb += dither * c.a;
  fragColor = max(c, vec4(0.0));
}
