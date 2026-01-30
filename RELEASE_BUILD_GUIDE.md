# Flutter Web Release 模式构建与部署指南

## 一、Release 模式构建

### 构建命令
```bash
flutter build web --release
```

### 构建输出位置
构建完成后，Release 版本的文件位于：
```
build/web/
```

### Release 模式优势
- ✅ JavaScript 代码已压缩、优化
- ✅ 应用体积更小（约为 Debug 模式的 1/10）
- ✅ 加载速度更快
- ✅ 运行更顺畅
- ✅ 适合最终用户使用

## 二、打开方式

### 方式 1：本地 HTTP 服务器（推荐）
```bash
# 进入构建目录
cd build/web

# 启动本地服务器（Python 3）
python3 -m http.server 8000

# 或使用 Python 2
python -m SimpleHTTPServer 8000
```

然后在浏览器中打开：`http://localhost:8000`

### 方式 2：部署到静态网站服务

#### 部署到 Gitee Pages
```bash
# 1. 确保已构建 Release 版本
flutter build web --release

# 2. 复制到 docs 目录（已配置自动部署）
cp -r build/web/* docs/

# 3. 提交并推送
git add .
git commit -m "Update Release Web version"
git push origin main
```

访问链接：`https://lij14452.gitee.io/senten/`

#### 部署到其他静态网站服务
将 `build/web/` 目录下的所有文件上传到：
- GitHub Pages
- Vercel/Netlify
- 阿里云 OSS/腾讯云 COS
- 任何支持静态网站的服务器

## 三、项目特定说明

### 已配置的部署方式
1. **Gitee Pages 自动部署**：
   - 分支：`main`
   - 目录：`/docs`
   - 构建命令：`flutter build web --release && cp -r build/web/* docs/`

2. **本地快速启动脚本**：
   ```bash
   #!/bin/bash
   flutter build web --release
   cd build/web
   python3 -m http.server 8000
   open http://localhost:8000
   ```

### 注意事项
- 确保 `build/web/` 目录完整上传，包括所有子目录
- 首次访问可能需要清除浏览器缓存
- 某些功能（如数据库）在不同浏览器中可能有兼容性差异

## 四、性能优化建议

1. **使用 CanvasKit 渲染引擎**（默认）
   ```bash
   flutter build web --release --web-renderer canvaskit
   ```

2. **使用 HTML 渲染引擎**（适合低性能设备）
   ```bash
   flutter build web --release --web-renderer html
   ```

3. **禁用不必要的功能**
   ```bash
   flutter build web --release --no-tree-shake-icons
   ```

4. **使用 Wasm 构建**（实验性，性能更好）
   ```bash
   flutter build web --release --wasm
   ```

## 五、问题排查

### 1. 页面加载白屏
- 检查浏览器控制台是否有 JavaScript 错误
- 确保所有资源文件正确加载
- 尝试清除浏览器缓存

### 2. 功能异常
- 检查浏览器兼容性
- 确认是否使用了不支持 Web 平台的插件
- 查看浏览器控制台的错误信息

### 3. 部署后访问不到
- 确认部署路径正确
- 检查服务器配置
- 确认域名解析和 CDN 缓存

## 六、开发与发布流程建议

| 场景 | 命令 | 优势 |
|------|------|------|
| 开发调试 | `flutter run -d chrome` | 热重载、快速开发 |
| 性能测试 | `flutter run -d chrome --release` | 模拟发布环境 |
| 最终发布 | `flutter build web --release` | 最佳性能、最小体积 |
| 快速部署 | `./release_build.sh` | 一键构建部署（需要提前创建脚本） |

---

**更新时间**：2026-01-13
**适用版本**：Flutter 3.22+