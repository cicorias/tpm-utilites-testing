#!/usr/bin/env bash
set -euo pipefail

# tpm_info.sh — Inspect Hyper-V vTPM on Ubuntu 24.04 and demo ECC key creation.
# Usage: sudo bash tpm_info.sh [--clear]

CLEAR_TPM=0
if [[ "${1:-}" == "--clear" ]]; then
  CLEAR_TPM=1
fi

need_root() {
  if [[ $EUID -ne 0 ]]; then
    echo "Please run as root (sudo)." >&2
    exit 1
  fi
}

pkg_install() {
  echo "[*] Installing prerequisites..."
  apt-get update -y
  # tpm2-abrmd is optional and not needed on modern kernels using /dev/tpmrm0
  DEBIAN_FRONTEND=noninteractive apt-get install -y tpm2-tools
}

check_devices() {
  echo "[*] Checking TPM character devices..."
  if [[ -e /dev/tpmrm0 ]]; then
    echo "  - Found /dev/tpmrm0 (kernel resource manager) ✔"
  elif [[ -e /dev/tpm0 ]]; then
    echo "  - Found /dev/tpm0 (legacy direct device). Proceeding, but /dev/tpmrm0 is preferred."
  else
    echo "ERROR: No /dev/tpm* found. In Hyper-V, enable 'Trusted Platform Module' for the VM." >&2
    exit 1
  fi
}

print_caps() {
  echo "[*] TPM capability categories:"
  tpm2_getcap -l || true
  echo

  echo "[*] Fixed properties (vendor, firmware, etc.):"
  tpm2_getcap properties-fixed || true
  echo

  echo "[*] Supported algorithms:"
  tpm2_getcap algorithms || true
  echo

  echo "[*] Supported ECC curves:"
  tpm2_getcap ecc-curves || true
  echo
}

demo_random() {
  echo "[*] TPM RNG sample (16 bytes):"
  tpm2_getrandom 16 | hexdump -C || true
  echo
}

maybe_clear() {
  if [[ $CLEAR_TPM -eq 1 ]]; then
    echo "⚠️  WARNING: Clearing TPM will wipe persistent objects and NV state."
    read -r -p "Type 'YES' to continue clearing: " ans
    if [[ "${ans}" == "YES" ]]; then
      echo "[*] Clearing TPM..."
      # Clear with platform hierarchy if possible; otherwise owner hierarchy.
      # One of these typically works in a VM; ignore failure of the other.
      tpm2_clear -C p || true
      tpm2_clear -C o || true
      echo "[*] TPM clear requested. Power cycle may be required on some platforms."
    else
      echo "[*] Skipping TPM clear."
    fi
    echo
  fi
}

demo_ecc_primary() {
  echo "[*] Creating a TPM-resident ECC primary key (owner hierarchy)..."
  # Create a primary object (non-persistent) in the Owner hierarchy using ECC.
  # This proves ECC is supported and working.
  tpm2_createprimary -C o -G ecc -c primary.ctx >/dev/null

  echo "[*] Reading its public area..."
  tpm2_readpublic -c primary.ctx -o primary.pub -f pem >/dev/null

  echo "  - Public key saved to: $(pwd)/primary.pub"
  echo "    (PEM). You can inspect it with:  openssl pkey -pubin -in primary.pub -text -noout"
  echo

  # Clean up the transient handle
  tpm2_flushcontext -t || true
  rm -f primary.ctx
}

main() {
  need_root
  pkg_install
  check_devices
  print_caps
  demo_random
  maybe_clear
  demo_ecc_primary

  echo "[*] Done."
}

main "$@"

