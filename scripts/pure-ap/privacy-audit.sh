#!/usr/bin/env bash
# Generic automated privacy & repository hygiene check before pushing commits or releases.
# Scans custom/modified text files, tracked filenames, and git commit metadata for
# accidental secrets, private keys, Wi-Fi passwords, local-only paths, or stray QR codes.
set -euo pipefail

BASE_REF="${1:-475b6b67ca1267cfeeb3ece414b2bd6d2530a1e1}"
FAIL=0

SECRET_PATTERN='(BEGIN (OPENSSH|RSA|EC|DSA|PGP) PRIVATE KEY|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}|[a-zA-Z0-9._%+-]+@local\b)'
LOCAL_PATH_PATTERN='(^|[[:space:]"'"'"'])(/home/[a-zA-Z0-9_-]+/|/Users/[a-zA-Z0-9_-]+/)'
WIFI_CRED_PATTERN="(option[[:space:]]+(key|sae_password|password)[[:space:]]+['\"][^'\"]+['\"]|wpa_passphrase=)"
STRAY_DONATION_PATTERN='(c6ea388c976395326514814f80d512d5|0ac90d58-ac73-4dc1-b926-276e539e5d0f)'

echo "=== Privacy Audit: scanning git commits since $BASE_REF ==="
COMMIT_HITS=$(git log "${BASE_REF}..HEAD" --format='%H %an <%ae> %cn <%ce> %s %b' | grep -E "$SECRET_PATTERN|$LOCAL_PATH_PATTERN" || true)
if [[ -n "$COMMIT_HITS" ]]; then
  echo "[FAIL] Sensitive pattern found in git commit metadata:" >&2
  echo "$COMMIT_HITS" >&2
  FAIL=1
else
  echo "[PASS] Git commit authors, emails, and messages are clean"
fi

echo "=== Privacy Audit: scanning changed/added text files since $BASE_REF ==="
CHANGED_FILES=$(git diff --name-only --diff-filter=ACMR "${BASE_REF}..HEAD" || true)
FILE_HITS=""
if [[ -n "$CHANGED_FILES" ]]; then
  while IFS= read -r f; do
    [[ -f "$f" ]] || continue
    [[ "$f" == "scripts/pure-ap/privacy-audit.sh" ]] && continue
    # Upstream OpenWrt mbedtls patch header quotes an upstream GCC log path (/home/db/owrt/)
    [[ "$f" == "package/libs/mbedtls/patches/102-fix-arm32-build-error-against-GCC-15.3.patch" ]] && continue
    hit=$(grep -InE "$SECRET_PATTERN|$LOCAL_PATH_PATTERN|$STRAY_DONATION_PATTERN" "$f" || true)
    if [[ "$f" == files/* ]]; then
      whit=$(grep -IniE "$WIFI_CRED_PATTERN" "$f" || true)
      [[ -n "$whit" ]] && hit="${hit:+$hit$'\n'}$whit"
    fi
    if [[ -n "$hit" ]]; then
      FILE_HITS+="$f:\n$hit\n"
    fi
  done <<< "$CHANGED_FILES"
fi

if [[ -n "$FILE_HITS" ]]; then
  echo -e "[FAIL] Sensitive pattern found in changed files:\n$FILE_HITS" >&2
  FAIL=1
else
  echo "[PASS] Zero sensitive strings in all changed/added files"
fi

echo "=== Privacy Audit: checking forbidden private or stray QR files ==="
FORBIDDEN=$(git ls-files | grep -iE '(^files/.*(wireless|shadow|passwd|dropbear_.*_key|authorized_keys)|id_ed25519|id_rsa|\.env$|credentials|c6ea388c976395326514814f80d512d5)' || true)
if [[ -n "$FORBIDDEN" ]]; then
  echo "[FAIL] Forbidden private or stray file tracked in git:" >&2
  echo "$FORBIDDEN" >&2
  FAIL=1
else
  echo "[PASS] Zero private files or stray QR images tracked in repository"
fi

(( FAIL == 0 ))
echo "=== PRIVACY AUDIT PASSED (100% CLEAN) ==="
