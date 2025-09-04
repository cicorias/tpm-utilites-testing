set -x

echo "# See the TPM character devices (kernel resource manager is /dev/tpmrm0)"
ls -l /dev/tpm*
# Kernel + TSS userspace (tpm2-tools)
#sudo apt update && sudo apt install -y tpm2-tools

echo "# List capability categories"
tpm2_getcap -l

echo "# Show fixed properties (vendor, firmware, TPM2? etc.)"
tpm2_getcap properties-fixed

echo "# Show supported algorithms (RSA, ECC, SHA-256, etc.)"
tpm2_getcap algorithms

echo "# Show supported ECC curves (commonly: nist_p256; often nist_p384 too)"
tpm2_getcap ecc-curves

echo "# (Sanity) grab 16 random bytes from the TPM"
tpm2_getrandom 16 | hexdump -C

