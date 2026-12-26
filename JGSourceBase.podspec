#
#  JGSourceBase.podspec
#  JGSourceBase
#
#  Created by 梅继高 on 2021/01/12.
#  Modified by 梅继高 on 2026/12/23.
#  Copyright © 2021-2026 MeiJiGao. All rights reserved.
#
#  功能说明：JGSourceBase 二进制 Pod 配置，通过 vendored_frameworks 引入预编译 JGSourceBaseSDK/JGSourceBase.xcframework
#  （与 Package.swift 的 binaryTarget 指向同一产物），不再提供 subspec / 源码 Pod。
#  XCFramework 由 JGSScripts/JGSBuildXCFramework.sh 生成（或根工程 BuildFramework Scheme）：静态合入 MBProgressHUD、内嵌 JGSourceBase.bundle、
#  BUILD_LIBRARY_FOR_DISTRIBUTION=YES；需使用与消费工程相同的 Xcode 构建（Swift 接口文件版本与编译器匹配）。
#

Pod::Spec.new do |spec|

  # ―――  Spec Metadata  ―――――――――――――――――――――――――――――――――――――――――――――――――――――――――― #

  def self.ios_version
    "15.0" # iOS最低支持版本
  end
  def self.smart_host
    # 网络防火墙问题，优先使用 Gitee
    "github.com"
    # "gitee.com"
  end
  def self.smart_version
    tag = `git describe --abbrev=0 --tags 2>/dev/null`.strip
    if $?.success? && !tag.empty?
      tag
    else
      # 获取 Git Tag 失败时，读取 JGSourceBase.xcconfig 的 MARKETING_VERSION
      xcconfig = File.expand_path("JGSourceBase/JGSourceBase.xcconfig/JGSourceBase.xcconfig", __dir__)
      version = File.exist?(xcconfig) ? File.read(xcconfig)[/^[[:space:]]*MARKETING_VERSION[[:space:]]*=[[:space:]]*([^[:space:]\/]+)/, 1] : nil
      (version && !version.empty?) ? version : "0.0.1"
    end
  end

  spec.name         = "JGSourceBase" # (必填) 库的名字
  spec.version      = smart_version # (必填) 库的版本号
  spec.summary      = "JGSourceBase functional component library." # (必填) 库描述

  # (必填) 库详细描述
  spec.description  = <<-DESC
  JGSourceBase 通用功能组件库（XCFramework 二进制引入）。
  功能包括：
  1. Base - 通用定义、功能模块、iOS项目常用功能
  2. Category - 通用扩展方法定义
  3. DataStorage - 通用数据持久化功能
  4. Device - iOS设备相关方法
  5. Encryption - 常用加解密方法
  6. HUD - Loading-HUD、Toast-HUD显示
  7. IntegrityCheck - iOS应用完整性校验
  8. JSON - JSON 与模型互转
  9. Reachability - 网络状态监听，支持多观察着/监听者
  10. SecurityKeyboard - 自定义安全键盘
                   DESC

  # (必填) pod首页地址
  spec.homepage     = "https://#{smart_host}/dengni8023/JGSourceBase"
  # (必填) 许可证
  spec.license      = {
    :type => "MIT",
    :file => "./JGSourceBase/JGSourceBase.docc/LICENSE.md"
  }
  # (必填) 作者信息
  spec.author             = {
    "Dengni8023" => "945835664@qq.com",
  }

  #  (选填) 支持的CocoaPods版本
  spec.cocoapods_version = '>= 1.10'

  # 指定最低支持 iOS 版本
  spec.platform     = :ios, "#{ios_version}"

  # (必填) 源文件地址
  spec.source = { :git => "https://#{smart_host}/dengni8023/JGSourceBase.git", :tag => "#{spec.version}" }

  # ――― 预编译产物 ―――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――― #
  #
  # 仅提供预编译 XCFramework：
  #   1. 含 ios-arm64（真机）与 ios-arm64_x86_64-simulator（模拟器）两个切片
  #   2. 已静态合入 MBProgressHUD，使用方无需再声明该依赖
  #   3. 已内嵌 JGSourceBase.bundle 资源（设备型号映射、完整性校验脚本、图片资源等）
  #   4. 不再提供 subspec / source_files / resource_bundles，全部模块随 framework 一次引入
  #

  spec.vendored_frameworks = "JGSourceBaseSDK/JGSourceBase.xcframework"

  # XCFramework 产物位于 JGSourceBaseSDK/ 并纳入版本管理（tag 源码已包含）：
  #   - 本地使用前可执行 ./JGSScripts/JGSBuildXCFramework.sh 生成/重建（JGSBaseLabUse.sh 会自动构建；也可在 Xcode 执行 BuildFramework Scheme）
  #   - 远程发布对应 tag 时需包含 JGSourceBaseSDK/JGSourceBase.xcframework

  # ――― Project Settings ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――― #
  #
  # 主工程配置
  spec.user_target_xcconfig = {
    # Xcode15之后默认配置为YES，限制了编译构建期间sh脚本执行（完整性校验记录脚本需要）
    'ENABLE_USER_SCRIPT_SANDBOXING' => 'NO',
  }

end
