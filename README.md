# AirHours V1.0

读取 iOS 健康 App 的耳机听力暴露记录，按蓝牙设备统计使用时长、识别耳机品牌型号（AirPods / Xiaomi / OPPO / HUAWEI），并为每台耳机提供独立分析界面。

## 功能

- **统计**：中央渐变圆环显示当前设备的周期使用总时长；下方横向排列设备图标，点选切换设备；下滑查看详细数据（日 / 周 / 月视图 + 柱状图 + 明细条形）。
- **设备**：列出全部已分析设备，支持列表 / 网格两种布局；点击卡片可修改名称、手动选择耳机型号、删除设备。
- **设置**：日间 / 夜间 / 跟随系统切换、液态玻璃 / 磨砂玻璃切换、读取健康数据授权、演示数据开关、版本 V1.0。
- **自动识别**：从健康数据中提取设备名并按关键词匹配型号（AirPods 系列可准确识别）；无法识别时归入「未知蓝牙耳机」，可手动指定型号。

## 工程结构

```
project.yml                 XcodeGen 工程描述（生成 .xcodeproj）
codemagic.yaml              Codemagic 云端 macOS 构建 → 未签名 .ipa
AirHours/
  AirHoursApp.swift         入口
  Theme.swift               配色 / 玻璃风格 / 外观模式设置
  Glass.swift               液态玻璃 & 磨砂玻璃卡片、动态背景
  HeadphoneModel.swift      品牌型号目录与名称匹配
  HeadphoneIconView.swift   耳机 icon（AirPods 用 SF Symbols，其余矢量绘制）
  DeviceStore.swift         设备列表持久化（改名 / 换型号 / 删除）
  HealthKitManager.swift    HealthKit 读取 + 演示数据
  UsageAnalytics.swift      日 / 周 / 月聚合与格式化
  RootView.swift            自定义底部 Dock（设备 / 统计 / 设置）
  DevicesView.swift         设备页
  DeviceDetailSheet.swift   设备编辑弹层
  StatsView.swift           统计页（圆环 + Charts）
  SettingsView.swift        设置页
```

## 云端构建（Codemagic）

1. 把本目录推送到 GitHub / GitLab / Bitbucket 仓库。
2. 登录 [codemagic.io](https://codemagic.io) → Add application → 选择该仓库。
3. 应用类型选 **iOS App**，Codemagic 会自动识别 `codemagic.yaml`。
4. 点击 **Start new build**，workflow 选 `ios-unsigned`。
5. 构建完成后在 Artifacts 下载 `AirHours-unsigned.ipa`。

## 侧载到 iPhone

1. 在电脑安装 [Sideloadly](https://sideloadly.io/)（或 AltStore / SideStore）。
2. 用数据线连接 iPhone，把 `AirHours-unsigned.ipa` 拖入 Sideloadly。
3. 输入你的 Apple ID 完成免费签名并安装。
4. 首次启动后在「设置 → 隐私与安全性 → 开发者模式」开启（iOS 16+），并在手机「设置 → 通用 → VPN与设备管理」信任对应证书。
5. 免费签名 7 天有效，到期用 Sideloadly 重新签名即可（Refresh 覆盖安装，数据保留）。

## 健康数据说明

- AirHours 读取 `HKQuantityTypeIdentifier.headphoneAudioExposure`（耳机音频暴露）样本，按样本起止时间累加得到使用时长。
- 需要 HealthKit 权限：在 App 内「设置 → 读取健康数据」授权后生效；授权前可先打开「加载演示数据」体验全部功能。
- iOS 健康数据不会直接提供蓝牙耳机名称，App 会尽量从样本的设备信息中提取；提取不到时统一归入「未知蓝牙耳机」，你可以在设备页手动改名并指定型号。
