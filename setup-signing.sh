#!/bin/bash
# Creates a stable, self-signed code-signing identity for Color Drop in a
# dedicated keychain we fully control — so rebuilds keep the same signature and
# macOS doesn't forget the Screen Recording permission. Idempotent.
#
# This is for LOCAL DEVELOPMENT ONLY. The keychain password below guards a
# throwaway signing key, not anything sensitive.
set -euo pipefail
cd "$(dirname "$0")"

IDENTITY="Color Drop Self-Signed"
KCHAIN="$HOME/Library/Keychains/colordrop-codesign.keychain-db"
KPASS="colordrop-local"
P12PASS="colordrop-local"

if security find-identity -v -p codesigning 2>/dev/null | grep -q "$IDENTITY"; then
    echo "Identity '$IDENTITY' already present — nothing to do."
    exit 0
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# 1. Self-signed cert with the codeSigning extended key usage.
cat > "$TMP/openssl.cnf" <<'CNF'
[req]
distinguished_name = dn
x509_extensions = v3
prompt = no
[dn]
CN = Color Drop Self-Signed
[v3]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
CNF

openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
    -keyout "$TMP/key.pem" -out "$TMP/cert.pem" -config "$TMP/openssl.cnf"
# -legacy: macOS's Keychain importer only understands the older PKCS#12 MAC/
# cipher suite; OpenSSL 3 defaults to a newer one it can't verify.
LEGACY=""
if openssl version | grep -q "OpenSSL 3"; then LEGACY="-legacy"; fi
openssl pkcs12 -export $LEGACY -inkey "$TMP/key.pem" -in "$TMP/cert.pem" \
    -out "$TMP/identity.p12" -passout "pass:$P12PASS" -name "$IDENTITY"

# 2. Dedicated keychain we own, so we can set the partition list without the
#    login-keychain password (which would otherwise trigger a GUI prompt).
security create-keychain -p "$KPASS" "$KCHAIN" 2>/dev/null || true
security set-keychain-settings "$KCHAIN"          # no auto-lock timeout
security unlock-keychain -p "$KPASS" "$KCHAIN"

security import "$TMP/identity.p12" -k "$KCHAIN" -P "$P12PASS" -A -T /usr/bin/codesign
security set-key-partition-list -S apple-tool:,apple: -s -k "$KPASS" "$KCHAIN" >/dev/null

# 3. Add to the user's keychain search list so `codesign` can find it by name.
EXISTING=$(security list-keychains -d user | sed 's/[" ]//g')
security list-keychains -d user -s "$KCHAIN" $EXISTING

echo "Created code-signing identity:"
security find-identity -v -p codesigning | grep "$IDENTITY" || true
