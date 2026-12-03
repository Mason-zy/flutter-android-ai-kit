---
name: android-apk-release
description: 当需要构建 Debug/Profile/Release Android APK、安装并在设备上验证、核对版本号/flavor/包名、计算 SHA256 或输出构建交付报告时使用。
---

# Android APK 构建与交付

## 何时使用

- 交付安装包给测试或发布
- 使用 Maestro 对真实安装包做黑盒回归
- 验证签名、flavor、R8 混淆与 Release 配置
- 修改了 `android/`、Gradle 或原生 `.so`

> 日常 Dart 改动不走这里，请用 `flutter run` + Hot Reload。

## 构建命令

```bash
# 如使用 FVM，替换为 fvm flutter
flutter build apk --debug
# 若配置了多渠道 flavor：
# flutter build apk --debug --flavor <flavor_name>
# flutter build apk --release --flavor <flavor_name>
```

若构建报 `class file has wrong version 65.0, should be 61.0`，改用 JDK 21：

```bash
JAVA_HOME=/path/to/jdk-21 flutter build apk --debug
```

## 安装与基础验证

如使用远端 ADB 隧道，先导出 `ADB_SERVER_SOCKET`：

```bash
export ADB_SERVER_SOCKET=tcp:127.0.0.1:15037
```

若设备与目标 APK 的 SHA256 一致，跳过重复安装以节省跨网传输时间；需要安装与验证时：

```bash
sha256sum build/app/outputs/flutter-apk/app-debug.apk
adb install -r -t build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -n <applicationId>/.MainActivity
adb logcat -s flutter
```

## 输出要求

- 报告实际构建命令、产物路径、文件大小与 SHA256。
- 明确说明已验证的设备序列号与未验证项（如 Release 签名、未联网真机等）。
