#!/bin/sh
#
#  JGSBaseLabUse.sh
#  JGSBaseLab
#
#  Created by 梅继高 on 2026/12/23.
#  Copyright © 2026 MeiJiGao. All rights reserved.
#
#  功能说明：切换 JGSBaseLab 引入 JGSourceBase 的方式（framework / pod / spm / source），生成对应工程并完成依赖准备。
#  统一经仓库根目录 JGSourceBase.xcworkspace 管理（JGSBaseLab 工程始终添加到该 Workspace）：
#    framework  嵌入 JGSourceBaseSDK/JGSourceBase.xcframework（自动按需构建）
#    spm        通过本地 Swift Package（binaryTarget）引入 JGSourceBaseSDK/JGSourceBase.xcframework（自动按需构建）
#    pod        CocoaPods 引入仓库根目录本地 Pod（脚本在根 Podfile 追加 JGSBaseLab target 并在根目录执行 pod install，
#               podspec 以 vendored_frameworks 引用 JGSourceBaseSDK/JGSourceBase.xcframework；切换其它模式时移除该 target）
#    source     通过 Link Binary With Libraries 链接根 Workspace 下 JGSourceBase Target 的构建产物
#               JGSourceBase.framework（不使用子工程 projectReferences 引入，源码实时编译）
#
#  用法：JGSScripts/JGSBaseLabUse.sh [framework|pod|spm|source]
#        不传参数时默认切换到 source（源码实时编译，便于调试 JGSourceBase 源码修改）
#

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
LAB_DIR="${REPO_DIR}/JGSBaseLab"
WORKSPACE_DIR="${REPO_DIR}/JGSourceBase.xcworkspace"
WORKSPACE_FILE="${WORKSPACE_DIR}/contents.xcworkspacedata"
ROOT_PODFILE="${REPO_DIR}/Podfile"
ROOT_PODFILE_LOCK="${REPO_DIR}/Podfile.lock"
SDK_XCFRAMEWORK="${REPO_DIR}/JGSourceBaseSDK/JGSourceBase.xcframework"
SDK_BUILDINFO="${REPO_DIR}/JGSourceBaseSDK/JGSourceBase.xcframework.buildinfo"
DEFAULT_MODE="source"

usage() {
    echo "用法: $0 [framework|pod|spm|source]（默认 ${DEFAULT_MODE}）" >&2
    echo "  source     链接 Workspace 下 JGSourceBase Target 源码编译产物 JGSourceBase.framework（默认，实时调试）" >&2
    echo "  framework  嵌入 JGSourceBaseSDK/JGSourceBase.xcframework" >&2
    echo "  spm        本地 Swift Package（binaryTarget）引入" >&2
    echo "  pod        CocoaPods 本地 Pod 引入（修改根 Podfile 并执行 pod install）" >&2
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
    current_hash="$("${SCRIPT_DIR}/JGSBuildXCFramework.sh" --source-hash 2>/dev/null || true)"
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
        "${SCRIPT_DIR}/JGSBuildXCFramework.sh"
    fi
}

write_project_yml() {
    cat > "${LAB_DIR}/project.yml" <<EOF
# 由 JGSScripts/JGSBaseLabUse.sh 生成（当前引入方式：${MODE}），请勿手动修改。
# 公共配置见 Dependencies/base.yml，当前模式片段见 Dependencies/${MODE}.yml。
include:
  - Dependencies/base.yml
  - Dependencies/${MODE}.yml
EOF
}

generate_project() {
    (cd "${LAB_DIR}" && xcodegen generate --spec project.yml)
}

# 在根 Podfile 追加/移除 JGSBaseLab target（pod 模式使用），输出 changed / unchanged
sync_root_podfile() {
    action="$1"
    python3 - "${ROOT_PODFILE}" "${action}" <<'PY'
import re
import sys

path, action = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as f:
    content = f.read()

begin = "# >>> JGSBaseLab pod mode (managed by JGSScripts/JGSBaseLabUse.sh) >>>"
end = "# <<< JGSBaseLab pod mode <<<"
block = begin + """
target "JGSBaseLab" do
  project "JGSBaseLab/JGSBaseLab.xcodeproj"
  pod 'JGSourceBase', :path => '.'
end
""" + end + "\n"
# 兼容历史标记（managed by JGSBaseLab/Tools/use.sh）与当前标记
block_pattern = re.compile(r"# >>> JGSBaseLab pod mode \(managed by [^)]+\) >>>.*?" + re.escape(end) + r"\n?", re.S)
exists = bool(block_pattern.search(content))

if action == "add":
    if exists:
        print("unchanged")
    else:
        with open(path, "w", encoding="utf-8") as f:
            f.write(content.rstrip("\n") + "\n\n" + block)
        print("changed")
else:
    if not exists:
        print("unchanged")
    else:
        updated = block_pattern.sub("", content).rstrip("\n") + "\n"
        with open(path, "w", encoding="utf-8") as f:
            f.write(updated)
        print("changed")
PY
}

# 非 pod 模式：移除根 Podfile 的 JGSBaseLab target，并清理根 Pods 中残留的 JGSourceBase Pod
cleanup_root_pod_if_needed() {
    podfile_state="$(sync_root_podfile remove)"
    if [ "${podfile_state}" = "changed" ] || grep -q "JGSourceBase" "${ROOT_PODFILE_LOCK}" 2>/dev/null; then
        (cd "${REPO_DIR}" && pod install)
    fi
}

# source 模式：将生成的 JGSourceBase.framework 引用改为 Workspace 构建产物（BUILT_PRODUCTS_DIR）
patch_source_framework_ref() {
    python3 - "${LAB_DIR}/JGSBaseLab.xcodeproj/project.pbxproj" <<'PY'
import re
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    content = f.read()

pattern = re.compile(r'(/\* JGSourceBase\.framework \*/ = \{isa = PBXFileReference;[^}]*?path = )[^;]+(; sourceTree = )"<group>";')
updated, count = pattern.subn(r'\1JGSourceBase.framework\2BUILT_PRODUCTS_DIR;', content)
if count != 1:
    sys.stderr.write(f"[use] 未找到唯一的 JGSourceBase.framework 文件引用（匹配 {count} 处）\n")
    sys.exit(1)
with open(path, "w", encoding="utf-8") as f:
    f.write(updated)
PY
}

# 确保根 Workspace 包含 JGSBaseLab 工程（与 JGSourceBase.xcodeproj、Pods 工程统一管理）
ensure_workspace_refs() {
    python3 - "${WORKSPACE_FILE}" "${REPO_DIR}" <<'PY'
import os
import re
import sys

path, repo = sys.argv[1], sys.argv[2]
required = ["JGSourceBase.xcodeproj", "JGSBaseLab/JGSBaseLab.xcodeproj"]
if os.path.isdir(os.path.join(repo, "Pods", "Pods.xcodeproj")):
    required.append("Pods/Pods.xcodeproj")

existing = []
if os.path.exists(path):
    with open(path, encoding="utf-8") as f:
        existing = re.findall(r'location = "group:([^"]+)"', f.read())

refs = []
for ref in existing:
    if ref not in refs and os.path.exists(os.path.join(repo, ref)):
        refs.append(ref)
for ref in required:
    if ref not in refs and os.path.exists(os.path.join(repo, ref)):
        refs.append(ref)

lines = ['<?xml version="1.0" encoding="UTF-8"?>', "<Workspace", '   version = "1.0">']
for ref in refs:
    lines.append("   <FileRef")
    lines.append(f'      location = "group:{ref}">')
    lines.append("   </FileRef>")
lines.append("</Workspace>")
output = "\n".join(lines) + "\n"

os.makedirs(os.path.dirname(path), exist_ok=True)
if not os.path.exists(path) or open(path, encoding="utf-8").read() != output:
    with open(path, "w", encoding="utf-8") as f:
        f.write(output)
PY
}

print_build_cmd() {
    mode_dir="$1"
    echo "[use] 构建：xcodebuild -workspace \"${WORKSPACE_DIR}\" -scheme JGSBaseLab -configuration Debug -destination 'platform=iOS Simulator,name=iPhone Duo' -derivedDataPath \"${LAB_DIR}/.build/${mode_dir}/DerivedData\" build"
}

case "${MODE}" in
    framework)
        cleanup_root_pod_if_needed
        ensure_xcframework
        write_project_yml
        generate_project
        ensure_workspace_refs
        echo "[use] 当前为 Framework 模式：JGSourceBaseSDK/JGSourceBase.xcframework（经根 JGSourceBase.xcworkspace 管理）"
        print_build_cmd framework
        ;;
    spm)
        cleanup_root_pod_if_needed
        ensure_xcframework
        write_project_yml
        generate_project
        ensure_workspace_refs
        echo "[use] 当前为 SPM 模式：本地 Package（binaryTarget -> JGSourceBaseSDK/JGSourceBase.xcframework，经根 JGSourceBase.xcworkspace 管理）"
        print_build_cmd spm
        ;;
    pod)
        ensure_xcframework
        sync_root_podfile add >/dev/null
        write_project_yml
        generate_project
        (cd "${REPO_DIR}" && pod install)
        ensure_workspace_refs
        echo "[use] 当前为 Pod 模式：根 Podfile 已追加 JGSBaseLab target（本地 Pod JGSourceBase，vendored_frameworks -> JGSourceBaseSDK/JGSourceBase.xcframework），经根 JGSourceBase.xcworkspace 管理"
        print_build_cmd pod
        ;;
    source)
        cleanup_root_pod_if_needed
        write_project_yml
        generate_project
        patch_source_framework_ref
        ensure_workspace_refs
        echo "[use] 当前为 Source 模式：Link Binary 链接根 Workspace 下 JGSourceBase Target 构建产物 JGSourceBase.framework（源码实时编译，修改源码后直接重新运行即可生效）"
        print_build_cmd source
        ;;
esac
