#!/bin/sh
###
 # @Author: 梅继高
 # @Date: 2022-06-23 10:15:23
 # @LastEditTime: 2023-04-08 12:25:50
 # @LastEditors: 梅继高
 # @Description: 
 # @FilePath: /JGSourceBase/JGSScripts/JGSPodInstall.sh
 # Copyright © 2022 MeiJiGao. All rights reserved.
### 

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${REPO_DIR}"

WriteLogFile=false
function installPodsInDir() {
    podfileDir=$1
    InstallLog="PodInstallLog"
    if [[ "${podfileDir}" != "" ]]; then
        cd "./${podfileDir}"
    fi
    InstallLog="${InstallLog}.log"
    
    rm -fr Pods
    rm -fr "${InstallLog}"
    if [[ ${WriteLogFile} == true ]]; then
        pod install >> "${InstallLog}" # 输出日志文件
    else
        pod install # 不输出日志文件
    fi

    while [ $? -ne 0 ]; do
        echo "\n\n\nRetry: \"\$pod install\"\n\n\n"
        rm -fr "${InstallLog}"
        if [[ ${WriteLogFile} == true ]]; then
            pod install >> "${InstallLog}" # 输出日志文件
        else
            pod install # 不输出日志文件
        fi
    done
}

echo "execute 'pod install' in root directory"
installPodsInDir
