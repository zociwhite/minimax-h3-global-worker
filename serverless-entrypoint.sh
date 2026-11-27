#!/bin/bash
# Fast Global-Volume-Safe Serverless Worker Entrypoint for MiniMax H3
# - Symlinks /opt/comfyui-baked -> /workspace/runpod-slim/ComfyUI (no slow cp -a)
# - Mounts /runpod-volume/models read-only via extra_model_paths.yaml
# - No flock, no symlinks into /runpod-volume, no runtime find/sed
set -e

export PATH="/workspace/runpod-slim/ComfyUI/.venv-${VENV_SUFFIX:-cu130}/bin:/opt/comfyui-baked/.venv-${VENV_SUFFIX:-cu130}/bin:$PATH"

PREP_DONE="${PREP_DONE:-/tmp/comfy-prep.done}"
rm -f "$PREP_DONE"

(
    set -e
    trap 'touch "$PREP_DONE"' EXIT

    COMFYUI_DIR="/workspace/runpod-slim/ComfyUI"
    BAKED="/opt/comfyui-baked"

    if [ ! -e "$COMFYUI_DIR/main.py" ]; then
        echo "Linking baked ComfyUI into local container workspace..."
        mkdir -p /workspace/runpod-slim
        rm -rf "$COMFYUI_DIR"
        ln -sfn "$BAKED" "$COMFYUI_DIR"
    fi

    cat > "$COMFYUI_DIR/extra_model_paths.yaml" << 'YAML'
runpod_volume:
  base_path: /runpod-volume/models
  checkpoints: checkpoints
  diffusion_models: diffusion_models
  unet: unet
  loras: loras
  vae: vae
  text_encoders: text_encoders
  clip_projections: clip_projections
  LLM: LLM
  clip: clip
  clip_vision: clip_vision
  vae_approx: vae_approx
  ultralytics_bbox: ultralytics/bbox
  ultralytics_segm: ultralytics/segm
  sams: sams
  upscale_models: upscale_models
YAML
) &

exec python3 /opt/serverless/handler.py
