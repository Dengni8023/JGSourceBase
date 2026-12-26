// swift-tools-version: 5.9
//
//  Package.swift
//  JGSourceBase
//
//  Created by 梅继高 on 2026/12/23.
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：Swift Package Manager 引入描述。
//
//  说明：JGSourceBase 为 Objective-C 与 Swift 混编动态库，而 SwiftPM 不支持单个 target 混编两种语言，
//  因此此处通过 binaryTarget 引入由 `JGSScripts/JGSBuildXCFramework.sh`（或根工程 BuildFramework Scheme）产出的
//  `JGSourceBaseSDK/JGSourceBase.xcframework`（已内嵌 JGSourceBase.bundle 并静态合入 MBProgressHUD）。
//  本地开发时请先生成 XCFramework（JGSScripts/JGSBaseLabUse.sh 会自动检查并构建）。
//

import PackageDescription

let package = Package(
    name: "JGSourceBase",
    platforms: [
        .iOS(.v15)
    ],
    products: [
        .library(
            name: "JGSourceBase",
            targets: ["JGSourceBase"]
        )
    ],
    targets: [
        .binaryTarget(
            name: "JGSourceBase",
            path: "JGSourceBaseSDK/JGSourceBase.xcframework"
        )
    ]
)
