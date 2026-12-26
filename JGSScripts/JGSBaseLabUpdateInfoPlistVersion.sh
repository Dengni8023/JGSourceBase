#!/bin/sh
#
#  JGSBaseLabUpdateInfoPlistVersion.sh
#  JGSBaseLab
#
#  Created by 梅继高 on 2026/12/25 20:27.
#  Modified by 梅继高 on 2026/12/26 00:24.
#
#  Copyright © 2026 MeiJiGao. All rights reserved.
#
#  功能说明：编译后脚本，读取 Config/AppVersion.xcconfig（由编译前脚本 JGSScripts/JGSBaseLabUpdateVersionXcconfig.sh 更新）中的
#  MARKETING_VERSION，同步写入本次构建产物 Info.plist 的 CFBundleShortVersionString，使版本号在本次编译即生效；
#  CFBundleVersion（Build）由后续 postBuild 阶段调用 JGSScripts/JGSModifyAfterCompile.sh 设置为构建产物二进制文件最后修改时间。
#

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
PROJECT_DIR="${REPO_DIR}/JGSBaseLab"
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

if [ -z "${VERSION}" ]; then
    echo "[JGSBaseLab] AppVersion.xcconfig 缺少 MARKETING_VERSION，跳过 Info.plist 版本同步" >&2
    exit 0
fi

if /usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "${PLIST}" >/dev/null 2>&1; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${VERSION}" "${PLIST}"
else
    /usr/libexec/PlistBuddy -c "Add :CFBundleShortVersionString string ${VERSION}" "${PLIST}"
fi

echo "[JGSBaseLab] Synced Info.plist Version=${VERSION} -> ${PLIST}"
