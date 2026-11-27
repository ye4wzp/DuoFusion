<p align="center"><img src="docs/media/hero-cover.png" alt="DuoFusion" width="860"></p>

# Duo Fusion

[![Release](https://img.shields.io/github/v/release/ye4wzp/DuoFusion?style=flat-square)](https://github.com/ye4wzp/DuoFusion/releases/latest)
![macOS 14+ Apple Silicon](https://img.shields.io/badge/macOS-14%2B%20Apple%20Silicon-111827?style=flat-square)
![Swift 6 + Metal](https://img.shields.io/badge/Swift%206-Metal%20%2B%20ScreenCaptureKit-F05138?style=flat-square)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-64748B?style=flat-square)](LICENSE)

基于 [sumimakito/Mac-Duo](https://github.com/sumimakito/Mac-Duo) 的 Apache-2.0 源码，固定上游提交 `aaab77739c62f16cf5be1789b8ba72d37ef43fd4`。
参考 [jlxc2001/MacBook-Duo](https://github.com/jlxc2001/MacBook-Duo) 的展开点校准、截图调试、紧急停止和锁屏恢复思路，相关新增代码独立实现，未复制第二个项目源码。

## 下载

[下载 0.2.1 朋友测试版（Apple Silicon DMG）](https://github.com/ye4wzp/DuoFusion/releases/download/v0.2.1/Duo-Fusion-0.2.1-AppleSilicon.dmg) · [版本说明](https://github.com/ye4wzp/DuoFusion/releases/tag/v0.2.1)

打开安装包，将应用拖入 Applications。此版本未经过 Apple 公证；首次打开方式见 [Apple 官方说明](https://support.apple.com/zh-cn/102445)。只支持 M 系列芯片，实时开合需要兼容的铰链传感器。

## 已融合

- report 7 高精度铰链读取，report 1 回退；传感器平滑与 GPU 帧驱动。
- ScreenCaptureKit 内建屏幕 Retina 捕获，排除本应用，Metal Gaussian Pyramid 透视、模糊和渐暗。
- 录屏权限检查短时缓存、窗口预览视觉参数未变化时跳过重绘。
- 中文工作室、生成的测试图片、导入图片、模拟角度滑块、原图对比、真实铰链跟随。
- 一键校准当前展开位置，预留 4° 缓冲；8 秒实时预览与 ⌘⇧Esc 紧急停止。
- 首次打开和每次重开默认不启用全局效果，不自动请求录屏权限。
- 禁用立即停捕获；截图/串流启动代次隔离；休眠、锁屏、会话失活分别记录暂停原因。
- 正常静止时不持续捕获桌面，传感器降到 8 Hz 轮询；动作发生时恢复 30 Hz 轮询。

## 打开与测试

打开 `build/Duo Fusion.app`。

1. 窗口内预览无需录屏权限：移动模拟角度、调整效果或导入图片。
2. 将屏幕展开到舒适位置，点击“将当前展开位置设为终点”。打开“跟随真实铰链”，轻缓开合，观察窗口预览。
3. 点击“申请屏幕录制权限”，在系统提示/隐私设置中允许 **Duo Fusion**；如要求，点击工作室底部“退出应用”，再重新打开同一份 app。
4. 点击“测试 8 秒实时效果”，动画结束应恢复原桌面。⌘⇧Esc 或“立即停止”可随时结束。
5. 开启“随实际合盖启用”，轻缓开合。最后关闭开关。完整休眠、锁屏解锁、外接屏热插拔需要分别实测。

覆盖画面变形不改变真实点击坐标，请将其作为短暂视觉效果。系统进入睡眠后不会继续渲染。锁屏通知和铰链 HID 通路存在机型/系统兼容性限制。

## 构建与检查

需要支持 Swift 6 的 Apple 工具链，macOS 14+。本轮只验证当前 Apple Silicon / macOS 15.7.7。

```sh
swift test
bash build.sh
.build/debug/MacDuo --render-check "$PWD/verification"
./build/lidprobe watch 10
```

`swift test` 包括校准边界、捕获门控、预测限幅、投影边界及真实 Metal 离屏渲染。它不等于物理合盖、真实 TCC 授权、桌面流或功耗测试。

`verification/` 为本地检查输出目录，不上传本机日志。5 项测试在本机通过；真实桌面捕获在先前构建验证，当前版本跨机器安装、完整睡眠恢复及功耗尚未全面验证。

## 归属与交付边界

原作者 Makito 的 LICENSE / NOTICE 保留。修改的文件通过本仓基线提交与工作区 diff 可审查；新增文件以 Fusion 前缀和 EmergencyHotKey 命名。

本应用使用独立 Bundle ID `local.xiafanxing.DuoFusion`，仅本机 ad-hoc 签名，未进行 Developer ID 公证，通过 GitHub Releases 提供朋友测试版。重建后的本机签名可能需要重新授权录屏。所有捕获和渲染在本机进行，不保存桌面录像、不上传画面；诊断 PNG 使用程序生成测试图。
