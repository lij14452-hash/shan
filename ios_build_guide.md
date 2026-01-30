# iOS安装包构建指南

## 第一步：配置Xcode签名（已完成）
✅ 您已经成功登录Apple ID并配置了个人团队

## 第二步：设置Runner项目签名

在Xcode中：
1. 打开ios/Runner.xcworkspace
2. 选择左侧导航栏中的"Runner"项目
3. 点击顶部的"Signing & Capabilities"标签
4. 确保"Automatically manage signing"选项已勾选
5. 在"Team"下拉菜单中选择您的个人团队："shanshan li (Personal Team)"
6. 等待Xcode自动生成证书和配置文件

## 第三步：重新构建iOS安装包

执行以下命令：
```bash
flutter build ios --release
```

## 第四步：查找安装包

构建成功后，安装包位于：
```
build/ios/iphoneos/Runner.app
```

## 第五步：生成.ipa文件（可选）

如果需要生成可通过iTunes安装的.ipa文件：
```bash
cd build/ios/iphoneos
zip -r Runner.ipa Runner.app
```

## 注意事项

1. 个人团队的证书只能在最多10台设备上安装应用
2. 应用在设备上的有效期为7天（需要定期重新构建安装）
3. 如果需要发布到App Store，需要加入Apple Developer Program（付费）

祝您构建成功！