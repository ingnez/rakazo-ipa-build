#!/usr/bin/env bash
# Builds an unsigned .ipa of the open-source Pi Bot iOS client (github.com/w01fb0ss/PiBot),
# following apps/mobile/docs/ios-build.zh-CN.md: the free-account switches stay off
# (PIBOT_IOS_PUSH=0, PIBOT_IOS_SHARE_EXTENSION=0), expo prebuild regenerates ios/ from
# app.config.ts, and a Release xcodebuild with signing disabled produces the .app whose JS
# bundle is main.jsbundle. Payload/ becomes the .ipa.
#
# The dispatcher only checks this branch out and calls this script, so a change here needs no
# workflow edit (the repository owner's GitHub App cannot write workflow files).
#
# Output: $HERE/PiBot-unsigned.ipa (the deliverable) and $HERE/Rakazo-unsigned.ipa, a byte copy at
# the path this branch's workflow uploads as the "rakazo-ultimate-ipa" artifact.
set -euxo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PIBOT_REPO="https://github.com/w01fb0ss/PiBot.git"
PIBOT_COMMIT="ce74540083762a8ebbed4b1d8a7450fe6ec1ceab" # main, 2026-12-08T03:33:53Z, v0.2.0
export CI=1
export EXPO_NO_TELEMETRY=1
export PIBOT_IOS_PUSH=0
export PIBOT_IOS_SHARE_EXTENSION=0

echo "host: $(uname -sm)  xcode: $(xcodebuild -version | tr '\n' ' ')"

# Node 22.12+/24/26 per the repository's engines field and .nvmrc (26.11.1).
need_node=1
if command -v node >/dev/null 2>&1; then
  if node -e 'const [a,b]=process.versions.node.split(".").map(Number);process.exit((a===22&&b>=12)||a===24||a>=26?0:1)'; then
    need_node=0
    echo "node $(node --version) from PATH"
  fi
fi
if [ "$need_node" = 1 ]; then
  case "$(uname -m)" in
    arm64) arch=darwin-arm64 ;;
    *) arch=darwin-x64 ;;
  esac
  tarball=$(curl -fsSL https://nodejs.org/dist/latest-v24.x/SHASUMS256.txt |
    grep -o "node-v[0-9.]*-${arch}\.tar\.gz" | head -1)
  echo "installing $tarball (system node was missing or too old)"
  curl -fsSL "https://nodejs.org/dist/latest-v24.x/${tarball}" -o /tmp/pibot-node.tar.gz
  mkdir -p "$HOME/pibot-tools/node"
  tar -xzf /tmp/pibot-node.tar.gz -C "$HOME/pibot-tools/node" --strip-components=1
  export PATH="$HOME/pibot-tools/node/bin:$PATH"
  node --version
fi

npm i -g pnpm@12.18.0
pnpm --version

cd "$HERE"
rm -rf src
git clone --depth 1 "$PIBOT_REPO" src
cd src
if [ "$(git rev-parse HEAD)" != "$PIBOT_COMMIT" ]; then
  echo "main moved; fetching the pinned commit $PIBOT_COMMIT"
  git fetch --depth 1 origin "$PIBOT_COMMIT"
  git checkout --detach FETCH_HEAD
fi
git log -1 --format='pibot %H %ci %s'

test -f apps/mobile/docs/ios-build.zh-CN.md
test -f apps/mobile/app.config.ts

pnpm install --frozen-lockfile

cd apps/mobile
pnpm exec expo prebuild --platform ios --clean --no-install

# prebuild names the project after expo.name ("Pi Bot" -> PiBot); assert what we will build.
test -d ios
ls -la ios
if [ ! -d ios/PiBot.xcodeproj ]; then
  echo "::error::prebuild did not create ios/PiBot.xcodeproj"
  find ios -maxdepth 1 -name '*.xcodeproj'
  exit 1
fi
test -f ios/PiBot/Info.plist || { echo "::error::prebuild did not write ios/PiBot/Info.plist"; exit 1; }
# The free-account build must not carry push or the share extension (both need a paid team).
if grep -q 'aps-environment' ios/PiBot/PiBot.entitlements 2>/dev/null; then
  echo "::error::push entitlement present; PIBOT_IOS_PUSH must stay 0"
  exit 1
fi

cd ios
pod install || pod install --repo-update

WORKSPACE="$(ls -d ./*.xcworkspace | head -1)"
echo "workspace: $WORKSPACE"
xcodebuild -list -workspace "$WORKSPACE"

# Expo's module scan has a hard timeout a loaded runner can miss; a retry is incremental.
for attempt in 1 2 3; do
  xcodebuild -workspace "$WORKSPACE" -scheme PiBot -configuration Release \
    -destination 'generic/platform=iOS' -derivedDataPath build \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
    build 2>&1 | tee "$HERE/xcodebuild.log" && break
  [ "$attempt" = 3 ] && exit 1
  echo "xcodebuild attempt $attempt failed; retrying"
done

APP="$(ls -d build/Build/Products/Release-iphoneos/*.app | head -1)"
echo "app: $APP"
test -d "$APP"
test -f "$APP/Info.plist"
test -f "$APP/main.jsbundle"

rm -rf Payload && mkdir -p Payload
cp -R "$APP" Payload/
zip -qry "$HERE/PiBot-unsigned.ipa" Payload
cp "$HERE/PiBot-unsigned.ipa" "$HERE/Rakazo-unsigned.ipa"

cd "$HERE"
ls -lh PiBot-unsigned.ipa
unzip -t PiBot-unsigned.ipa > /dev/null
{
  echo "=== Pi Bot unsigned iOS build ==="
  echo "source: $PIBOT_REPO @ $(git -C "$HERE/src" rev-parse HEAD)"
  echo "ipa: PiBot-unsigned.ipa  $(stat -f%z PiBot-unsigned.ipa) bytes"
  echo "sha256: $(shasum -a 256 PiBot-unsigned.ipa | cut -d' ' -f1)"
  echo "app binary: $(ls -lh "$APP/PiBot" | awk '{print $5}')"
  echo "main.jsbundle: $(ls -lh "$APP/main.jsbundle" | awk '{print $5}')"
  IPA_PLIST="$(mktemp -d)"
  unzip -q -o PiBot-unsigned.ipa 'Payload/*.app/Info.plist' -d "$IPA_PLIST"
  PLIST="$(ls "$IPA_PLIST"/Payload/*.app/Info.plist)"
  for key in CFBundleIdentifier CFBundleName CFBundleDisplayName CFBundleShortVersionString \
    CFBundleVersion MinimumOSVersion UIDeviceFamily; do
    printf '%s = %s\n' "$key" "$(/usr/libexec/PlistBuddy -c "Print :$key" "$PLIST" 2>/dev/null || echo '(absent)')"
  done
  ls "$IPA_PLIST"/Payload/*.app/_CodeSignature 2>/dev/null || echo "signature: none (unsigned, as intended)"
  echo "=== end ==="
} | tee -a "$HERE/xcodebuild.log"
