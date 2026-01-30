# Flutter Web 应用运行与部署指南

## 本地开发运行

### 步骤 1: 确保已安装 Flutter Web 支持

如果尚未配置 Flutter Web 支持，请运行：

```bash
flutter channel stable
flutter upgrade
flutter config --enable-web
```

### 步骤 2: 运行 Web 应用

在项目根目录执行以下命令：

```bash
flutter run -d chrome
```

这将在 Chrome 浏览器中启动应用。你可以使用其他支持的浏览器，如 Edge：

```bash
flutter run -d edge
```

## 构建生产版本

### 步骤 1: 构建 Web 应用

运行以下命令构建优化后的生产版本：

```bash
flutter build web
```

构建完成后，所有文件将生成在 `build/web` 目录中。

### 步骤 2: 构建产物说明

构建完成后，`build/web` 目录下包含以下关键文件：

- `index.html` - 应用入口文件
- `main.dart.js` - 编译后的 Dart 代码
- `main.dart.js.map` - 调试映射文件（可选，生产环境可删除）
- `assets/` - 资源文件夹（包含图像、字体等）
- `canvaskit/` - Web 渲染引擎文件（用于高性能渲染）

## 发送给他人的文件

要分享应用给他人，你需要发送整个 `build/web` 目录。接收者可以通过以下方式运行：

### 方式 1: 本地服务器

使用 Python 启动简单的 HTTP 服务器：

```bash
# 在 build/web 目录下
python3 -m http.server 8000
```

然后在浏览器中访问 `http://localhost:8000`

### 方式 2: 使用 Node.js (如果已安装)

```bash
# 在 build/web 目录下
npx serve
```

### 方式 3: 部署到静态网站托管服务

- GitHub Pages
- Vercel
- Netlify
- Firebase Hosting

## 常见问题解决

### 1. 构建时出现内存不足错误

尝试增加 Dart 编译器的内存限制：

```bash
flutter build web --dart-define=FLUTTER_WEB_USE_SKIA=false
```

### 2. 应用加载缓慢

- 考虑使用 `--no-tree-shake-icons` 选项减少图标资源大小
- 优化图像资源，使用适当的尺寸和格式

### 3. 浏览器兼容性问题

确保使用现代浏览器：
- Chrome 84+
- Firefox 72+
- Safari 13+
- Edge 84+

## 其他有用命令

### 检查 Web 支持状态

```bash
flutter devices
```

### 构建 Wasm 版本（推荐，性能更好）

```bash
flutter build web --wasm
```

### 清理构建缓存

```bash
flutter clean
```

---

按照以上步骤操作，你可以成功运行 Flutter Web 应用并与他人分享！