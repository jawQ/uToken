#!/usr/bin/env bash
set -euo pipefail

# 获取脚本目录及项目根路径
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# 加载应用身份属性
source "$SCRIPT_DIR/app-identity.sh"

APP_VERSION="${APP_VERSION:-0.1.0}"
APP_BUILD="${APP_BUILD:-1}"
INSTALL_AFTER_BUILD=false

for arg in "$@"; do
    case "$arg" in
        -i|--install)
            INSTALL_AFTER_BUILD=true
            ;;
    esac
done

BUILD_ROOT="$PROJECT_DIR/.build/app"
APP_BUNDLE="$BUILD_ROOT/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
FRAMEWORKS_DIR="$CONTENTS_DIR/Frameworks"
DIST_DIR="$PROJECT_DIR/dist"
LEGACY_DIST_APP="$DIST_DIR/$APP_NAME.app"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

mkdir -p "$PROJECT_DIR/.build" "$DIST_DIR"

# 构建目录必须在创建 .app 前排除索引，否则 Spotlight 可能抢先注册它。
touch "$PROJECT_DIR/.build/.metadata_never_index"

# 清理由旧打包流程遗留在 dist 下的 .app。发布产物只保留 ZIP 和校验文件。
if [ -d "$LEGACY_DIST_APP" ]; then
    if [ -x "$LSREGISTER" ]; then
        "$LSREGISTER" -u "$LEGACY_DIST_APP" >/dev/null 2>&1 || true
    fi
    rm -rf "$LEGACY_DIST_APP"
fi

cd "$PROJECT_DIR"
echo "==> 正在使用 Swift Package Manager 编译 Release 二进制..."
swift build -c release

BIN_DIR="$(swift build -c release --show-bin-path)"

echo "==> 构建 .app 包目录结构..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR" "$FRAMEWORKS_DIR"

echo "==> 复制二进制文件及依赖框架..."
cp "$BIN_DIR/$BINARY_NAME" "$MACOS_DIR/$BINARY_NAME"

if [ -f "$PROJECT_DIR/Resources/AppIcon.icns" ]; then
    cp "$PROJECT_DIR/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi

# 处理 Sparkle Framework 依赖
SPARKLE_FRAMEWORK_SRC=""
if [ -d "$BIN_DIR/Sparkle.framework" ]; then
    SPARKLE_FRAMEWORK_SRC="$BIN_DIR/Sparkle.framework"
elif [ -d "$PROJECT_DIR/.build/artifacts/sparkle/Sparkle/Sparkle.framework" ]; then
    SPARKLE_FRAMEWORK_SRC="$PROJECT_DIR/.build/artifacts/sparkle/Sparkle/Sparkle.framework"
fi

if [ -n "$SPARKLE_FRAMEWORK_SRC" ] && [ -d "$SPARKLE_FRAMEWORK_SRC" ]; then
    ditto "$SPARKLE_FRAMEWORK_SRC" "$FRAMEWORKS_DIR/Sparkle.framework"
    install_name_tool -add_rpath "@executable_path/../Frameworks" "$MACOS_DIR/$BINARY_NAME" 2>/dev/null || true
fi

echo "==> 生成 Info.plist..."
cat >"$CONTENTS_DIR/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleExecutable</key>
  <string>$BINARY_NAME</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundleIconName</key>
  <string>AppIcon</string>
  <key>CFBundleIdentifier</key>
  <string>$CANONICAL_BUNDLE_ID</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>$APP_NAME</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>$APP_VERSION</string>
  <key>CFBundleVersion</key>
  <string>$APP_BUILD</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>SUAllowsAutomaticUpdates</key>
  <false/>
  <key>SUAutomaticallyUpdate</key>
  <false/>
  <key>SUEnableAutomaticChecks</key>
  <true/>
  <key>SUFeedURL</key>
  <string>$SPARKLE_FEED_URL</string>
  <key>SUPublicEDKey</key>
  <string>$SPARKLE_PUBLIC_ED_KEY</string>
  <key>SUScheduledCheckInterval</key>
  <integer>86400</integer>
  <key>SUSendProfileInfo</key>
  <false/>
  <key>SUVerifyUpdateBeforeExtraction</key>
  <true/>
</dict>
</plist>
PLIST

echo "==> 进行 Ad-Hoc 签名..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "==> 验证 Bundle..."
codesign -v "$APP_BUNDLE"
lipo -info "$MACOS_DIR/$BINARY_NAME" || true

ZIP_PATH="$DIST_DIR/${APP_NAME}-${APP_VERSION}-macos.zip"

echo "==> 打包 Release Zip 包..."
cd "$BUILD_ROOT"
zip -r -y "$ZIP_PATH" "$APP_NAME.app"

cd "$PROJECT_DIR"
shasum -a 256 "$ZIP_PATH" > "$DIST_DIR/SHA256SUMS"

echo "==> 构建成功！"
echo "App 位置: $APP_BUNDLE"
echo "Release Zip: $ZIP_PATH"
echo "SHA256: $(cat "$DIST_DIR/SHA256SUMS")"

if [ "$INSTALL_AFTER_BUILD" = true ]; then
    echo "==> 正在安装到 /Applications/$APP_NAME.app..."
    rm -rf "/Applications/$APP_NAME.app"
    cp -R "$APP_BUNDLE" "/Applications/$APP_NAME.app"
    echo "已成功安装到 /Applications/$APP_NAME.app"
fi
