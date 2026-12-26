#!/bin/sh
#
#  JGSBuildXCFramework.sh
#  JGSourceBase
#
#  Created by 梅继高 on 2026/12/23.
#  Copyright © 2026 MeiJiGao. All rights reserved.
#
#  功能说明：构建可独立分发的 JGSourceBase.xcframework，供 Framework 直接嵌入与 Swift Package Manager（binaryTarget）使用。
#  构建内容：
#    1. 复用 JGSourceBase.xcodeproj 的 JGSourceBase（动态 framework）与 JGSourceBase.bundle（资源）Target；
#    2. 工程通过 Swift Package Manager 引入 MBProgressHUD 并静态链接合入 JGSourceBase.framework，避免消费端额外引入第三方依赖；
#    3. 将 JGSourceBase.bundle 内嵌到 JGSourceBase.framework 根目录，配合 JGSBaseUtils.resourceBundle 查找；
#    4. 产出 device（arm64）+ simulator（arm64/x86_64）双平台切片到 JGSourceBaseSDK/JGSourceBase.xcframework。
#
#  使用：JGSScripts/JGSBuildXCFramework.sh
#        或在 Xcode 选择 JGSourceBase.xcodeproj 的 BuildFramework Scheme（Aggregate Target）执行
#  环境变量：
#    DEVELOPER_DIR  指定 Xcode（默认当前 xcode-select，可设为 "/Applications/Xcode 26.1.app/Contents/Developer"）
#
#  调阅源码 Hash（不触发构建）：JGSBuildXCFramework.sh --source-hash
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
LAB_DIR="${REPO_DIR}/JGSBaseLab"

# 计算 JGSourceBase 目录全部文件的 SHA-256（路径 + 内容，按路径排序）：
#   1. 忽略 .DS_Store；
#   2. 按路径排序后计算 JGSourceBase 目录全部文件内容的 SHA-256。
source_hash() {
    (
        cd "${REPO_DIR}"
        find JGSourceBase -type f ! -name '.DS_Store' | LC_ALL=C sort | while IFS= read -r path; do
            printf 'FILE:%s\n' "${path}"
            cat "${path}"
            printf '\n'
        done | shasum -a 256 | awk '{print $1}'
    )
}

if [ "${1:-}" = "--source-hash" ]; then
    source_hash
    exit 0
fi

OUTPUT_DIR="${REPO_DIR}/JGSourceBaseSDK/JGSourceBase.xcframework"
WORK_DIR="${LAB_DIR}/.build/xcframework"
XCODEPROJECT="${REPO_DIR}/JGSourceBase.xcodeproj"
SCHEME="JGSourceBase"
CONFIGURATION="Release"

log() {
    echo "[build_xcframework] $*"
}

mkdir -p "${WORK_DIR}"
rm -rf "${WORK_DIR}"/*

build_framework() {
    platform_sdk="$1"
    destination="$2"
    archs="$3"
    derived_data="$4"

    mkdir -p "${derived_data}"
    log "构建 ${SCHEME} (${platform_sdk}, ${archs})"
    xcodebuild \
        -project "${XCODEPROJECT}" \
        -scheme "${SCHEME}" \
        -configuration "${CONFIGURATION}" \
        -sdk "${platform_sdk}" \
        -destination "${destination}" \
        -derivedDataPath "${derived_data}" \
        ARCHS="${archs}" \
        ONLY_ACTIVE_ARCH=NO \
        CODE_SIGNING_ALLOWED=NO \
        CODE_SIGNING_REQUIRED=NO \
        CODE_SIGN_IDENTITY="" \
        ENABLE_USER_SCRIPT_SANDBOXING=NO \
        BUILD_LIBRARY_FOR_DISTRIBUTION=YES \
        build > "${derived_data}/build.log" 2>&1 || {
            echo "[build_xcframework] 构建失败（${platform_sdk}），日志：${derived_data}/build.log" >&2
            tail -n 40 "${derived_data}/build.log" >&2
            exit 1
        }
}

DEVICE_DD="${WORK_DIR}/DerivedData-device"
SIM_DD="${WORK_DIR}/DerivedData-simulator"
build_framework "iphoneos" "generic/platform=iOS" "arm64" "${DEVICE_DD}"
build_framework "iphonesimulator" "generic/platform=iOS Simulator" "arm64 x86_64" "${SIM_DD}"

DEVICE_FW="${DEVICE_DD}/Build/Products/${CONFIGURATION}-iphoneos/JGSourceBase.framework"
DEVICE_BUNDLE="${DEVICE_DD}/Build/Products/${CONFIGURATION}-iphoneos/JGSourceBase.bundle"
SIM_FW="${SIM_DD}/Build/Products/${CONFIGURATION}-iphonesimulator/JGSourceBase.framework"
SIM_BUNDLE="${SIM_DD}/Build/Products/${CONFIGURATION}-iphonesimulator/JGSourceBase.bundle"

for fw in "${DEVICE_FW}" "${SIM_FW}"; do
    if [ ! -d "${fw}" ]; then
        echo "[build_xcframework] 未找到 framework 产物：${fw}" >&2
        exit 1
    fi
done

# 内嵌资源 bundle 到 framework，清理构建产物中的临时签名信息
embed_bundle() {
    framework_path="$1"
    bundle_path="$2"
    if [ ! -d "${bundle_path}" ]; then
        echo "[build_xcframework] 未找到资源 bundle 产物：${bundle_path}" >&2
        exit 1
    fi
    rm -rf "${framework_path}/JGSourceBase.bundle"
    cp -R "${bundle_path}" "${framework_path}/JGSourceBase.bundle"
    rm -rf "${framework_path}/JGSourceBase.bundle/_CodeSignature" "${framework_path}/_CodeSignature"
}
embed_bundle "${DEVICE_FW}" "${DEVICE_BUNDLE}"
embed_bundle "${SIM_FW}" "${SIM_BUNDLE}"

# 确认 MBProgressHUD 已静态合入，不残留动态依赖
for fw in "${DEVICE_FW}" "${SIM_FW}"; do
    if otool -L "${fw}/JGSourceBase" | grep -q "MBProgressHUD"; then
        echo "[build_xcframework] ${fw} 仍存在 MBProgressHUD 动态依赖" >&2
        otool -L "${fw}/JGSourceBase" >&2
        exit 1
    fi
done

rm -rf "${OUTPUT_DIR}"
mkdir -p "$(dirname "${OUTPUT_DIR}")"
log "生成 XCFramework -> ${OUTPUT_DIR}"
xcodebuild -create-xcframework \
    -framework "${DEVICE_FW}" \
    -framework "${SIM_FW}" \
    -output "${OUTPUT_DIR}" >/dev/null

# 记录构建所用 Xcode 与源码 Hash，供 JGSBaseLabUse.sh 判断是否需要重新构建（Swift 二进制模块不保证向旧编译器前向兼容；源码变更后产物需同步）
XCODE_INFO="$(xcodebuild -version 2>/dev/null | tr '\n' ' ' | sed 's/[[:space:]]*$//')"
SDK_INFO="$(xcrun --sdk iphoneos --show-sdk-version 2>/dev/null || true)"
SOURCE_HASH="$(source_hash)"
printf 'XCODE=%s\nSDK=%s\nSOURCE_HASH=%s\n' "${XCODE_INFO}" "${SDK_INFO}" "${SOURCE_HASH}" > "${REPO_DIR}/JGSourceBaseSDK/JGSourceBase.xcframework.buildinfo"

log "构建完成："
log "  ${OUTPUT_DIR}"
log "  slices: $(ls "${OUTPUT_DIR}" | tr '\n' ' ')"
log "  source hash: ${SOURCE_HASH}"
