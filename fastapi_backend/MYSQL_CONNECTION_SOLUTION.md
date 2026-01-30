# MySQL连接问题解决方案

## 问题分析

根据测试结果，我们确认了以下问题：

```
❌ 连接失败: (1045, "Access denied for user 'root'@'192.168.65.1' (using password: YES)")
```

**核心原因**：
- MySQL服务器识别连接请求来自IP地址 `192.168.65.1`（网络桥接地址）
- 而不是本地回环地址 `127.0.0.1` 或 `localhost`
- MySQL的`root`用户可能只被允许从特定IP地址连接
- 或者使用了不兼容的认证插件

## 解决方案

### 第一步：在MySQL Workbench中执行授权命令

请打开MySQL Workbench，在SQL编辑器中执行以下命令：

```sql
-- 1. 切换到MySQL系统数据库
USE mysql;

-- 2. 查看当前root用户的授权情况
SELECT Host, User, plugin FROM user WHERE User = 'root';

-- 3. 为root用户启用从任何IP地址连接的权限
GRANT ALL PRIVILEGES ON *.* TO 'root'@'%' IDENTIFIED BY '123456' WITH GRANT OPTION;

-- 4. 修改root用户的认证插件为mysql_native_password（解决兼容性问题）
ALTER USER 'root'@'%' IDENTIFIED WITH mysql_native_password BY '123456';

-- 5. 刷新权限设置
FLUSH PRIVILEGES;

-- 6. 验证修改结果
SELECT Host, User, plugin FROM user WHERE User = 'root';
```

执行后请点击"闪电"图标运行这些命令。

### 第二步：修改FastAPI配置

1. **更新.env文件**：

```env
# 使用localhost作为主机地址
DATABASE_URL=mysql+pymysql://root:123456@localhost:3306/sentensense

# 或者尝试使用192.168.65.1（如果其他方法失败）
# DATABASE_URL=mysql+pymysql://root:123456@192.168.65.1:3306/sentensense
```

2. **确保安装了必要的依赖**：

```bash
cd /Users/jingjing/Documents/trae_projects/sentensense/fastapi_backend
pip install pymysql python-dotenv
```

### 第三步：重启FastAPI服务

```bash
# 先停止当前运行的服务（如果有）
# Ctrl+C

# 重新启动服务
uvicorn main:app --reload --host 127.0.0.1 --port 8000
```

## 验证步骤

1. **运行测试脚本**：

```bash
python test_mysql_connection.py
```

2. **检查FastAPI日志**：

```
INFO:     Application startup complete.
```

3. **访问API文档**：

打开浏览器访问 `http://127.0.0.1:8000/docs`

4. **测试quotes端点**：

点击"Try it out"按钮，然后点击"Execute"按钮，查看是否能获取到名言数据。

## 备用方案：创建新的MySQL用户

如果上述方法仍然失败，可以尝试创建一个新的MySQL用户：

```sql
-- 创建新用户
CREATE USER 'sentensense'@'%' IDENTIFIED BY 'sentensense_password';

-- 授予权限
GRANT ALL PRIVILEGES ON sentensense.* TO 'sentensense'@'%' WITH GRANT OPTION;

-- 修改认证插件
ALTER USER 'sentensense'@'%' IDENTIFIED WITH mysql_native_password BY 'sentensense_password';

-- 刷新权限
FLUSH PRIVILEGES;
```

然后在.env文件中使用新用户：

```env
DATABASE_URL=mysql+pymysql://sentensense:sentensense_password@localhost:3306/sentensense
```

## 故障排除

如果仍然遇到问题，请检查：

1. **MySQL服务是否运行**：
   ```bash
   # macOS
   brew services status mysql
   
   # 启动MySQL
   brew services start mysql
   ```

2. **防火墙设置**：
   - 确保3306端口未被防火墙阻止

3. **连接字符串格式**：
   - 确保密码中没有特殊字符
   - 如果有特殊字符，需要进行URL编码（如`@`编码为`%40`）

4. **查看MySQL错误日志**：
   ```bash
   # macOS
   tail -n 50 /usr/local/var/mysql/$(hostname).err
   ```

如果您需要进一步的帮助，请提供以下信息：
- MySQL版本
- MySQL Workbench中执行`SELECT Host, User, plugin FROM user WHERE User = 'root';`的结果
- MySQL错误日志的相关部分

希望这个解决方案能帮助您解决MySQL连接问题！
