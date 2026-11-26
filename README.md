# home-assistant-kasa-tpap

Multi-stage `Dockerfile` that patches the official [Home Assistant](https://github.com/home-assistant/core) container image (`ghcr.io/home-assistant/home-assistant`) with a TPAP-enabled build of `python-kasa` so TP-Link Kasa devices on firmware 1.4.0+ (e.g. HS200) continue working.

Based on the workaround described in [home-assistant/core#194200](https://github.com/home-assistant/core/issues/194200#issuecomment-7152397552).

## Build the Image

Build using the default Home Assistant version (`2026.11.2`):

```bash
docker build -t home-assistant-kasa-tpap:2026.11.2 .
```

## Customize the Home Assistant Tag

Pass `HA_TAG` via `--build-arg` to patch a different Home Assistant release without editing the `Dockerfile`:

```bash
docker build \
  --build-arg HA_TAG=2026.11.3 \
  -t home-assistant-kasa-tpap:2026.11.3 \
  .
```

Or in `compose.yaml`:

```yaml
services:
  homeassistant:
    build:
      context: .
      args:
        HA_TAG: "2026.11.3"
    image: home-assistant-kasa-tpap:2026.11.3
```

## Build Arguments

| Argument | Default | Description |
| :--- | :--- | :--- |
| `HA_TAG` | `2026.11.2` | Home Assistant Core release tag and base Docker image tag |
| `KASA_COMMIT` | `f4dff399016a9daa47316ffb209f6b74a989b6dc` | Commit of `ZeliardM/python-kasa` used to build the TPAP wheel |
| `WHEEL_DIR` | `/opt/tpap_wheels` | Directory inside the container where the built wheel is stored |
