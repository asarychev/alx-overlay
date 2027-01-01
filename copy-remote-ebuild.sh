#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 || $# -gt 3 ]]; then
	echo "Usage: $0 <git-url> <category/package> [dest-repo]" >&2
	echo "Example: $0 https://github.com/microcai/gentoo-zh.git net-proxy/hysteria alx-overlay" >&2
	exit 1
fi

SRC_URL="$1"
PKG="$2"
DEST_REPO="${3:-alx}"

DEST_BASE="$(portageq get_repo_path / "$DEST_REPO" 2>/dev/null || true)"
[[ -n "$DEST_BASE" && -d "$DEST_BASE" ]] || { echo "Error: dest repo '$DEST_REPO' not found." >&2; exit 1; }

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --quiet --depth=1 --filter=blob:none --no-checkout "$SRC_URL" "$TMP_DIR"
git -C "$TMP_DIR" sparse-checkout set "$PKG"
git -C "$TMP_DIR" checkout --quiet

SRC_DIR="${TMP_DIR}/${PKG}"
DEST_DIR="${DEST_BASE}/${PKG}"

[[ -d "$SRC_DIR" ]] || { echo "Error: package '$PKG' not found in '$SRC_URL'." >&2; exit 1; }

mkdir -p "$DEST_DIR"
rsync -a --delete "${SRC_DIR}/" "${DEST_DIR}/"
echo "Copied ${SRC_URL} (${PKG}) -> ${DEST_REPO}::${PKG}"

# Check if any inherited eclass exists in the remote overlay's eclass/ tree
remote_eclasses="$(git -C "$TMP_DIR" ls-tree --name-only HEAD eclass/ 2>/dev/null || true)"
if [[ -n "$remote_eclasses" ]]; then
	inherited="$(grep -hE '^[[:space:]]*inherit[[:space:]]+' "${DEST_DIR}"/*.ebuild 2>/dev/null \
		| sed -E 's/^[[:space:]]*inherit[[:space:]]+//' | tr ' ' '\n' | sort -u)"
	for ec in $inherited; do
		if grep -qx "eclass/${ec}.eclass" <<< "$remote_eclasses"; then
			echo "Warning: '${ec}.eclass' is provided by the remote overlay. Fetch it into ${DEST_BASE}/eclass/ if needed." >&2
		fi
	done
fi

# Generate Manifest
shopt -s nullglob
ebuilds=("${DEST_DIR}"/*.ebuild)
shopt -u nullglob

[[ ${#ebuilds[@]} -gt 0 ]] || { echo "Error: no .ebuild files found in ${DEST_DIR}." >&2; exit 1; }

if command -v pkgdev >/dev/null 2>&1; then
	(cd "$DEST_DIR" && pkgdev manifest)
else
	ebuild "${ebuilds[0]}" manifest
fi

echo "Manifest updated for ${DEST_REPO}::${PKG}"

