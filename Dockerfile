# Multi-stage Dockerfile to patch Home Assistant with TPAP-enabled python-kasa
# Reference: https://github.com/home-assistant/core/issues/194200#issuecomment-7152397552

ARG HA_TAG=2026.11.2
ARG KASA_COMMIT=f4dff399016a9daa47316ffb209f6b74a989b6dc
ARG WHEEL_DIR=/opt/tpap_wheels

# ------------------------------------------------------------------------------
# Stage 1: Download Home Assistant tplink manifest, build TPAP python-kasa wheel,
#          and patch manifest.json to reference the built wheel.
# ------------------------------------------------------------------------------
FROM python:3.13-slim AS builder

ARG HA_TAG
ARG KASA_COMMIT
ARG WHEEL_DIR

RUN apt-get update \
    && apt-get install -y --no-install-recommends curl jq \
    && rm -rf /var/lib/apt/lists/*

# Step 2: Fetch manifest.json from the matching Home Assistant Core tag
RUN mkdir -p /out/wheels /out/tplink \
    && curl -fsSL "https://github.com/home-assistant/core/archive/refs/tags/${HA_TAG}.tar.gz" \
        | tar -xz -C /tmp "core-${HA_TAG}/homeassistant/components/tplink/manifest.json" \
    && cp "/tmp/core-${HA_TAG}/homeassistant/components/tplink/manifest.json" /out/tplink/manifest.json

# Step 3: Build the python-kasa wheel with TPAP support
RUN python3 -m pip wheel --no-deps -w /out/wheels \
        "https://github.com/ZeliardM/python-kasa/archive/${KASA_COMMIT}.zip" \
    && ls -la /out/wheels

# Step 4: Patch manifest.json to point at the built wheel inside the container
RUN set -eu; \
    WHEEL_FILE="$(basename /out/wheels/python_kasa-*.whl)"; \
    jq --arg ver "${HA_TAG}-tpap1" \
       --arg req "python-kasa[speedups] @ file://${WHEEL_DIR}/${WHEEL_FILE}" \
       '.version = $ver | .requirements = [$req]' \
       /out/tplink/manifest.json > /out/tplink/manifest.json.tmp; \
    mv /out/tplink/manifest.json.tmp /out/tplink/manifest.json; \
    jq '{version, requirements}' /out/tplink/manifest.json

# ------------------------------------------------------------------------------
# Stage 2: Patch the official Home Assistant image with the wheel and manifest
# ------------------------------------------------------------------------------
FROM ghcr.io/home-assistant/home-assistant:${HA_TAG}

ARG WHEEL_DIR

COPY --from=builder /out/wheels/ ${WHEEL_DIR}/
COPY --from=builder /out/tplink/manifest.json /usr/src/homeassistant/homeassistant/components/tplink/manifest.json

# Pre-install the patched wheel (and any new dependencies such as ecdsa)
RUN uv pip install --reinstall-package python-kasa ${WHEEL_DIR}/python_kasa-*.whl
