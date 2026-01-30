# iOS可安装包(.ipa)生成指南

## 正确生成方法（Apple官方推荐）

### 1. 打开Xcode工作区
```bash
open ios/Runner.xcworkspace
```

### 2. 选择构建目标
- 在Xcode顶部工具栏，将设备选择从**iPhone 14 Pro Max**切换为**Generic iOS Device**或**Any iOS Device (arm64)**
- 确保选择的是真机目标，而不是模拟器

### 3. 执行Archive操作
1. 顶部菜单选择：`Product` → `Archive`
2. Xcode会自动构建并归档您的应用
3. 等待归档完成（可能需要几分钟）

### 4. 导出应用
1. 归档完成后，会自动打开**Organizer**窗口
2. 选择刚刚创建的归档 → 点击**Distribute App**按钮
3. 选择分发方法：
   - **Ad Hoc**：用于测试设备（需要在Apple开发者账户中注册设备UDID）
   - **Development**：仅用于开发团队内部测试
   - **Enterprise**：企业级分发（需要企业开发者账户）
   - **App Store Connect**：上传到App Store或TestFlight

### 5. 配置导出选项
1. 选择**Automatically manage signing**（自动管理签名）
2. Xcode会自动选择您的开发团队和证书
3. 点击**Next**继续

### 6. 生成.ipa文件
1. 选择导出位置
2. 点击**Export**按钮
3. Xcode会生成包含所有依赖和签名的.ipa文件

## 如何使用.ipa文件

### 方法1：通过Apple Configurator 2安装（推荐）
1. 在Mac上安装**Apple Configurator 2**（App Store免费下载）
2. 用USB线连接iOS设备
3. 打开Apple Configurator 2 → 选择设备
4. 拖放.ipa文件到设备上
5. 等待安装完成

### 方法2：通过TestFlight分发（需开发者账户）
1. 在Xcode中选择**App Store Connect**分发方法
2. 上传到App Store Connect
3. 邀请测试用户到TestFlight
4. 用户通过TestFlight应用安装

### 方法3：通过Xcode安装（开发者使用）
1. 用USB线连接设备
2. 打开Xcode → **Window** → **Devices and Simulators**
3. 选择设备 → 点击**+**按钮
4. 选择.ipa文件进行安装

## 注意事项

1. **签名要求**：
   - 必须有有效的Apple开发者账户
   - 设备必须在开发者账户中注册（Ad Hoc/Development）
   - 证书必须有效且未过期

2. **安装限制**：
   - 个人开发者账户最多支持10台测试设备
   - Ad Hoc应用有效期为1年
   - 免费开发者账户的应用有效期为7天

3. **常见问题**：
   - 安装失败：检查设备UDID是否已注册，证书是否有效
   - 应用崩溃：确保签名配置正确，设备系统版本兼容
   - 无法打开：在设备上信任开发者证书（设置 → 通用 → 设备管理）

## 替代方案

如果没有开发者账户，可以生成**模拟器版本**：
```bash
flutter build ios --release --simulator
```

生成的.app文件位置：`build/ios/iphonesimulator/Runner.app`

此版本仅适用于iOS模拟器，无法安装到真实设备。