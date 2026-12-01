#!/bin/zsh
# Build, sign and upload ShabbatApp to App Store Connect.
#
#   scripts/appstore-release.sh            -> next patch version (live 5.0 -> 5.0.1), next build number
#   VERSION=5.1 scripts/appstore-release.sh
#   VERSION=5.1 BUILD=9 scripts/appstore-release.sh
#   DRY_RUN=1 scripts/appstore-release.sh  -> archive + export IPA only, no upload
#
# Signing: automatic, team CORAL STUDIOS LTD (5L534X6Q7F), using the Apple account
# signed in to Xcode (-allowProvisioningUpdates). No passwords in this script.
# Log + IPA land in build/release-<version>-<build>/.
set -euo pipefail

ROOT="${0:A:h:h}"
cd "$ROOT"

TEAM_ID="5L534X6Q7F"
BUNDLE_ID="com.coralstudiosltd.shabbat"
SCHEME="ShabbatApp"
PROJECT="ShabbatApp.xcodeproj"
PBX="$PROJECT/project.pbxproj"

say() { print -P "%F{cyan}==>%f $*"; }
die() { print -P "%F{red}ERROR:%f $*" >&2; exit 1; }

# --- 1. Versions ---------------------------------------------------------
LIVE_VERSION=$(curl -fsS "https://itunes.apple.com/lookup?bundleId=$BUNDLE_ID&country=il" \
  | python3 -c 'import json,sys; r=json.load(sys.stdin)["results"]; print(r[0]["version"] if r else "")' || true)
say "Live on the App Store: ${LIVE_VERSION:-unknown}"

if [[ -z "${VERSION:-}" ]]; then
  [[ -n "$LIVE_VERSION" ]] || die "Live version unknown; pass VERSION=x.y.z"
  VERSION=$(python3 -c 'import sys; p=(sys.argv[1].split(".")+["0","0"])[:3]; p[2]=str(int(p[2])+1); print(".".join(p))' "$LIVE_VERSION")
fi

# New version must be higher than the live one.
if [[ -n "$LIVE_VERSION" ]]; then
  python3 -c 'import sys
v=lambda s:[int(x) for x in s.split(".")]+[0]*(3-len(s.split(".")))
sys.exit(0 if v(sys.argv[1])>v(sys.argv[2]) else 1)' "$VERSION" "$LIVE_VERSION" \
    || die "VERSION $VERSION is not higher than live $LIVE_VERSION"
fi

if [[ -z "${BUILD:-}" ]]; then
  # Highest build number in the project or in any local archive of this app, +1.
  max=$(grep -oE 'CURRENT_PROJECT_VERSION = [0-9]+' "$PBX" | grep -oE '[0-9]+$' | sort -n | tail -1)
  for a in ~/Library/Developer/Xcode/Archives/*/*.xcarchive(N); do
    id=$(/usr/libexec/PlistBuddy -c 'Print :ApplicationProperties:CFBundleIdentifier' "$a/Info.plist" 2>/dev/null || true)
    [[ "$id" == "$BUNDLE_ID" ]] || continue
    b=$(/usr/libexec/PlistBuddy -c 'Print :ApplicationProperties:CFBundleVersion' "$a/Info.plist" 2>/dev/null || echo 0)
    [[ "$b" == <-> ]] && (( b > max )) && max=$b
  done
  BUILD=$(( max + 1 ))
fi
say "Releasing $VERSION ($BUILD)"

# --- 2. Write versions + team into the project (app and widget) ---------
sed -i '' -E \
  -e "s/MARKETING_VERSION = [^;]+;/MARKETING_VERSION = $VERSION;/g" \
  -e "s/CURRENT_PROJECT_VERSION = [^;]+;/CURRENT_PROJECT_VERSION = $BUILD;/g" \
  -e "s/DEVELOPMENT_TEAM = [^;]*;/DEVELOPMENT_TEAM = $TEAM_ID;/g" \
  "$PBX"

OUT="build/release-$VERSION-$BUILD"
mkdir -p "$OUT"
ARCHIVE="$OUT/ShabbatApp.xcarchive"
LOG="$OUT/build.log"
: > "$LOG"

# --- 3. Archive ----------------------------------------------------------
say "Archiving (log: $LOG)"
xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$ARCHIVE" \
  -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGN_STYLE=Automatic \
  archive >> "$LOG" 2>&1 || { tail -40 "$LOG"; die "archive failed"; }

APP="$ARCHIVE/Products/Applications/ShabbatApp.app"
[[ -d "$APP/PlugIns/ShabbatWidgetsExtension.appex" ]] || die "widget extension missing from archive"
got_v=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Info.plist")
got_b=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Info.plist")
[[ "$got_v" == "$VERSION" && "$got_b" == "$BUILD" ]] || die "archive has $got_v ($got_b), expected $VERSION ($BUILD)"
say "Archive OK: $got_v ($got_b), widget embedded"

# --- 4. Export (and upload) ---------------------------------------------
DEST=upload
[[ "${DRY_RUN:-0}" == 1 ]] && DEST=export
cat > "$OUT/ExportOptions.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>$DEST</string>
  <key>teamID</key><string>$TEAM_ID</string>
  <key>signingStyle</key><string>automatic</string>
  <key>uploadSymbols</key><true/>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict></plist>
EOF

say "Exporting ($DEST)"
xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportPath "$OUT/export" \
  -exportOptionsPlist "$OUT/ExportOptions.plist" -allowProvisioningUpdates \
  >> "$LOG" 2>&1 || { tail -40 "$LOG"; die "export/upload failed"; }

# Keep the archive visible in Xcode Organizer too.
ORG=~/Library/Developer/Xcode/Archives/$(date +%F)
mkdir -p "$ORG" && cp -R "$ARCHIVE" "$ORG/ShabbatApp $VERSION ($BUILD).xcarchive"

if [[ "$DEST" == upload ]]; then
  grep -qiE "Upload succeeded|EXPORT SUCCEEDED" "$LOG" || { tail -40 "$LOG"; die "upload result unclear, see $LOG"; }
  say "UPLOADED $VERSION ($BUILD) to App Store Connect. Processing takes ~5-30 min."
else
  say "DRY RUN done: $(ls "$OUT"/export/*.ipa)"
fi
print "VERSION=$VERSION BUILD=$BUILD OUT=$OUT"
