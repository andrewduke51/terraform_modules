#!/usr/bin/env bash
set -euo pipefail

# Keep provider tests small enough for the ARM64 runner.
case "$(uname -m)" in
  aarch64) arch=arm64 ;;
  x86_64) arch=amd64 ;;
  *) echo "Unsupported runner architecture" >&2; exit 1 ;;
esac

version=1.17.3
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
archive="terraform_${version}_linux_${arch}.zip"
curl --fail --silent --show-error --location --retry 3 \
  "https://releases.hashicorp.com/terraform/$version/$archive" -o "$work/$archive"
(cd "$work" && grep -F "  $archive" "$OLDPWD/.circleci/terraform.sha256" | sha256sum --check -)
python3 -m zipfile -e "$work/$archive" "$work"
chmod +x "$work/terraform"
export PATH="$work:$PATH" TF_DATA_DIR="$work/data" CHECKPOINT_DISABLE=1
terraform fmt -check -recursive
terraform -chdir=proxmox/vm init -backend=false -input=false
terraform -chdir=proxmox/vm validate
terraform -chdir=proxmox/vm test
