#!/bin/sh
###
 # @Author: 梅继高
 # @Date: 2022-06-08 18:16:38
 # @LastEditTime: 2026-12-25 23:45:00
 # @LastEditors: Dengni8023
 # @Description: 编译完成后修改构建产物 Info.plist 的 CFBundleVersion 为二进制文件最后修改时间（yyyyMMdd.HHmm）
 # @FilePath: /JGSourceBase/JGSScripts/JGSModifyAfterCompile.sh
 # Copyright © 2022 MeiJiGao. All rights reserved.
###

# 如果任何语句的执行结果不是true则退出，后续脚本不继续执行
# 退出可能无提示，如执行不存在的命令导致异常退出
# set -o errexit
# set -e

# bash 返回从右到左第一个以非0状态退出的管道命令的返回值，如果所有命令都成功执行时才返回0
set -o pipefail

# 执行的语句结果不是true和0，bash将无法执行到检查的代码
# 执行检查
command
if [ "$?" -ne 0 ]; then
    echo "command failed"
    exit 1
fi

SHELL_ROOT=$(cd "$(dirname "$0")"; pwd) # 脚本所在目录
echo "脚本所在目录: $SHELL_ROOT"

ProductDir="${TARGET_BUILD_DIR:-${BUILT_PRODUCTS_DIR}}"
if [[ -z "${ProductDir}" ]]; then
    echo "JGSModifyAfterCompile: 未获取到构建产物目录（TARGET_BUILD_DIR / BUILT_PRODUCTS_DIR），跳过"
    exit 0
fi

# 构建产物 Info.plist 路径
InfoPlist=""
if [[ -n "${INFOPLIST_PATH}" ]]; then
    InfoPlist="${ProductDir}/${INFOPLIST_PATH}"
elif [[ -n "${WRAPPER_NAME}" ]]; then
    InfoPlist="${ProductDir}/${WRAPPER_NAME}/Info.plist"
fi
echo "Info.plist: ${InfoPlist}"
if [[ -z "${InfoPlist}" || ! -f "${InfoPlist}" ]]; then
    echo "JGSModifyAfterCompile: 未找到构建产物 Info.plist（TARGET_NAME=${TARGET_NAME}），跳过"
    exit 0
fi

# 构建产物二进制文件路径
BinaryPath=""
if [[ -n "${EXECUTABLE_PATH}" && -f "${ProductDir}/${EXECUTABLE_PATH}" ]]; then
    BinaryPath="${ProductDir}/${EXECUTABLE_PATH}"
elif [[ -n "${EXECUTABLE_NAME}" && -n "${WRAPPER_NAME}" && -f "${ProductDir}/${WRAPPER_NAME}/${EXECUTABLE_NAME}" ]]; then
    BinaryPath="${ProductDir}/${WRAPPER_NAME}/${EXECUTABLE_NAME}"
elif [[ -n "${EXECUTABLE_NAME}" && -f "${ProductDir}/${EXECUTABLE_NAME}" ]]; then
    BinaryPath="${ProductDir}/${EXECUTABLE_NAME}"
fi
echo "Binary: ${BinaryPath}"
if [[ -z "${BinaryPath}" || ! -f "${BinaryPath}" ]]; then
    echo "JGSModifyAfterCompile: 未找到构建产物二进制文件（TARGET_NAME=${TARGET_NAME}），跳过"
    exit 0
fi

# 二进制文件最后修改时间，格式 yyyyMMdd.HHmm
Build=$(stat -f '%Sm' -t '%Y%m%d.%H%M' "${BinaryPath}")
echo "Binary Last Modified: ${Build}"
if [[ -z "${Build}" ]]; then
    echo "JGSModifyAfterCompile: 获取二进制文件最后修改时间失败，跳过"
    exit 0
fi

if /usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "${InfoPlist}" >/dev/null 2>&1; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleVersion ${Build}" "${InfoPlist}"
else
    /usr/libexec/PlistBuddy -c "Add :CFBundleVersion string ${Build}" "${InfoPlist}"
fi
if [[ "$?" -ne 0 ]]; then
    echo "JGSModifyAfterCompile: 写入 Info.plist CFBundleVersion 失败"
    exit 1
fi

echo "
JGSModifyAfterCompile:
TARGET_NAME: ${TARGET_NAME}
EXECUTABLE_PATH: ${EXECUTABLE_PATH}
EXECUTABLE_NAME: ${EXECUTABLE_NAME}
WRAPPER_NAME: ${WRAPPER_NAME}
CFBundleVersion: ${Build}
"

# 此处不完整语句 Xcode 调试时会输出错误日志
# 用于 Xcode 调试显示错误日志信息，便于通过查看脚本输出调试脚本
# if
