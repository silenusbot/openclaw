# docker buildx bake               — build locally (no push)
# docker buildx bake --push        — build and push to ghcr.io
# OPENCLAW_VERSION=2026.3.8 docker buildx bake --push   — override version

variable "OPENCLAW_VERSION" {
  # Must match the pinned version in the Dockerfile ARG OPENCLAW_BASE.
  # Update both when upgrading the base image.
  default = "2026.3.13-1"
}

variable "REGISTRY" {
  default = "ghcr.io/ericrank/openclaw"
}

target "default" {
  dockerfile = "Dockerfile"
  args = {
    OPENCLAW_BASE = "ghcr.io/openclaw/openclaw:${OPENCLAW_VERSION}"
  }
  tags = [
    "${REGISTRY}:${OPENCLAW_VERSION}",
    "${REGISTRY}:latest"
  ]
  # TrueNAS Scale is x86_64. Building on Apple Silicon uses QEMU emulation —
  # slower but ensures the image runs correctly on TrueNAS.
  platforms = ["linux/amd64"]
}
