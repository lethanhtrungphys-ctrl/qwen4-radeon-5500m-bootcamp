#!/bin/sh
# Run from the root of the patched engine source: sh build-shaders-vk12.sh
# Needs a recent glslc (GL_EXT_integer_dot_product). Set GLSLC to use another one.
set -e
out=build/spv12
mkdir -p "$out"
for f in src/shaders/*.comp; do
  "${GLSLC:-glslc}" --target-env=vulkan1.2 -O -Isrc/shaders "$f" -o "$out/$(basename "$f" .comp).spv"
done
echo "$(ls "$out"/*.spv | wc -l) shaders in $out"
