#version 460 core

#include <flutter/runtime_effect.glsl>

// Mandatory engine-provided backdrop texture size (float indices 0, 1)
uniform vec2 u_size;

// Custom iOS 27 Liquid Glass parameters (float indices 2..9)
uniform float u_corner_radius;
uniform float u_refraction;
uniform float u_chromatic;
uniform float u_is_dark;
uniform vec4 u_tint;

// Mandatory engine-provided backdrop sampler
uniform sampler2D u_texture_input;

out vec4 frag_color;

void main() {
  vec2 safeSize = max(u_size, vec2(1.0));
  vec2 uv = FlutterFragCoord().xy / safeSize;

  #ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
  #endif

  // Rounded-rectangle signed distance field in physical pixel coordinates
  vec2 halfSize = safeSize * 0.5;
  vec2 p = (uv - 0.5) * safeSize;
  float r = min(u_corner_radius, min(halfSize.x, halfSize.y));
  vec2 q = abs(p) - (halfSize - vec2(r));
  float dist = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;

  // Outward unit normal for curved meniscus lens refraction
  vec2 grad;
  if (q.x > 0.0 && q.y > 0.0) {
    grad = normalize(q) * sign(p);
  } else if (q.x > q.y) {
    grad = vec2(sign(p.x), 0.0);
  } else {
    grad = vec2(0.0, sign(p.y));
  }

  // Smooth meniscus rim band near glass edges
  float rimWidth = clamp(min(halfSize.x, halfSize.y) * 0.42, 6.0, 26.0);
  float edgeProximity = clamp(1.0 + dist / rimWidth, 0.0, 1.0);
  float lensCurve = edgeProximity * edgeProximity * (3.0 - 2.0 * edgeProximity);

  // Curved glass refraction + subtle prismatic RGB dispersion
  vec2 baseOffset = -grad * (lensCurve * u_refraction) / safeSize;
  vec2 dispOffset = -grad * (lensCurve * lensCurve * u_chromatic) / safeSize;

  vec2 uvR = clamp(uv + baseOffset - dispOffset, vec2(0.002), vec2(0.998));
  vec2 uvG = clamp(uv + baseOffset,              vec2(0.002), vec2(0.998));
  vec2 uvB = clamp(uv + baseOffset + dispOffset, vec2(0.002), vec2(0.998));

  float colR = texture(u_texture_input, uvR).r;
  vec4  colG = texture(u_texture_input, uvG);
  float colB = texture(u_texture_input, uvB).b;
  vec3 refracted = vec3(colR, colG.g, colB);

  // Apple UIVisualEffect vibrancy boost so backdrop colors remain luminous
  float luma = dot(refracted, vec3(0.299, 0.587, 0.114));
  float satBoost = mix(1.14, 1.22, u_is_dark);
  refracted = mix(vec3(luma), refracted, satBoost);

  // Blend translucent glass tint
  vec3 tinted = mix(refracted, u_tint.rgb, u_tint.a);

  // Directional Fresnel specular highlight along top-left & opposite rim
  float topLeftSpec = max(dot(grad, normalize(vec2(-0.62, -0.78))), 0.0);
  float bottomRightSpec = max(dot(grad, normalize(vec2(0.62, 0.78))), 0.0);
  float rimMask = pow(edgeProximity, 3.0);
  float specStrength = (topLeftSpec * 0.44 + bottomRightSpec * 0.16 + 0.07) * rimMask * mix(1.0, 0.52, u_is_dark);

  vec3 finalColor = clamp(tinted + vec3(specStrength), 0.0, 1.0);
  frag_color = vec4(finalColor, 1.0);
}
