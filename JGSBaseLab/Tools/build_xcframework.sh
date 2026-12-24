#!/bin/sh
#
#  build_xcframework.sh
#  JGSBaseLab
#
#  Created by 梅继高 on 2026/12/23.
#  Copyright © 2026 MeiJiGao. All rights reserved.
#
#  功能说明：构建可独立分发的 JGSourceBase.xcframework，供 Framework 直接嵌入与 Swift Package Manager（binaryTarget）使用。
#  构建内容：
#    1. 复用 JGSourceBase.xcodeproj 的 JGSourceBase（动态 framework）与 JGSourceBase.bundle（资源）Target；
#    2. 将 Pods 中的 MBProgressHUD 静态编译并合入 JGSourceBase.framework，避免消费端额外引入第三方依赖；
#    3. 将 JGSourceBase.bundle 内嵌到 JGSourceBase.framework 根目录，配合 JGSBaseUtils.resourceBundle 查找；
#    4. 产出 device（arm64）+ simulator（arm64/x86_64）双平台切片到 JGSourceBaseSDK/JGSourceBase.xcframework。
#
#  使用：JGSBaseLab/Tools/build_xcframework.sh
#  环境变量：
#    DEVELOPER_DIR  指定 Xcode（默认当前 xcode-select，可设为 "/Applications/Xcode 26.1.app/Contents/Developer"）
#
#  调阅源码 Hash（不触发构建）：build_xcframework.sh --source-hash
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LAB_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
REPO_DIR="$(cd "${LAB_DIR}/.." && pwd)"

# 计算 JGSourceBase 目录全部文件的 SHA-256（路径 + 内容，按路径排序）：
#   1. 忽略 .DS_Store；
#   2. 归一化 JGSourceBase.xcconfig 中由 JGSModifyConfigBeforeCompile.sh 自动写入的提交时间/ID，
#      避免仅构建时间变化导致 Hash 失效。
source_hash() {
    (
        cd "${REPO_DIR}"
        find JGSourceBase -type f ! -name '.DS_Store' | LC_ALL=C sort | while IFS= read -r path; do
            printf 'FILE:%s\n' "${path}"
            case "${path}" in
                JGSourceBase/JGSourceBase.xcconfig/JGSourceBase.xcconfig)
                    awk '!/^JGSLastCommit(Date|Time|ID)[[:space:]]*=/' "${path}"
                    ;;
                *)
                    cat "${path}"
                    ;;
            esac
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
MB_HUD_SRC_DIR="${REPO_DIR}/Pods/MBProgressHUD"
XCODEPROJECT="${REPO_DIR}/JGSourceBase.xcodeproj"
SCHEME="JGSourceBase"
CONFIGURATION="Release"
IOS_MIN_VERSION="15.0"

log() {
    echo "[build_xcframework] $*"
}

if [ ! -f "${MB_HUD_SRC_DIR}/MBProgressHUD.h" ] || [ ! -f "${MB_HUD_SRC_DIR}/MBProgressHUD.m" ]; then
    echo "[build_xcframework] 未找到 Pods/MBProgressHUD 源码，请先在仓库根目录执行 pod install" >&2
    exit 1
fi

mkdir -p "${WORK_DIR}"
rm -rf "${WORK_DIR}"/*

INCLUDE_DIR="${WORK_DIR}/include"
mkdir -p "${INCLUDE_DIR}/MBProgressHUD"
cp "${MB_HUD_SRC_DIR}/MBProgressHUD.h" "${INCLUDE_DIR}/MBProgressHUD/MBProgressHUD.h"

# 静态编译 MBProgressHUD（按平台合并架构）
compile_and_link_static() {
    platform_sdk="$1"
    platform_min_flag="$2"
    output_lib="$3"
    shift 3

    sdk_path="$(xcrun --sdk "${platform_sdk}" --show-sdk-path)"
    object_files=""
    for arch in "$@"; do
        obj_file="${WORK_DIR}/MBProgressHUD-${platform_sdk}-${arch}.o"
        log "编译 MBProgressHUD (${platform_sdk}/${arch})"
        xcrun --sdk "${platform_sdk}" clang \
            -arch "${arch}" \
            "-m${platform_min_flag}-version-min=${IOS_MIN_VERSION}" \
            -isysroot "${sdk_path}" \
            -fobjc-arc -fmodules \
            -Wno-deprecated-declarations \
            -I "${MB_HUD_SRC_DIR}" \
            -c "${MB_HUD_SRC_DIR}/MBProgressHUD.m" \
            -o "${obj_file}"
        object_files="${object_files} ${obj_file}"
    done

    # shellcheck disable=SC2086
    xcrun libtool -static -o "${output_lib}" ${object_files}
}

DEVICE_LIB="${WORK_DIR}/libMBProgressHUD-device.a"
SIM_LIB="${WORK_DIR}/libMBProgressHUD-simulator.a"
compile_and_link_static "iphoneos" "iphoneos" "${DEVICE_LIB}" arm64
compile_and_link_static "iphonesimulator" "ios-simulator" "${SIM_LIB}" arm64 x86_64

# Pods 集成时工程 Link Binary With Libraries 会引用 CocoaPods 生成的空壳聚合 framework
# （Pods_JGSBase_JGSourceBase.framework，仅含 dummy 符号）。独立构建 XCFramework 时不依赖 Pods 工程，
# 这里生成同名空壳 framework 满足链接阶段，实际 MBProgressHUD 通过静态库 -force_load 合入。
create_pods_stub_framework() {
    stub_dir="$1"
    platform_sdk="$2"
    shift 2
    touch "${WORK_DIR}/pods_stub.c"
    fw_dir="${stub_dir}/Pods_JGSBase_JGSourceBase.framework"
    mkdir -p "${fw_dir}"
    objects=""
    sdk_path="$(xcrun --sdk "${platform_sdk}" --show-sdk-path)"
    for arch in "$@"; do
        dylib="${fw_dir}/Pods_JGSBase_JGSourceBase-${arch}"
        xcrun --sdk "${platform_sdk}" clang \
            -dynamiclib -arch "${arch}" \
            -m${platform_min_flag_for_stub}-version-min=${IOS_MIN_VERSION} \
            -isysroot "${sdk_path}" \
            -install_name "@rpath/Pods_JGSBase_JGSourceBase.framework/Pods_JGSBase_JGSourceBase" \
            -o "${dylib}" "${WORK_DIR}/pods_stub.c"
        objects="${objects} ${dylib}"
    done
    # shellcheck disable=SC2086
    lipo -create ${objects} -output "${fw_dir}/Pods_JGSBase_JGSourceBase"
    # shellcheck disable=SC2086
    rm -f ${objects}
}
platform_min_flag_for_stub="iphoneos"
create_pods_stub_framework "${WORK_DIR}/stub-device" "iphoneos" arm64
platform_min_flag_for_stub="ios-simulator"
create_pods_stub_framework "${WORK_DIR}/stub-simulator" "iphonesimulator" arm64 x86_64

build_framework() {
    platform_sdk="$1"
    destination="$2"
    archs="$3"
    static_lib="$4"
    derived_data="$5"
    framework_search_path="$6"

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
        HEADER_SEARCH_PATHS="${INCLUDE_DIR}" \
        FRAMEWORK_SEARCH_PATHS="${framework_search_path}" \
        OTHER_LDFLAGS="-ObjC -Wl,-dead_strip_dylibs -force_load ${static_lib}" \
        build > "${derived_data}/build.log" 2>&1 || {
            echo "[build_xcframework] 构建失败（${platform_sdk}），日志：${derived_data}/build.log" >&2
            tail -n 40 "${derived_data}/build.log" >&2
            exit 1
        }
}

DEVICE_DD="${WORK_DIR}/DerivedData-device"
SIM_DD="${WORK_DIR}/DerivedData-simulator"
build_framework "iphoneos" "generic/platform=iOS" "arm64" "${DEVICE_LIB}" "${DEVICE_DD}" "${WORK_DIR}/stub-device"
build_framework "iphonesimulator" "generic/platform=iOS Simulator" "arm64 x86_64" "${SIM_LIB}" "${SIM_DD}" "${WORK_DIR}/stub-simulator"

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

# 记录构建所用 Xcode 与源码 Hash，供 use.sh 判断是否需要重新构建（Swift 二进制模块不保证向旧编译器前向兼容；源码变更后产物需同步）
XCODE_INFO="$(xcodebuild -version 2>/dev/null | tr '\n' ' ' | sed 's/[[:space:]]*$//')"
SDK_INFO="$(xcrun --sdk iphoneos --show-sdk-version 2>/dev/null || true)"
SOURCE_HASH="$(source_hash)"
printf 'XCODE=%s\nSDK=%s\nSOURCE_HASH=%s\n' "${XCODE_INFO}" "${SDK_INFO}" "${SOURCE_HASH}" > "${REPO_DIR}/JGSourceBaseSDK/JGSourceBase.xcframework.buildinfo"

log "构建完成："
log "  ${OUTPUT_DIR}"
log "  slices: $(ls "${OUTPUT_DIR}" | tr '\n' ' ')"
log "  source hash: ${SOURCE_HASH}"
