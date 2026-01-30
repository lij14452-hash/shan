import requests
import json

# API基础URL
BASE_URL = "http://127.0.0.1:8000"
API_V1_STR = "/api/v1"

# 测试用户数据
test_user = {
    "username": "testuser123",
    "email": "testuser123@example.com",
    "password": "testpassword123",
    "nickname": "测试用户"
}

# 测试用户注册
def test_register():
    print("=== 测试用户注册功能 ===")
    
    url = f"{BASE_URL}{API_V1_STR}/register"
    
    try:
        response = requests.post(url, json=test_user)
        response_data = response.json()
        
        if response.status_code == 200:
            print("✅ 用户注册成功!")
            print(f"   用户ID: {response_data['user']['id']}")
            print(f"   用户名: {response_data['user']['username']}")
            print(f"   邮箱: {response_data['user']['email']}")
            print(f"   昵称: {response_data['user']['nickname']}")
            print(f"   访问令牌: {response_data['access_token'][:20]}...")
            return response_data
        else:
            print(f"❌ 用户注册失败: {response.status_code}")
            print(f"   错误信息: {response_data}")
            return None
            
    except Exception as e:
        print(f"❌ 注册请求失败: {e}")
        return None

# 测试用户登录
def test_login():
    print("\n=== 测试用户登录功能 ===")
    
    url = f"{BASE_URL}{API_V1_STR}/login"
    
    # 使用OAuth2密码流格式
    login_data = {
        "username": test_user["username"],
        "password": test_user["password"]
    }
    
    try:
        response = requests.post(url, data=login_data)
        response_data = response.json()
        
        if response.status_code == 200:
            print("✅ 用户登录成功!")
            print(f"   访问令牌: {response_data['access_token'][:20]}...")
            print(f"   令牌类型: {response_data['token_type']}")
            return response_data
        else:
            print(f"❌ 用户登录失败: {response.status_code}")
            print(f"   错误信息: {response_data}")
            return None
            
    except Exception as e:
        print(f"❌ 登录请求失败: {e}")
        return None

# 测试获取当前用户信息
def test_get_current_user(access_token):
    print("\n=== 测试获取当前用户信息功能 ===")
    
    url = f"{BASE_URL}{API_V1_STR}/users/me"
    headers = {
        "Authorization": f"Bearer {access_token}"
    }
    
    try:
        response = requests.get(url, headers=headers)
        response_data = response.json()
        
        if response.status_code == 200:
            print("✅ 获取用户信息成功!")
            print(f"   用户ID: {response_data['id']}")
            print(f"   用户名: {response_data['username']}")
            print(f"   邮箱: {response_data['email']}")
            print(f"   昵称: {response_data['nickname']}")
            print(f"   头像颜色: {response_data['avatar_color']}")
            print(f"   账号状态: {'活跃' if response_data['is_active'] else '禁用'}")
            return response_data
        else:
            print(f"❌ 获取用户信息失败: {response.status_code}")
            print(f"   错误信息: {response_data}")
            return None
            
    except Exception as e:
        print(f"❌ 获取用户信息请求失败: {e}")
        return None

# 测试获取用户偏好设置
def test_get_user_preferences(access_token):
    print("\n=== 测试获取用户偏好设置功能 ===")
    
    url = f"{BASE_URL}{API_V1_STR}/users/me/preferences"
    headers = {
        "Authorization": f"Bearer {access_token}"
    }
    
    try:
        response = requests.get(url, headers=headers)
        response_data = response.json()
        
        if response.status_code == 200:
            print("✅ 获取用户偏好设置成功!")
            print(f"   主题: {response_data['theme']}")
            print(f"   语言: {response_data['language']}")
            print(f"   启用通知: {response_data['enable_notifications']}")
            print(f"   启用动画: {response_data['enable_animations']}")
            print(f"   默认分类: {response_data['default_category']}")
            print(f"   自动播放: {response_data['auto_play']}")
            print(f"   自动播放间隔: {response_data['auto_play_interval']}")
            return response_data
        else:
            print(f"❌ 获取用户偏好设置失败: {response.status_code}")
            print(f"   错误信息: {response_data}")
            return None
            
    except Exception as e:
        print(f"❌ 获取用户偏好设置请求失败: {e}")
        return None

# 主函数
def main():
    print("开始测试用户认证功能...\n")
    
    # 1. 测试注册
    register_result = test_register()
    
    if register_result:
        # 2. 测试登录
        login_result = test_login()
        
        if login_result:
            access_token = login_result["access_token"]
            
            # 3. 测试获取当前用户信息
            test_get_current_user(access_token)
            
            # 4. 测试获取用户偏好设置
            test_get_user_preferences(access_token)
    
    print("\n所有认证功能测试完成!")

if __name__ == "__main__":
    main()
