#!/bin/sh
#
#  update_infoplist_version.sh
#  JGSBaseLab
#
#  Created by 梅继高 on 2026/12/25 20:27.
#  Modified by 梅继高 on 2026/12/25 20:27.
#
#  Copyright © 2026 MeiJiGao. All rights reserved.
#
#  功能说明：编译后脚本，读取 Config/AppVersion.xcconfig（由编译前脚本 update_version_xcconfig.sh 更新）中的 Version / Build，
#  同步写入本次构建产物 Info.plist，使版本号与构建号在本次编译即生效。
#

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
CONFIG_FILE="${PROJECT_DIR}/Config/AppVersion.xcconfig"

if [ -z "${TARGET_BUILD_DIR:-}" ] || [ -z "${INFOPLIST_PATH:-}" ]; then
    echo "[JGSBaseLab] TARGET_BUILD_DIR / INFOPLIST_PATH 未定义，跳过 Info.plist 版本同步" >&2
    exit 0
fi

PLIST="${TARGET_BUILD_DIR}/${INFOPLIST_PATH}"
if [ ! -f "${CONFIG_FILE}" ] || [ ! -f "${PLIST}" ]; then
    echo "[JGSBaseLab] 未找到 ${CONFIG_FILE} 或 ${PLIST}，跳过 Info.plist 版本同步" >&2
    exit 0
fi

VERSION="$(sed -n 's/^[[:space:]]*MARKETING_VERSION[[:space:]]*=[[:space:]]*//p' "${CONFIG_FILE}" | head -n 1 | tr -d '[:space:]')"
BUILD="$(sed -n 's/^[[:space:]]*CURRENT_PROJECT_VERSION[[:space:]]*=[[:space:]]*//p' "${CONFIG_FILE}" | head -n 1 | tr -d '[:space:]')"

if [ -z "${VERSION}" ] || [ -z "${BUILD}" ]; then
    echo "[JGSBaseLab] AppVersion.xcconfig 缺少 MARKETING_VERSION / CURRENT_PROJECT_VERSION，跳过 Info.plist 版本同步" >&2
    exit 0
fi

set_plist_value() {
    if /usr/libexec/PlistBuddy -c "Print :$1" "${PLIST}" >/dev/null 2>&1; then
        /usr/libexec/PlistBuddy -c "Set :$1 $2" "${PLIST}"
    else
        /usr/libexec/PlistBuddy -c "Add :$1 string $2" "${PLIST}"
    fi
}

set_plist_value "CFBundleShortVersionString" "${VERSION}"
set_plist_value "CFBundleVersion" "${BUILD}"

echo "[JGSBaseLab] Synced Info.plist Version=${VERSION} Build=${BUILD} -> ${PLIST}"
