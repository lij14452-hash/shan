# 言溯 - 多角色名言解读系统安装指南

本文档将指导您如何在另一台电脑上运行言溯系统。

## 1. 环境准备

### 1.1 安装Flutter SDK

Flutter是跨平台应用开发框架，言溯系统基于Flutter构建。

#### Windows
1. 下载Flutter SDK：[https://flutter.dev/docs/get-started/install/windows](https://flutter.dev/docs/get-started/install/windows)
2. 解压到合适的目录（如：`C:\flutter`）
3. 将`C:\flutter\bin`添加到系统环境变量PATH
4. 打开命令提示符，运行`flutter doctor`检查安装情况

#### macOS
1. 下载Flutter SDK：[https://flutter.dev/docs/get-started/install/macos](https://flutter.dev/docs/get-started/install/macos)
2. 解压到合适的目录（如：`~/development/flutter`）
3. 将`export PATH="$PATH:$HOME/development/flutter/bin"`添加到`~/.zshrc`或`~/.bash_profile`
4. 打开终端，运行`flutter doctor`检查安装情况

#### Linux
1. 下载Flutter SDK：[https://flutter.dev/docs/get-started/install/linux](https://flutter.dev/docs/get-started/install/linux)
2. 解压到合适的目录（如：`~/development/flutter`）
3. 将`export PATH="$PATH:$HOME/development/flutter/bin"`添加到`~/.bashrc`
4. 打开终端，运行`flutter doctor`检查安装情况

### 1.2 安装Git

Git用于从Gitee仓库获取代码。

- Windows：下载安装Git for Windows：[https://gitforwindows.org/](https://gitforwindows.org/)
- macOS：`brew install git`或使用Xcode Command Line Tools
- Linux：`sudo apt install git`（Ubuntu/Debian）或`sudo yum install git`（CentOS/RHEL）

### 1.3 安装Chrome浏览器（可选）

如果要运行Web版本，需要安装Chrome浏览器。

## 2. 获取代码

使用Git克隆Gitee仓库：

```bash
git clone https://gitee.com/lij14452/senten.git
dir sentensense  # Windows
cd sentensense  # macOS/Linux
```

## 3. 安装依赖

在项目根目录下运行：

```bash
flutter pub get
```

这将下载并安装项目所需的所有依赖包。

## 4. 运行应用

### 4.1 运行Web版本

```bash
flutter run -d chrome
```

应用将在Chrome浏览器中打开。

### 4.2 运行桌面版本（Windows/macOS/Linux）

首先启用桌面支持：

```bash
flutter config --enable-windows-desktop  # Windows
flutter config --enable-macos-desktop    # macOS
flutter config --enable-linux-desktop    # Linux
```

然后运行：

```bash
flutter run -d windows  # Windows
flutter run -d macos    # macOS
flutter run -d linux    # Linux
```

## 5. 构建应用

### 5.1 构建Web版本

```bash
flutter build web
```

构建后的文件将位于`build/web`目录，可以部署到任何Web服务器。

### 5.2 构建桌面版本

```bash
flutter build windows  # Windows
flutter build macos    # macOS
flutter build linux    # Linux
```

## 6. 项目结构说明

- `lib/`：Flutter应用源代码
  - `models/`：数据模型（Quote、Persona、PersonaAnalysis等）
  - `providers/`：状态管理（QuoteProvider、UserProvider等）
  - `services/`：服务层（DatabaseService、MigrationService等）
  - `screens/`：应用页面（HomeScreen、FavoritesScreen等）
  - `repositories/`：数据访问层
  - `types/`：自定义类型
- `assets/`：静态资源（quotes.json等）
- `character_interpretations.json`：言溯角色解读数据

## 7. 常见问题解决方案

### 7.1 Flutter Doctor报错

**问题**：`flutter doctor`显示缺少依赖。

**解决方案**：根据提示安装缺少的依赖，例如：
- Android Studio：用于Android开发
- Xcode：用于iOS/macOS开发
- Visual Studio：用于Windows开发

### 7.2 依赖安装失败

**问题**：`flutter pub get`安装依赖失败。

**解决方案**：
- 检查网络连接
- 尝试使用代理：`flutter pub get --http-proxy=http://proxy:port`
- 清除缓存：`flutter pub cache repair`

### 7.3 Web运行报错

**问题**：`flutter run -d chrome`运行失败。

**解决方案**：
- 确保Chrome浏览器已安装
- 尝试使用其他浏览器：`flutter run -d edge`
- 清除构建缓存：`flutter clean`后重新运行

## 8. 系统功能说明

言溯系统是一个多角色名言解读平台，主要功能包括：

- 📖 名言浏览：浏览丰富的名言库
- 🤖 角色解读：查看不同角色（如言溯）对名言的解读
- ❤️ 收藏功能：收藏喜欢的名言
- 🔍 搜索功能：搜索特定名言或作者
- 🌓 主题切换：支持浅色/深色主题

## 9. 开发文档

如需进行二次开发，请参考以下文档：

- [Flutter官方文档](https://flutter.dev/docs)
- [SQLite数据库操作](https://pub.dev/packages/sqflite)
- [Provider状态管理](https://pub.dev/packages/provider)

## 10. 联系方式

如有问题或建议，请联系项目负责人。

---

**言溯 - 多角色名言解读系统**
**版本**：1.0.0
**仓库**：https://gitee.com/lij14452/senten.git