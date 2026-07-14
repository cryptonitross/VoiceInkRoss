#!/bin/bash
#
# update.sh — update the VoiceInk fork while keeping the TeamViewer patch.
#
# What it does, in order:
#   1. Fetches the latest upstream VoiceInk code.
#   2. Rebases our `teamviewer-patch` branch on top of it (so the
#      Remote Desktop paste mode + LaunchAtLogin fix are re-applied cleanly).
#   3. Builds the app.
#   4. Installs it to /Applications.
#   5. Signs it with your stable Apple Development certificate, so macOS
#      permissions (Microphone / Accessibility / Input Monitoring) DON'T
#      reset — the whole point of not downloading official releases.
#
# Run it whenever you want to update VoiceInk:
#     cd ~/Desktop/Whisper/voiceink-fork && ./update.sh
#
# DO NOT download the official VoiceInk release — it overwrites the patch
# and resets the signature to ad-hoc, which breaks TeamViewer mode and the
# hotkey permissions. Always update via this script instead.

set -euo pipefail

REPO="/Users/ross/Desktop/Whisper/voiceink-fork"
APP_DEST="/Applications/VoiceInk.app"
PATCH_BRANCH="teamviewer-patch"
ENTITLEMENTS="VoiceInk/VoiceInk.local.entitlements"

cd "$REPO"

echo "==> 1/6  Fetching latest VoiceInk upstream..."
git fetch origin

echo "==> 2/6  Re-applying the TeamViewer patch on top of latest code..."
git checkout "$PATCH_BRANCH"
if ! git rebase origin/main; then
    git rebase --abort
    echo ""
    echo "!! MERGE CONFLICT — upstream changed code the TeamViewer patch touches."
    echo "!! The patch could not be re-applied automatically."
    echo "!! Ask Claude to re-apply the Remote Desktop paste patch manually,"
    echo "!! then run this script again."
    exit 1
fi

echo "==> 3/6  Building (a few minutes on first run; faster after)..."
make local

BUILT_APP=".local-build/Build/Products/Debug/VoiceInk.app"
if [ ! -d "$BUILT_APP" ]; then
    echo "!! Build did not produce $BUILT_APP — aborting."
    exit 1
fi

echo "==> 4/6  Installing to /Applications..."
pkill -9 -x VoiceInk 2>/dev/null || true
sleep 1
rm -rf "$APP_DEST"
ditto "$BUILT_APP" "$APP_DEST"
# Remove the duplicate copy `make local` drops in ~/Downloads — two copies
# with the same bundle ID confuse macOS TCC and break permission grants.
rm -rf "$HOME/Downloads/VoiceInk.app"

echo "==> 5/6  Signing with your stable Apple Development certificate..."
CERT_HASH=$(security find-identity -v -p codesigning \
    | grep "Apple Development" | head -1 | awk '{print $2}')
if [ -z "$CERT_HASH" ]; then
    echo "!! No 'Apple Development' certificate found in your Keychain."
    echo "!! Open Xcode > Settings > Accounts and make sure your Apple ID is"
    echo "!! added so a development certificate is created, then re-run."
    exit 1
fi
codesign --force --deep \
    --sign "$CERT_HASH" \
    --options runtime \
    --entitlements "$ENTITLEMENTS" \
    "$APP_DEST"
echo "    signed with: $(codesign -dvv "$APP_DEST" 2>&1 | grep '^Authority=Apple Development' | head -1)"

echo "==> 6/6  Launching VoiceInk..."
open "$APP_DEST"

echo ""
echo "================================================================"
echo " VoiceInk updated, TeamViewer patch applied, stable signature."
echo ""
echo " Settings that are preserved across updates:"
echo "   • Remote Desktop paste mode (TeamViewer/RDP/VNC)"
echo "   • Right Command hotkey"
echo "   • Auto language detection (RU/EN)"
echo ""
echo " Permissions should NOT need re-granting (stable signature)."
echo " If the hotkey ever stops working after an update, check:"
echo "   System Settings > Privacy & Security > Input Monitoring"
echo "================================================================"
