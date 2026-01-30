from fastapi import FastAPI
from pydantic import BaseModel
from typing import Optional

# 创建FastAPI应用
app = FastAPI()

# 模拟数据库连接
class User(BaseModel):
    id: int
    username: str
    nickname: Optional[str] = None
    avatar: Optional[str] = None
    email: str

# 模拟数据库
mock_db = {
    1: User(
        id=1,
        username="test_user",
        nickname="测试用户",
        email="test@example.com"
    )
}

# 更新用户信息的接口
@app.put("/user/update")
async def update_user(user_id: int, nickname: Optional[str] = None, avatar: Optional[str] = None):
    if user_id not in mock_db:
        return {"status": "error", "message": "用户不存在"}
    
    # 更新用户信息
    user = mock_db[user_id]
    if nickname is not None:
        user.nickname = nickname
    if avatar is not None:
        user.avatar = avatar
    
    # 模拟数据库提交
    mock_db[user_id] = user
    
    return {"status": "success", "user": user}

# 获取用户信息的接口
@app.get("/user/{user_id}")
async def get_user(user_id: int):
    if user_id not in mock_db:
        return {"status": "error", "message": "用户不存在"}
    
    return {"status": "success", "user": mock_db[user_id]}

# 运行命令：uvicorn backend:app --reload
