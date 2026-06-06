#!/bin/bash

# Exit immediately if a command exits with a non-zero status
set -e

echo "=== Starting Metal Shader Compilation ==="

# Define paths
WORKSPACE_DIR="/Users/otto/Programming/llama_mlx"
CHECKOUT_DIR="${WORKSPACE_DIR}/.build/checkouts/mlx-swift/Source/Cmlx/mlx-generated/metal"
TEMP_DIR="${WORKSPACE_DIR}/.build/metal_temp"

if [ ! -d "${CHECKOUT_DIR}" ]; then
  echo "Error: MLX checkout Metal source directory not found at:"
  echo "  ${CHECKOUT_DIR}"
  echo "Please ensure you have run 'swift build' or resolved package dependencies first."
  exit 1
fi

# Clean/Recreate temporary folder
rm -rf "${TEMP_DIR}"
mkdir -p "${TEMP_DIR}"

# Compile metal files
echo "Compiling Metal source files to AIR..."
METAL_FILES=$(find "${CHECKOUT_DIR}" -name "*.metal")

for file in ${METAL_FILES}; do
  filename=$(basename "$file" .metal)
  echo "  - Compiling ${filename}.metal"
  xcrun -sdk macosx metal -c \
    -target air64-apple-macos14.0 \
    -fmetal-math-mode=fast \
    -fmetal-math-fp32-functions=fast \
    -I "${CHECKOUT_DIR}" \
    "$file" \
    -o "${TEMP_DIR}/${filename}.air"
done

# Package into mlx.metallib
echo "Linking AIR files into mlx.metallib..."
xcrun -sdk macosx metallib "${TEMP_DIR}"/*.air -o "${TEMP_DIR}/mlx.metallib"

# Helper function to place the library
place_library() {
  local target_dir="$1"
  if [ -d "${target_dir}" ]; then
    echo "Copying mlx.metallib to ${target_dir}/"
    cp "${TEMP_DIR}/mlx.metallib" "${target_dir}/"
  else
    echo "Directory ${target_dir} does not exist yet (skipping copy)."
  fi
}

# Copy to debug and release destinations
place_library "${WORKSPACE_DIR}/.build/debug"
place_library "${WORKSPACE_DIR}/.build/release"
place_library "${WORKSPACE_DIR}/.build/arm64-apple-macosx/debug"
place_library "${WORKSPACE_DIR}/.build/arm64-apple-macosx/release"

# Clean up
rm -rf "${TEMP_DIR}"

echo "=== Metal Shader Compilation Completed Successfully! ==="
