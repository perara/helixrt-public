# helixrt-public — Dynamic S3 Endpoint & Bootable MicroVM Image Configuration

This standalone public repository hosts the **dynamically updatable runtime configuration** and **S3 bootable guest MicroVM image catalog** consumed by **HelixRT v3** student clients (`macOS`, `Windows`, `Linux`).

Because the core `helixrt` engine is compiled once and distributed to BYOD student laptops, **no S3 endpoints, buckets, regions, CDN mirrors, or course VM image digests are hardcoded in the binary**. Updating any JSON file in `helixrt-public` (via GitHub raw HTTPS, CDN, or a local directory override) steers all clients live without recompiling.

## Repository Layout

- `config/runtime-config.json` (`helixrt.public.runtime/v1`):
  - **`s3_storage.primary`**: Primary S3-compatible endpoint (`endpoint_url`, `region`, `bucket`, `key_prefix`, `addressing_style`: `"path"` or `"virtual_hosted"`, `auth_mode`: `"auto"`, `"public_or_presigned"`, or `"sigv4"`). Works with **AWS S3**, **Cloudflare R2**, **MinIO**, **Garage**, **Ceph RGW**, or any static HTTPS CDN.
  - **`s3_storage.fallback_mirrors`**: Ordered failover mirrors tried automatically if the primary S3 endpoint is unreachable.
  - **`service_endpoints`**: Dynamically updatable URLs for `practicum_grid_api`, `canvas_lms_api`, and `feide_oidc_issuer`.
  - **`refresh_interval_seconds`**: Hot-reload polling interval (`ETag` / `If-None-Match` conditional HTTP `304` or local file `mtime` check).
- `config/images-catalog.json` (`helixrt.public.images/v1`):
  - Bootable guest MicroVM profiles (`kernel`, `initramfs` SVR4 `newc` `.cpio`, optional `rootfs`), each pinned by exact **`sha256`** and **`size_bytes`** so an untrusted or compromised S3 bucket can never boot an unverified guest image.
- `channels/stable.json` & `channels/exam-lockdown.json`:
  - Channel-level overrides allowing exam operations to pin a cohort's `default_image_id` or S3 mirror in a single commit.
- `schema/runtime-config.schema.json`:
  - JSON Schema for automated CI validation before publishing config updates.

## Dynamic Operations Quick Reference

```bash
# Inspect active dynamic config & S3 image catalog
helixrt-v3 images config
helixrt-v3 images list

# Dynamically update S3 endpoint / bucket / region in helixrt-public
helixrt-v3 images config \
  --set-endpoint https://s3.eu-north-1.amazonaws.com \
  --set-bucket helixrt-vm-images \
  --set-region eu-north-1

# Build, upload (S3 PUT SigV4 or local S3), and publish a bootable VM image into images-catalog.json
helixrt-v3 images publish --id hx3-systems-c-rust-x86_64 --toolchain

# Generate a short-lived AWS SigV4 presigned download URL for an image
helixrt-v3 images presign hx3-systems-c-rust-x86_64 --expires-sec 3600

# Pull (with resumable HTTP Range + SHA-256 verification) and boot an S3 image in /dev/kvm
helixrt-v3 images pull hx3-systems-c-rust-x86_64
helixrt-v3 boot-kvm --image hx3-systems-c-rust-x86_64
helixrt-v3 ui --image hx3-systems-c-rust-x86_64
```

> **Security Rule**: Never commit secret S3 keys (`AWS_SECRET_ACCESS_KEY` / `HELIXRT_S3_SECRET_ACCESS_KEY`) to `helixrt-public`. Only public endpoint metadata, presigned URL broker endpoints, and cryptographic SHA-256 image manifests belong in this repository.
