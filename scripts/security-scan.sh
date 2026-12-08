#!/usr/bin/env bash
# Handspell secret guard. Used two ways:
#   scripts/security-scan.sh           scan what is staged for commit (the pre-commit hook runs this)
#   scripts/security-scan.sh --all     scan every tracked file (CI runs this)
# Exits non-zero, printing file and rule (never the secret itself), if anything looks like a credential.
set -u

mode="${1:-staged}"
if [ "$mode" = "--all" ]; then
  files=$(git ls-files)
  where=""
else
  files=$(git diff --cached --name-only --diff-filter=ACM)
  where="--cached"
fi

fail=0
report() { echo "BLOCKED: $1 -> $2" >&2; fail=1; }

# 1. Files that must never be committed.
while IFS= read -r f; do
  [ -z "$f" ] && continue
  case "$f" in
    *.jks|*.keystore|*.p12|*.pfx|*.pem|*.key|*.pkcs8|*.mobileprovision) report "$f" "signing key / certificate file" ;;
    local.properties|*/local.properties|keystore.properties|*/keystore.properties) report "$f" "local secrets file" ;;
    google-services.json|*/google-services.json|service-account*.json|*/service-account*.json) report "$f" "cloud credentials file" ;;
    .env|.env.*|*/.env|*/.env.*) report "$f" "environment file" ;;
  esac
done <<EOF
$files
EOF

# 2. Credential-shaped text. git grep reads the whole tree in one pass and skips binary files (-I).
patterns=(
  '(^|[^A-Za-z0-9])sk_[A-Za-z0-9_]{20,}|RevenueCat or Stripe secret key'
  'AKIA[0-9A-Z]{16}|AWS access key id'
  'AIza[0-9A-Za-z_-]{35}|Google API key'
  'gh[pousr]_[A-Za-z0-9]{36,}|GitHub token'
  'xox[baprs]-[A-Za-z0-9-]{10,}|Slack token'
  '-----BEGIN (RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----|private key block'
  'storePassword[[:space:]]*=[[:space:]]*"?[^"[:space:]]+|keystore password'
  'keyPassword[[:space:]]*=[[:space:]]*"?[^"[:space:]]+|key password'
)
for entry in "${patterns[@]}"; do
  regex="${entry%|*}"; label="${entry##*|}"   # split on the LAST '|' so a regex may contain alternation
  # shellcheck disable=SC2086
  hits=$(git grep -IlE $where -e "$regex" -- . ':!scripts/security-scan.sh' ':!*.lock' ':!*.csv' 2>/dev/null || true)
  while IFS= read -r f; do
    [ -n "$f" ] && report "$f" "$label"
  done <<EOF
$hits
EOF
done

if [ "$fail" -ne 0 ]; then
  echo "Secret guard failed. Remove the secret (and rotate it if it was ever pushed), or keep it in android/local.properties." >&2
  exit 1
fi
echo "Secret guard: clean."
