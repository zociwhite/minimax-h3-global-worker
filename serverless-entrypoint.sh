#!/bin/bash
# Global-Volume-Safe Serverless Worker Entrypoint for MiniMax H3 (Video + Image)
# - Does NOT use flock or symlinks on /runpod-volume (Global Volume is object-backed)
# - Keeps TensorRT engines & ComfyUI runtime on local container disk (/workspace)
# - Mounts /runpod-volume/models read-only via extra_model_paths.yaml
set -e

export PATH="/workspace/runpod-slim/ComfyUI/.venv-${VENV_SUFFIX:-cu130}/bin:$PATH"

PREP_DONE="${PREP_DONE:-/tmp/comfy-prep.done}"
rm -f "$PREP_DONE"

(
    set -e
    trap 'touch "$PREP_DONE"' EXIT

    COMFYUI_DIR="/workspace/runpod-slim/ComfyUI"
    BAKED="/opt/comfyui-baked"

    if [ ! -f "$COMFYUI_DIR/main.py" ]; then
        echo "Materializing baked ComfyUI into local container workspace..."
        mkdir -p "$COMFYUI_DIR"
        cp -a "$BAKED/." "$COMFYUI_DIR/"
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

    # PyTorch >= 2.6 weights_only=False patch for SAMLoader
    find /usr /opt -name build_sam.py -exec sed -i 's|torch\.load(f)|torch.load(f, weights_only=False)|' {} + || true
) &

exec python3 /opt/serverless/handler.py
