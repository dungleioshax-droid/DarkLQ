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
if command -v swift >/dev/null 2>&1 && [ -f "$PWD/supports/Assets.xcassets/AppIcon.appiconset/AppIcon.jpg" ]; then
    swift - "$PWD/supports/Assets.xcassets/AppIcon.appiconset/AppIcon.jpg" <<'SWIFT'
import AppKit
import Foundation

let path = CommandLine.arguments[1]
guard let src = NSImage(contentsOfFile: path) else { exit(1) }
let size = NSSize(width: 1024, height: 1024)
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: 1024,
    pixelsHigh: 1024,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!
rep.size = size
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
src.draw(in: NSRect(origin: .zero, size: size), from: .zero, operation: .copy, fraction: 1.0)

let barH: CGFloat = 215.0
NSColor.white.setFill()
NSRect(x: 0, y: 0, width: 1024, height: barH).fill()

NSColor(white: 0.0, alpha: 0.18).setFill()
NSRect(x: 0, y: barH, width: 1024, height: 3).fill()

let font = NSFont.systemFont(ofSize: 136, weight: .heavy)
let attrs: [NSAttributedString.Key: Any] = [
    .font: font,
    .foregroundColor: NSColor.black
]
let title = "DarkSword" as NSString
let tSize = title.size(withAttributes: attrs)
let tRect = NSRect(
    x: (1024.0 - tSize.width) * 0.5,
    y: (barH - tSize.height) * 0.5 + 4.0,
    width: tSize.width,
    height: tSize.height
)
title.draw(in: tRect, withAttributes: attrs)
NSGraphicsContext.restoreGraphicsState()

if let jpg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.95]) {
    try jpg.write(to: URL(fileURLWithPath: path))
}
SWIFT
fi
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
if command -v sips >/dev/null 2>&1 && [ -f "$PWD/supports/Assets.xcassets/AppIcon.appiconset/AppIcon.jpg" ]; then
    sips -s format png -z 180 180 "$PWD/supports/Assets.xcassets/AppIcon.appiconset/AppIcon.jpg" --out "$temporary_dir/Payload/DarkPubg.app/icon.png" >/dev/null
fi
rm -f "$package_path"
(cd "$temporary_dir" && /usr/bin/zip -qry "$package_path" Payload)

if [ "${DARKSPEED_UNSIGNED:-0}" = "1" ]; then
    echo "Wrote $package_path (unsigned; sign it before installation)"
else
    echo "Wrote $package_path"
fi
