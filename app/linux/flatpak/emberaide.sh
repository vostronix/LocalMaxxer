#!/bin/sh
# Flatpak moves XDG_DATA_HOME into the sandbox. The models stay in the user's
# own data folder, so they are shared with the app outside of Flatpak.
data="${HOST_XDG_DATA_HOME:-$HOME/.local/share}"
if [ -z "${EMBERAIDE_MODELS:-}" ]; then
  EMBERAIDE_MODELS="$data/Emberaide/models"
  # The models from the time when the app was called LocalMaxxer.
  if [ ! -d "$EMBERAIDE_MODELS" ] && [ -d "$data/LocalMaxxer/models" ]; then
    EMBERAIDE_MODELS="$data/LocalMaxxer/models"
  fi
fi
export EMBERAIDE_MODELS

# Without this, Vulkan finds the drivers over two paths and lists every GPU
# twice.
: "${VK_DRIVER_FILES:=/usr/lib/x86_64-linux-gnu/GL/vulkan/icd.d}"
export VK_DRIVER_FILES

exec /app/lib/emberaide/emberaide "$@"
