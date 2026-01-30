import requests

print("测试后端服务...")
try:
    r = requests.get('http://localhost:8000')
    print(f'根路径状态码: {r.status_code}')
    print(f'根路径响应: {r.text[:100]}...')
except Exception as e:
    print(f'访问根路径时出错: {e}')

try:
    r = requests.get('http://localhost:8000/docs')
    print(f'Docs页面状态码: {r.status_code}')
    print(f'Docs页面响应: {r.text[:100]}...')
except Exception as e:
    print(f'访问Docs页面时出错: {e}')

print("测试完成")
