#!/bin/sh
#
#  JGSBaseLabUpdateVersionXcconfig.sh
#  JGSBaseLab
#
#  Created by 梅继高 on 2026/12/17 23:07.
#  Modified by 梅继高 on 2026/12/26 00:24.
#
#  Copyright © 2026 MeiJiGao. All rights reserved.
#
#  功能说明：编译前脚本，读取 JGSourceBase.xcconfig 的 MARKETING_VERSION 作为应用 Version，
#  同步写入 Config/AppVersion.xcconfig 的 MARKETING_VERSION；应用 Build（CFBundleVersion）
#  由编译后脚本 JGSScripts/JGSModifyAfterCompile.sh 按构建产物二进制文件最后修改时间生成。
#

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
PROJECT_DIR="${REPO_DIR}/JGSBaseLab"
CONFIG_FILE="${PROJECT_DIR}/Config/AppVersion.xcconfig"
JGS_XCCONFIG="${REPO_DIR}/JGSourceBase/JGSourceBase.xcconfig/JGSourceBase.xcconfig"

mkdir -p "${PROJECT_DIR}/Config"

# 1) Version from JGSourceBase.xcconfig MARKETING_VERSION directly (no git; fallback: current value -> 1.0.0)
VERSION=""
if [ -f "${JGS_XCCONFIG}" ]; then
    VERSION="$(sed -n 's/^[[:space:]]*MARKETING_VERSION[[:space:]]*=[[:space:]]*//p' "${JGS_XCCONFIG}" | head -n 1 | tr -d '[:space:]')"
fi

if [ -z "${VERSION}" ] && [ -f "${CONFIG_FILE}" ]; then
    VERSION="$(sed -n 's/^[[:space:]]*MARKETING_VERSION[[:space:]]*=[[:space:]]*//p' "${CONFIG_FILE}" | head -n 1 | tr -d '[:space:]')"
fi

if [ -z "${VERSION}" ]; then
    VERSION="1.0.0"
fi

if [ ! -f "${CONFIG_FILE}" ]; then
    NOW="$(date '+%Y/%m/%d %H:%M')"
    cat > "${CONFIG_FILE}" <<EOF
//
//  AppVersion.xcconfig
//  JGSBaseLab
//
//  Created by 梅继高 on ${NOW}.
//  Modified by 梅继高 on ${NOW}.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：应用 Version 配置（工程级 base configuration），由编译前脚本 JGSScripts/JGSBaseLabUpdateVersionXcconfig.sh 自动更新：MARKETING_VERSION 取 JGSourceBase.xcconfig 的 MARKETING_VERSION；应用 Build（CFBundleVersion）由编译后脚本 JGSScripts/JGSModifyAfterCompile.sh 按构建产物二进制文件最后修改时间生成。
//

MARKETING_VERSION = ${VERSION}
EOF
else
    sed -i '' "s/^MARKETING_VERSION[[:space:]]*=.*/MARKETING_VERSION = ${VERSION}/" "${CONFIG_FILE}"

    # 容错：若文件中缺少对应键则追加
    if ! grep -q '^MARKETING_VERSION[[:space:]]*=' "${CONFIG_FILE}"; then
        printf '\nMARKETING_VERSION = %s\n' "${VERSION}" >> "${CONFIG_FILE}"
    fi
fi

echo "[JGSBaseLab] Version=${VERSION} -> ${CONFIG_FILE}"
