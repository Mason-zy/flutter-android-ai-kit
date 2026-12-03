---
name: android-native-build
description: 当改动 Android C++ 代码、需要通过 Conan/CMake/NDK 重建 Android arm64 原生库（.so），或排查 NDK 链接错误（undefined symbol、16KB 页大小、CMake 版本冲突）时使用。
---

# Android 原生层构建（C++ / NDK / CMake / Conan）

## 必读

- `../../../docs/日常开发工作流.md`

## 先判断：是否真的需要重建原生库？

| 改动位置 | 是否需要重建原生层 |
| --- | --- |
| `lib/**`（纯 Dart 代码） | ❌ 不需要，使用 `flutter run` + Hot Reload |
| Android 资源 / Manifest / Kotlin-Java 胶水 | ❌ 只需走常规 `flutter build apk` |
| `android/app/src/main/cpp/**` 或外部 C/C++ 子库 | ✅ 需要重建原生库 |

## 常见 Android NDK / CMake 工程实践与避坑

1. **16KB 内存页对齐（Android 15+ 硬要求）**：
   - NDK r27+ 在 CMake 参数中使用 `-DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON`（不要用已废弃的旧宏名）。
   - 第三方预编译 `.so` 若不支持 16KB 页对齐会导致上架或运行期异常，需在 `packaging.jniLibs` 核查或替换。
2. **CMake 版本锁定**：
   - 若 Gradle `externalNativeBuild` 报无法启动 CMake，检查 `local.properties` 是否硬指定了不兼容的 `cmake.dir`，按 `build.gradle` 声明的 SDK CMake 版本对齐（如 `3.22.1`）。
3. **ABI 过滤与重复 `.so`**：
   - 若仅支持 `arm64-v8a`，在 `defaultConfig.ndk.abiFilters` 与 `packaging.jniLibs.exclude` 显式收敛，避免把 `x86`/`armeabi-v7a` 无效 `.so` 打进包体。
4. **C++ / Conan 跨平台依赖常见坑**：
   - 缺失非跟踪头文件目录（如 Eigen）：确认 `.gitignore` 未排除构建必需的头文件；
   - 跨平台工具链错配：在 Conan profile 明确 `tools.cmake.cmaketoolchain:generator=Ninja` 与目标 `compiler.version`；
   - **禁止擅自升级 NDK / CMake / Gradle 版本来“绕过”链接错误**，先定位缺失符号或静态库顺序。
