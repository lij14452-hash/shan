# 言溯 - 桌面应用打包指南

本文档将指导您如何为不同平台（Windows、macOS、Linux）打包言溯系统为可直接点击运行的桌面应用程序。

## 1. 环境准备

### 1.1 安装Flutter SDK

确保您已经安装了Flutter SDK，并且版本不低于3.0.0。

### 1.2 启用桌面支持

在打包之前，需要为目标平台启用桌面支持：

```bash
# 启用Windows支持
flutter config --enable-windows-desktop

# 启用macOS支持
flutter config --enable-macos-desktop

# 启用Linux支持
flutter config --enable-linux-desktop
```

### 1.3 安装平台特定依赖

#### Windows
- 安装Visual Studio 2019或更高版本，确保勾选"使用C++的桌面开发"工作负载

#### macOS
- 安装Xcode 12或更高版本
- 安装Homebrew
- 安装CMake：`brew install cmake`
- 安装Ninja：`brew install ninja`

#### Linux
- 安装必要的依赖：
  ```bash
  sudo apt-get update
  sudo apt-get install clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev
  ```

## 2. 打包流程

### 2.1 清理项目（可选）

```bash
flutter clean
```

### 2.2 安装依赖

```bash
flutter pub get
```

### 2.3 构建发行版本

#### Windows

```bash
flutter build windows --release
```

构建完成后，可执行文件位于：
`build\windows\runner\Release\sentensense.exe`

#### macOS

```bash
flutter build macos --release
```

构建完成后，应用程序包位于：
`build/macos/Build/Products/Release/sentensense.app`

#### Linux

```bash
flutter build linux --release
```

构建完成后，可执行文件位于：
`build/linux/x64/release/bundle/sentensense`

## 3. 直接点击运行

### 3.1 Windows

1. 导航到`build\windows\runner\Release\`目录
2. 找到`sentensense.exe`文件
3. **双击即可运行**

### 3.2 macOS

1. 导航到`build/macos/Build/Products/Release/`目录
2. 找到`sentensense.app`应用程序包
3. **双击即可运行**

**注意**：首次运行可能会提示"无法打开，因为它来自身份不明的开发者"。解决方法：
1. 按住Control键，然后点击应用程序
2. 选择"打开"
3. 在弹出窗口中再次点击"打开"

### 3.3 Linux

1. 导航到`build/linux/x64/release/bundle/`目录
2. 找到`sentensense`可执行文件
3. **双击即可运行**

**注意**：如果双击无法运行，可能需要设置执行权限：
```bash
chmod +x sentensense
```

## 4. 分发应用程序

### 4.1 Windows

您可以：
1. 直接分发`sentensense.exe`文件
2. 或使用Inno Setup等工具创建安装程序

### 4.2 macOS

您可以：
1. 直接分发`sentensense.app`应用程序包
2. 或使用DMG Canvas等工具创建DMG镜像

### 4.3 Linux

您可以：
1. 直接分发整个`bundle`目录
2. 或创建AppImage、deb或rpm包

## 5. 常见问题解决方案

### 5.1 构建失败

**问题**：构建过程中出现错误。

**解决方案**：
- 确保安装了所有平台特定依赖
- 运行`flutter doctor`检查环境是否正常
- 清理项目并重新构建：`flutter clean && flutter pub get && flutter build [platform] --release`

### 5.2 可执行文件无法运行

**问题**：双击可执行文件后没有反应或报错。

**解决方案**：
- 检查是否缺少运行时依赖（如Windows上的VC++ redistributable）
- 确保应用程序包完整，没有遗漏文件
- 尝试从终端运行可执行文件，查看错误信息

### 5.3 图标显示不正确

**问题**：应用程序图标显示为默认Flutter图标。

**解决方案**：
- 更新`windows/runner/Runner.rc`中的图标资源（Windows）
- 更新`macos/Runner/Assets.xcassets/AppIcon.appiconset/`中的图标文件（macOS）
- 更新`linux/runner/data/icons/`中的图标文件（Linux）

## 6. 额外提示

- **性能优化**：构建发行版本时，Flutter会自动进行性能优化，包括代码混淆和树摇
- **应用大小**：发行版本的应用大小会比调试版本小很多
- **版本信息**：您可以在`pubspec.yaml`中更新应用的版本号和构建号
- **签名**：对于macOS应用，您可以使用Xcode进行代码签名，以避免安全警告

## 7. 自动化打包脚本

为了方便起见，您可以创建以下自动化脚本：

### Windows (`package_windows.bat`)

```batch
@echo off
flutter clean
flutter pub get
flutter build windows --release
echo "Build completed!"
echo "Executable located at: build\windows\runner\Release\sentensense.exe"
pause
```

### macOS/Linux (`package.sh`)

```bash
#!/bin/bash
flutter clean
flutter pub get

# 选择平台
read -p "Choose platform (windows/macos/linux): " platform

if [ "$platform" = "windows" ]; then
  flutter build windows --release
  echo "Build completed!"
  echo "Executable located at: build/windows/runner/Release/sentensense.exe"
elif [ "$platform" = "macos" ]; then
  flutter build macos --release
  echo "Build completed!"
  echo "Application located at: build/macos/Build/Products/Release/sentensense.app"
elif [ "$platform" = "linux" ]; then
  flutter build linux --release
  echo "Build completed!"
  echo "Executable located at: build/linux/x64/release/bundle/sentensense"
else
  echo "Invalid platform selected"
fi
```

使脚本可执行（Linux/macOS）：
```bash
chmod +x package.sh
```

## 8. 总结

通过本指南，您可以轻松地为不同平台打包言溯系统为可直接点击运行的桌面应用程序。如果您在打包过程中遇到任何问题，请参考Flutter官方文档或联系项目负责人。

---

**言溯 - 多角色名言解读系统**
**版本**：1.0.0
**仓库**：https://gitee.com/lij14452/senten.git