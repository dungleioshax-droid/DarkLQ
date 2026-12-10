#!/bin/sh

set -eu

version=$(./get-version.sh)
archive_path="${DARKSPEED_ARCHIVE_PATH:-$PWD/DarkPubg.xcarchive}"
package_dir="$PWD/packages"
package_path="$package_dir/DarkLQ_${version}.ipa"
temporary_dir=$(mktemp -d)
bridge_entry="$PWD/darksword/DSBridge.mm"
bridge_fragments="
darksword/DSBridgeExploit.inc.mm
darksword/DSBridgeESP.inc.mm
darksword/DSBridgeLienQuan.inc.mm
"

cleanup() {
    rm -rf "$temporary_dir"
}
trap cleanup EXIT INT TERM

verify_bridge_fragments() {
    for relative_path in $bridge_fragments; do
        fragment_path="$PWD/$relative_path"
        include_name=$(basename "$relative_path")
        if [ ! -f "$fragment_path" ]; then
            echo "Missing DSBridge fragment: $relative_path" >&2
            exit 1
        fi
        if ! grep -q "#include \"$include_name\"" "$bridge_entry"; then
            echo "DSBridge.mm does not include $include_name" >&2
            exit 1
        fi
    done
}

verify_bridge_fragments

set -- clean archive \
    -scheme DarkPubg \
    -project DarkPubg.xcodeproj \
    -configuration Release \
    -sdk iphoneos \
    -destination 'generic/platform=iOS' \
    -archivePath "$archive_path" \
    -xcconfig supports/darksword.xcconfig \
    -allowProvisioningUpdates \
    PRODUCT_BUNDLE_IDENTIFIER=dskernel.aov \
    CODE_SIGN_ENTITLEMENTS=supports/entitlements-darksword.plist \
    IPHONEOS_DEPLOYMENT_TARGET=16.0

if [ "${DARKSPEED_UNSIGNED:-0}" = "1" ]; then
    set -- "$@" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO
fi

echo "Building DarkPubg $version"
echo "Using split DSBridge fragments:"
for relative_path in $bridge_fragments; do
    echo "  $relative_path"
done
xcodebuild "$@"

application_path="$archive_path/Products/Applications/DarkPubg.app"
if [ ! -d "$application_path" ]; then
    echo "Archive does not contain DarkPubg.app" >&2
    exit 1
fi

mkdir -p "$temporary_dir/Payload" "$package_dir"
cp -R "$application_path" "$temporary_dir/Payload/DarkPubg.app"
if command -v sips >/dev/null 2>&1 && [ -f "$repo_root/supports/Assets.xcassets/AppIcon.appiconset/AppIcon.jpg" ]; then
    sips -s format png -z 180 180 "$repo_root/supports/Assets.xcassets/AppIcon.appiconset/AppIcon.jpg" --out "$temporary_dir/Payload/DarkPubg.app/icon.png" >/dev/null
fi
rm -f "$package_path"
(cd "$temporary_dir" && /usr/bin/zip -qry "$package_path" Payload)

if [ "${DARKSPEED_UNSIGNED:-0}" = "1" ]; then
    echo "Wrote $package_path (unsigned; sign it before installation)"
else
    echo "Wrote $package_path"
fi
