#!/bin/sh
#
#  use.sh
#  JGSBaseLab
#
#  Created by 梅继高 on 2026/12/23.
#  Copyright © 2026 MeiJiGao. All rights reserved.
#
#  功能说明：切换 JGSBaseLab 引入 JGSourceBase 的方式（framework / pod / spm / source），生成对应工程并完成依赖准备。
#    framework  嵌入 JGSourceBaseSDK/JGSourceBase.xcframework（自动按需构建）
#    spm        通过本地 Swift Package（binaryTarget）引入 JGSourceBaseSDK/JGSourceBase.xcframework（自动按需构建）
#    pod        CocoaPods 引入仓库根目录本地 Pod（podspec 以 vendored_frameworks 引用 JGSourceBaseSDK/JGSourceBase.xcframework，执行 pod install）
#    source     跨工程引用仓库根目录 JGSourceBase.xcodeproj 的 JGSourceBase Target（源码实时编译，与 JGSourceBaseDemo 一致）
#
#  用法：JGSBaseLab/Tools/use.sh [framework|pod|spm|source]
#        不传参数时默认切换到 source（源码实时编译，便于调试 JGSourceBase 源码修改）
#

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LAB_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
REPO_DIR="$(cd "${LAB_DIR}/.." && pwd)"
SDK_XCFRAMEWORK="${REPO_DIR}/JGSourceBaseSDK/JGSourceBase.xcframework"
SDK_BUILDINFO="${REPO_DIR}/JGSourceBaseSDK/JGSourceBase.xcframework.buildinfo"
POD_DIR="${LAB_DIR}/Dependencies/pod"
DEFAULT_MODE="source"

usage() {
    echo "用法: $0 [framework|pod|spm|source]（默认 ${DEFAULT_MODE}）" >&2
    echo "  source     引用 JGSourceBase.xcodeproj / JGSourceBase Target 源码实时编译（默认，实时调试）" >&2
    echo "  framework  嵌入 JGSourceBaseSDK/JGSourceBase.xcframework" >&2
    echo "  spm        本地 Swift Package（binaryTarget）引入" >&2
    echo "  pod        CocoaPods 本地 Pod 引入（vendored_frameworks -> JGSourceBaseSDK/JGSourceBase.xcframework）" >&2
    exit 1
}

MODE="${1:-${DEFAULT_MODE}}"
case "${MODE}" in
    framework|pod|spm|source) ;;
    *) usage ;;
esac

ensure_xcframework() {
    current_xcode="$(xcodebuild -version 2>/dev/null | tr '\n' ' ' | sed 's/[[:space:]]*$//')"
    built_xcode="$(sed -n 's/^XCODE=//p' "${SDK_BUILDINFO}" 2>/dev/null || true)"
    current_hash="$("${SCRIPT_DIR}/build_xcframework.sh" --source-hash 2>/dev/null || true)"
    built_hash="$(sed -n 's/^SOURCE_HASH=//p' "${SDK_BUILDINFO}" 2>/dev/null || true)"
    reason=""
    if [ ! -d "${SDK_XCFRAMEWORK}" ]; then
        echo "[use] 未找到 JGSourceBaseSDK/JGSourceBase.xcframework，先执行构建脚本..."
        reason="missing"
    elif [ "${built_xcode}" != "${current_xcode}" ]; then
        echo "[use] XCFramework 由其它 Xcode 构建（${built_xcode:-unknown}），按当前 Xcode 重新构建（${current_xcode}）..."
        reason="xcode"
    elif [ "${built_hash}" != "${current_hash}" ]; then
        echo "[use] JGSourceBase 源码已变更（Hash ${built_hash:-unknown} -> ${current_hash:-unknown}），重新构建 XCFramework..."
        reason="source"
    fi
    if [ -n "${reason}" ]; then
        "${SCRIPT_DIR}/build_xcframework.sh"
    fi
}

write_project_yml() {
    cat > "${LAB_DIR}/project.yml" <<EOF
# 由 Tools/use.sh 生成（当前引入方式：${MODE}），请勿手动修改。
# 公共配置见 Dependencies/base.yml，当前模式片段见 Dependencies/${MODE}.yml。
include:
  - Dependencies/base.yml
  - Dependencies/${MODE}.yml
EOF
}

generate_project() {
    (cd "${LAB_DIR}" && xcodegen generate --spec project.yml)
}

case "${MODE}" in
    framework)
        ensure_xcframework
        write_project_yml
        generate_project
        echo "[use] 当前为 Framework 模式：JGSourceBaseSDK/JGSourceBase.xcframework"
        echo "[use] 构建：xcodebuild -project \"${LAB_DIR}/JGSBaseLab.xcodeproj\" -scheme JGSBaseLab -configuration Debug -destination 'platform=iOS Simulator,name=iPhone Duo' -derivedDataPath \"${LAB_DIR}/.build/framework/DerivedData\" build"
        ;;
    spm)
        ensure_xcframework
        write_project_yml
        generate_project
        echo "[use] 当前为 SPM 模式：本地 Package（binaryTarget -> JGSourceBaseSDK/JGSourceBase.xcframework）"
        echo "[use] 构建：xcodebuild -project \"${LAB_DIR}/JGSBaseLab.xcodeproj\" -scheme JGSBaseLab -configuration Debug -destination 'platform=iOS Simulator,name=iPhone Duo' -derivedDataPath \"${LAB_DIR}/.build/spm/DerivedData\" build"
        ;;
    pod)
        ensure_xcframework
        mkdir -p "${LAB_DIR}/.build/pod"
        write_project_yml
        generate_project
        (cd "${POD_DIR}" && pod install)
        echo "[use] 当前为 Pod 模式：本地 Pod JGSourceBase（vendored_frameworks -> JGSourceBaseSDK/JGSourceBase.xcframework）"
        echo "[use] 构建：xcodebuild -workspace \"${LAB_DIR}/.build/pod/JGSBaseLab.xcworkspace\" -scheme JGSBaseLab -configuration Debug -destination 'platform=iOS Simulator,name=iPhone Duo' -derivedDataPath \"${LAB_DIR}/.build/pod/DerivedData\" build"
        ;;
    source)
        if [ ! -d "${REPO_DIR}/Pods/Pods.xcodeproj" ]; then
            echo "[use] 未找到根目录 Pods/Pods.xcodeproj，请先在仓库根目录执行 pod install（源码模式依赖根工程 Pods 中的 MBProgressHUD）" >&2
            exit 1
        fi
        write_project_yml
        generate_project
        echo "[use] 当前为 Source 模式：JGSourceBase.xcodeproj / JGSourceBase Target（源码实时编译，修改源码后直接重新运行即可生效）"
        echo "[use] 构建：xcodebuild -project \"${LAB_DIR}/JGSBaseLab.xcodeproj\" -scheme JGSBaseLab -configuration Debug -destination 'platform=iOS Simulator,name=iPhone Duo' -derivedDataPath \"${LAB_DIR}/.build/source/DerivedData\" build"
        ;;
esac
