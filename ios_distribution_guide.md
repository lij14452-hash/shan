# iOS可分发版本构建与分发指南

## 一、准备工作

### 1. 开发者账户要求
- ✅ Apple Developer Program 账户（99美元/年）
- ✅ 已登录Xcode的Apple ID
- ✅ 有效的开发证书和分发证书

### 2. 设备管理
- **注册测试设备**：在Apple Developer网站添加设备UDID
- **设备限制**：个人开发者账户最多支持100台测试设备

## 二、构建可分发版本

### 方法1：TestFlight分发（推荐）

#### 步骤1：创建App Store Connect记录
1. 登录 [App Store Connect](https://appstoreconnect.apple.com/)
2. 点击「我的App」→ 「+」 → 「新建App」
3. 填写应用信息：
   - 平台：iOS
   - 名称：应用名称
   - 主要语言：中文
   - Bundle ID：与Xcode中一致
   - SKU：唯一标识符
   - 用户访问权限：完整访问

#### 步骤2：配置Xcode项目
1. 打开 `ios/Runner.xcworkspace`
2. 选择Runner项目 → Signing & Capabilities
3. 确保：
   - Bundle ID与App Store Connect一致
   - Team选择您的开发团队
   - Automatically manage signing已勾选

#### 步骤3：构建并上传到TestFlight
1. 顶部菜单：`Product` → `Archive`
2. 归档完成后，点击「Distribute App」
3. 选择「App Store Connect」→ 「Next」
4. 选择「Upload」→ 「Next」
5. 配置上传选项：
   - 勾选「Include bitcode for iOS content」
   - 勾选「Upload your app's symbols to receive symbolicated reports from Apple」
6. 点击「Upload」完成上传

#### 步骤4：在TestFlight中添加测试员
1. 登录App Store Connect
2. 选择您的应用 → 「TestFlight」→ 「内部测试」
3. 点击「+」添加测试员（使用Apple ID）
4. 测试员会收到邀请邮件，通过TestFlight安装应用

### 方法2：Ad Hoc分发

#### 步骤1：构建Ad Hoc版本
1. 顶部菜单：`Product` → `Archive`
2. 归档完成后，点击「Distribute App」
3. 选择「Ad Hoc」→ 「Next」
4. 选择「Automatically manage signing」→ 「Next」
5. 选择要包含的测试设备 → 「Next」
6. 点击「Export」导出.ipa文件

#### 步骤2：分发Ad Hoc版本
1. 通过邮件发送.ipa文件
2. 收件人使用以下方法安装：
   - **Apple Configurator 2**：拖放.ipa到已连接的设备
   - **第三方工具**：如TestFlight、Firebase App Distribution

### 方法3：企业级分发

#### 前提条件
- ✅ Apple Developer Enterprise Program 账户（299美元/年）
- ✅ 企业分发证书

#### 构建步骤
1. 顶部菜单：`Product` → `Archive`
2. 点击「Distribute App」→ 「Enterprise」→ 「Next」
3. 配置导出选项 → 点击「Export」
4. 生成的.ipa文件可通过以下方式分发：
   - 企业内部网站下载
   - 邮件直接发送
   - 移动设备管理（MDM）系统

## 三、分发后管理

### 1. 版本更新
- 每次更新需增加`CFBundleVersion`和`CFBundleShortVersionString`
- 重新构建并上传新版本

### 2. 测试反馈收集
- 使用TestFlight内置的反馈功能
- 集成第三方崩溃分析工具（如Firebase Crashlytics）

### 3. 有效期管理
- **TestFlight**：测试版本有效期为90天
- **Ad Hoc**：有效期为1年
- **企业分发**：有效期为1年

## 四、常见问题

### Q1：构建失败提示缺少证书
A：登录Xcode的Preferences → Accounts，确保开发团队和证书有效

### Q2：测试设备无法安装
A：检查设备UDID是否已在Apple Developer账户中注册

### Q3：应用安装后闪退
A：确保证书有效，检查崩溃日志（Xcode → Window → Devices and Simulators）

### Q4：TestFlight邀请未收到
A：检查邮件垃圾信箱，确保使用正确的Apple ID

## 五、注意事项

1. **遵守App Store审查指南**：即使是TestFlight版本，也需符合Apple的内容政策
2. **保护分发链接**：Ad Hoc和企业分发链接不要公开分享
3. **定期更新证书**：证书过期前及时更新，避免应用无法运行
4. **保留归档文件**：每次构建的归档文件需妥善保存，用于后续调试

## 六、其他分发选项

### 1. App Store正式发布
如果您准备将应用上架App Store：
1. 完成App Store Connect中的所有元数据填写
2. 上传构建版本
3. 提交审核
4. 审核通过后，应用将在App Store上架

### 2. Firebase App Distribution
提供更便捷的测试分发管理：
1. 集成Firebase SDK到应用
2. 在Firebase控制台创建应用
3. 上传.ipa文件
4. 邀请测试员并收集反馈

---

按照以上步骤，您可以成功构建并分发iOS可安装版本。如需进一步帮助，请随时咨询。