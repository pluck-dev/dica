#version 460 core
#include <flutter/runtime_effect.glsl>

// 얼굴 보정(브이라인·코): 미는 원 6개 + 코 가로 좁히기.
// a*: (중심x, 중심y [0~1], 반지름 [가로 비율], 0)  b*: (이동x, 이동y [가로 비율], 0, 0)
// nose: (중심x, 중심y, 가로 반지름, 세로 반지름 [가로 비율])  noseK: 세기
uniform vec2 uSize;
uniform vec4 a0;
uniform vec4 b0;
uniform vec4 a1;
uniform vec4 b1;
uniform vec4 a2;
uniform vec4 b2;
uniform vec4 a3;
uniform vec4 b3;
uniform vec4 a4;
uniform vec4 b4;
uniform vec4 a5;
uniform vec4 b5;
uniform vec4 nose;
uniform float noseK;
uniform sampler2D uTex;

out vec4 fragColor;

vec2 push(vec2 p, vec4 a, vec4 b) {
  float r = a.z * uSize.x;
  if (r <= 0.0) return p;
  vec2 c = a.xy * uSize;
  float d = length(p - c) / r;
  if (d >= 1.0) return p;
  float w = 1.0 - d * d;
  w = w * w;
  return p - b.xy * uSize.x * w;
}

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 q = p;
  q = push(q, a0, b0);
  q = push(q, a1, b1);
  q = push(q, a2, b2);
  q = push(q, a3, b3);
  q = push(q, a4, b4);
  q = push(q, a5, b5);
  if (noseK > 0.0 && nose.z > 0.0) {
    vec2 c = nose.xy * uSize;
    vec2 r = nose.zw * uSize.x;
    vec2 d = (q - c) / r;
    float e = dot(d, d);
    if (e < 1.0) {
      float w = (1.0 - e) * (1.0 - e);
      q.x = c.x + (q.x - c.x) * (1.0 + noseK * w);
    }
  }
  vec2 uv = q / uSize;
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  fragColor = texture(uTex, uv);
}
