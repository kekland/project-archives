#version 460 core
#include <flutter/runtime_effect.glsl>

uniform sampler2D container_texture;
uniform sampler2D background_texture;
uniform vec2 size;

out vec4 frag_color;

void main() {
  vec2 uv = FlutterFragCoord().xy / size;
  vec4 color = texture(container_texture, uv);

  // if (color.a < 0.1) {
  //   frag_color = vec4(0.0, 0.0, 0.0, 0.0);
  //   return;
  // }

  vec4 normal_dir = vec4(0.0);

  const float SAMPLE_RADIUS = 2.0;
  for (float x = -SAMPLE_RADIUS; x <= SAMPLE_RADIUS; x += 0.25) {
    for (float y = -SAMPLE_RADIUS; y <= SAMPLE_RADIUS; y += 0.25) {
      vec2 offset = vec2(x, y) / size;
      vec4 sample_color = texture(container_texture, uv + offset);

      if (sample_color.a < 0.9) {
        continue;
      }

      normal_dir.xyz += vec3(x * (1.0 - sample_color.a), y * (1.0 - sample_color.a), sample_color.a);
    }
  }

  if (normal_dir == vec4(0.0)) {
    frag_color = vec4(0.0, 0.0, 0.0, 0.0);
    return;
  }

  normal_dir.x *= 8.0;
  normal_dir.y *= 8.0;
  normal_dir.z *= 0.25;
  normal_dir = normalize(normal_dir);

  // Light direction
  vec3 light_dir = normalize(vec3(-0.1, -0.25, 0.001));
  vec4 light_color = vec4(1.0);
  
  // Diffuse lighting
  float diffuse = max(dot(normal_dir.xyz, light_dir), 0.0);
  vec4 diffuse_color = light_color * diffuse;

  // Specular lighting
  vec3 view_dir = normalize(vec3(0.0, 0.0, -1.0));
  vec3 reflect_dir = reflect(-light_dir, normal_dir.xyz);
  float specular = pow(max(dot(view_dir, reflect_dir), 0.0), 32.0);
  vec4 specular_color = light_color * specular;

  // Reflection of background
  vec2 reflection_uv = uv + (normal_dir.xy * 1.0 * (1.0 - normal_dir.z));
  reflection_uv = clamp(reflection_uv, vec2(0.0), vec2(1.0));
  vec4 background_reflection = texture(background_texture, reflection_uv);

  // Combine colors
  frag_color = diffuse_color + specular_color + background_reflection;
  frag_color.a = 1.0;
  frag_color = clamp(frag_color, 0.0, 1.0);
}
