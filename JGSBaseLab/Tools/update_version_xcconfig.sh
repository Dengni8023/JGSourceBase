#!/bin/sh
#
#  update_version_xcconfig.sh
#  JGSBaseLab
#
#  Created by 梅继高 on 2026/12/17 23:07.
#  Modified by 梅继高 on 2026/12/17 23:07.
#
#  Copyright © 2026 MeiJiGao. All rights reserved.
#
#  功能说明：编译前脚本，读取 JGSourceBase 最新 Tag/JGSVersion 作为 Version、系统年月日时分作为 Build，并同步写入 Config/AppVersion.xcconfig。
#

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
REPO_DIR="$(cd "${PROJECT_DIR}/.." && pwd)"
CONFIG_FILE="${PROJECT_DIR}/Config/AppVersion.xcconfig"
JGS_XCCONFIG="${REPO_DIR}/JGSourceBase/JGSourceBase.xcconfig/JGSourceBase.xcconfig"

mkdir -p "${PROJECT_DIR}/Config"

# 1) Version from JGSourceBase tag (or JGSVersion fallback)
VERSION=""
if command -v git >/dev/null 2>&1; then
    TAG="$(git -C "${REPO_DIR}" describe --tags --abbrev=0 --match '[0-9]*' 2>/dev/null || true)"
    TAG="${TAG#v}"
    if [ -n "${TAG}" ]; then
        VERSION="${TAG}"
    fi
fi

if [ -z "${VERSION}" ] && [ -f "${JGS_XCCONFIG}" ]; then
    VERSION="$(sed -n 's/^[[:space:]]*JGSVersion[[:space:]]*=[[:space:]]*//p' "${JGS_XCCONFIG}" | head -n 1 | tr -d '[:space:]')"
fi

if [ -z "${VERSION}" ] && [ -f "${CONFIG_FILE}" ]; then
    VERSION="$(sed -n 's/^[[:space:]]*MARKETING_VERSION[[:space:]]*=[[:space:]]*//p' "${CONFIG_FILE}" | head -n 1 | tr -d '[:space:]')"
fi

if [ -z "${VERSION}" ]; then
    VERSION="1.0.0"
fi

# 2) Build from system local time: year month day hour minute
BUILD="$(date '+%Y%m%d%H%M')"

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
//  功能说明：应用 Version / Build 统一配置（工程级 base configuration），由编译前脚本 Tools/update_version_xcconfig.sh 自动更新：MARKETING_VERSION 取 JGSourceBase 最新 Git Tag（无 Tag 回退 JGSVersion），CURRENT_PROJECT_VERSION 取编译时系统时间 yyyyMMddHHmm。
//

MARKETING_VERSION = ${VERSION}
CURRENT_PROJECT_VERSION = ${BUILD}
EOF
else
    sed -i '' "s/^MARKETING_VERSION[[:space:]]*=.*/MARKETING_VERSION = ${VERSION}/" "${CONFIG_FILE}"
    sed -i '' "s/^CURRENT_PROJECT_VERSION[[:space:]]*=.*/CURRENT_PROJECT_VERSION = ${BUILD}/" "${CONFIG_FILE}"

    # 容错：若文件中缺少对应键则追加
    if ! grep -q '^MARKETING_VERSION[[:space:]]*=' "${CONFIG_FILE}"; then
        printf '\nMARKETING_VERSION = %s\n' "${VERSION}" >> "${CONFIG_FILE}"
    fi
    if ! grep -q '^CURRENT_PROJECT_VERSION[[:space:]]*=' "${CONFIG_FILE}"; then
        printf 'CURRENT_PROJECT_VERSION = %s\n' "${BUILD}" >> "${CONFIG_FILE}"
    fi
fi

echo "[JGSBaseLab] Version=${VERSION} Build=${BUILD} -> ${CONFIG_FILE}"
