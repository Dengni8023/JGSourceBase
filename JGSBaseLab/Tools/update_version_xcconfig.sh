#!/bin/sh
#
# update_version_xcconfig.sh
# JGSBaseLab
#
# 编译前同步应用 Version / Build 到 Config/AppVersion.xcconfig（工程级 base configuration）：
# 1. Version（MARKETING_VERSION）：读取 JGSourceBase 的 Git Tag（优先，去除前导 v）；
#    若无 Tag，则回退读取 JGSourceBase/JGSourceBase.xcconfig/JGSourceBase.xcconfig 中的 JGSVersion；
#    仍无法获取时保留 xcconfig 当前值，最后兜底 1.0.0。
# 2. Build（CURRENT_PROJECT_VERSION）：读取系统时间「年月日时分」yyyyMMddHHmm（12 位数字）。
#
# 说明：Xcode 在 Build Phase 执行前已经读取 xcconfig，因此本次改写对下一次构建生效
# （与仓库 JGSScripts/JGSModifyConfigBeforeCompile.sh 的约定一致）；每次编译都会更新该受控文件。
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
    cat > "${CONFIG_FILE}" <<EOF
//  AppVersion.xcconfig
//  JGSBaseLab
//
//  由 Tools/update_version_xcconfig.sh 在编译前自动更新，请勿手工修改。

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
