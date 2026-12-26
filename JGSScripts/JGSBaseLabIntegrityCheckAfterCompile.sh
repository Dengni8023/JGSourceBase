#!/bin/sh
#
#  JGSBaseLabIntegrityCheckAfterCompile.sh
#  JGSBaseLab
#
#  Created by 梅继高 on 2026/12/25.
#  Copyright © 2026 MeiJiGao. All rights reserved.
#
#  功能说明：资源打包结束后的构建阶段脚本（参考 JGSScripts/JGSDemoIntegrityCheckAfterCompile.sh）。
#  执行构建产物内 JGSourceBase.bundle 中的 JGSIntegrityCheckRecordResourcesHash.sh，
#  对 .app 资源文件生成 Hash 记录（JGSBaseLab.app/JGSAppIntegrityCheckFile.json），供运行期完整性校验使用。
#  四种引入方式下 JGSourceBase.bundle 位置不同，脚本自动查找：
#    Framework / Pod / SPM：JGSBaseLab.app/Frameworks/JGSourceBase.framework/JGSourceBase.bundle
#    Source：JGSBaseLab.app/JGSourceBase.bundle
#  要求：在版本与构建号同步脚本 JGSScripts/JGSBaseLabUpdateInfoPlistVersion.sh、JGSScripts/JGSModifyAfterCompile.sh 之后执行（确保记录的是已同步 Version/Build 的 Info.plist），
#        且在 Code Sign 之前执行（生成的记录文件随应用一起签名）。
#

set -eu

if [ -z "${TARGET_BUILD_DIR:-}" ] || [ -z "${PRODUCT_NAME:-}" ]; then
    echo "[JGSBaseLab] TARGET_BUILD_DIR / PRODUCT_NAME 未定义，跳过完整性校验资源 Hash 记录" >&2
    exit 0
fi

APP_DIR="${TARGET_BUILD_DIR}/${PRODUCT_NAME}.app"
RECORD_SCRIPT_NAME="JGSIntegrityCheckRecordResourcesHash.sh"
RECORD_RESULT_NAME="JGSAppIntegrityCheckFile.json"

if [ ! -d "${APP_DIR}" ]; then
    echo "[JGSBaseLab] 未找到构建产物 ${APP_DIR}，跳过完整性校验资源 Hash 记录" >&2
    exit 0
fi

RECORD_SCRIPT=""
for candidate in \
    "${APP_DIR}/Frameworks/JGSourceBase.framework/JGSourceBase.bundle/${RECORD_SCRIPT_NAME}" \
    "${APP_DIR}/JGSourceBase.bundle/${RECORD_SCRIPT_NAME}"
do
    if [ -f "${candidate}" ]; then
        RECORD_SCRIPT="${candidate}"
        break
    fi
done

if [ -z "${RECORD_SCRIPT}" ]; then
    RECORD_SCRIPT="$(find "${APP_DIR}" -name "${RECORD_SCRIPT_NAME}" -type f 2>/dev/null | head -n 1 || true)"
fi

if [ -z "${RECORD_SCRIPT}" ] || [ ! -f "${RECORD_SCRIPT}" ]; then
    echo "[JGSBaseLab] 未找到 ${RECORD_SCRIPT_NAME}，跳过完整性校验资源 Hash 记录" >&2
    exit 0
fi

echo "[JGSBaseLab] AfterCompile: 执行应用完整性校验-记录资源文件Hash脚本"
echo "[JGSBaseLab] ${RECORD_SCRIPT}"

# 记录脚本通过 BUILT_PRODUCTS_DIR/${PRODUCT_NAME}.app 定位应用包，显式对齐当前构建产物；
# 使用 /bin/sh 直接执行，避免修改嵌入式 framework 内文件的权限破坏代码签名。
if ! BUILT_PRODUCTS_DIR="${TARGET_BUILD_DIR}" PRODUCT_NAME="${PRODUCT_NAME}" /bin/sh "${RECORD_SCRIPT}"; then
    echo "[JGSBaseLab] 完整性校验资源 Hash 记录失败" >&2
    exit 1
fi

RECORD_RESULT="${APP_DIR}/${RECORD_RESULT_NAME}"
if [ ! -s "${RECORD_RESULT}" ]; then
    echo "[JGSBaseLab] 未生成完整性校验记录文件 ${RECORD_RESULT}，构建失败" >&2
    exit 1
fi
echo "[JGSBaseLab] 已生成完整性校验记录：${RECORD_RESULT}（$(wc -c < "${RECORD_RESULT}" | tr -d '[:space:]') bytes）"

# 避免脚本泄漏：仅删除 app 根目录 bundle 中的脚本（Source 模式）；
# Framework / Pod / SPM 模式下脚本位于已签名的嵌入式 framework 内，删除会破坏 framework 代码签名，保留不删。
case "${RECORD_SCRIPT}" in
    "${APP_DIR}/JGSourceBase.bundle/"*)
        rm -f "${RECORD_SCRIPT}"
        echo "[JGSBaseLab] 已移除构建产物中的 ${RECORD_SCRIPT_NAME}"
        ;;
    *)
        echo "[JGSBaseLab] ${RECORD_SCRIPT_NAME} 位于已签名 framework 内，保留以保证代码签名有效"
        ;;
esac
