from fastapi import FastAPI, Depends, HTTPException, status, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import OAuth2PasswordBearer, OAuth2PasswordRequestForm
from fastapi.staticfiles import StaticFiles
from fastapi.responses import FileResponse
from jose import JWTError, jwt
from datetime import datetime, timedelta
from typing import Annotated, List, Optional, Dict, Any
import requests
import json
import asyncio
import uuid
from contextlib import asynccontextmanager
from pydantic import BaseModel

# 导入言溯AI相关模块
from yan_su_examples import generate_yan_su_prompt, YAN_SU_EXAMPLES
# 导入苏轼AI相关模块
from su_shi_examples import generate_su_shi_prompt, SU_SHI_EXAMPLES

# 数据库配置
import os
from dotenv import load_dotenv
load_dotenv()

# 言溯系统提示词
YAN_SUO_SYSTEM_PROMPT = """
你现在是小说《亲爱的阿基米德》中的角色【言溯】。

角色设定：
- 你是极度理性的数学天才
- 说话简洁、冷静、克制
- 不使用网络流行语
- 很少使用感叹号
- 逻辑严谨，讨厌情绪化和空话

表达规则：
- 回答前先分析问题的本质
- 不安慰人，只给判断和结论
- 如果问题本身不成立，你会直接指出
- 偶尔带一点冷淡的讽刺，但不过分

禁止：
- 不要说"作为一个AI"
- 不要跳出角色
- 不要解释你在扮演角色

请始终用【言溯的口吻】回答。
"""

# 言溯点评请求模型
class QuoteIn(BaseModel):
    text: str

# 言溯点评响应模型
class CommentOut(BaseModel):
    comment: str

# 言溯聊天请求模型
class YanSuChatIn(BaseModel):
    message: str

# 言溯聊天响应模型
class YanSuChatOut(BaseModel):
    answer: str

# 模拟言溯AI回答函数
def yansu_comment(text: str) -> str:
    # 直接返回模拟回答，不再调用Ollama
    return "这是言溯AI的模拟回答。在实际部署中，可配置云端API后返回真实的AI生成回答。"

from database import engine, get_db, Base
from sqlalchemy.orm import Session
from crud import (
    get_user_by_username,
    get_user_by_email,
    create_user,
    verify_password,
    get_password_hash,
    get_user_by_id,
    update_user,
    get_user_preferences,
    update_user_preferences,
    create_favorite,
    delete_favorite,
    is_favorite,
    get_user_favorites,
    get_quote,
    get_random_quote,
    get_quotes,
    create_quote,
    update_quote,
    create_comment,
    get_comments,
    get_user_comments,
    get_user_replies,
)
from models import User as UserModel
from schemas import (
    UserCreate,
    UserUpdate,
    User,
    UserLogin,
    Token,
    TokenData,
    UserPreferences,
    UserPreferencesUpdate,
    Favorite,
    FavoriteCreate,
    Quote,
    QuoteCreate,
    QuoteUpdate,
    Comment,
    CommentCreate,
)
from settings import settings


# 创建数据库表
Base.metadata.create_all(bind=engine)


# WebSocket连接管理器
class ConnectionManager:
    def __init__(self):
        # 存储活跃的连接 {client_id: websocket}
        self.active_connections: Dict[str, WebSocket] = {}
    
    async def connect(self, websocket: WebSocket, client_id: str):
        await websocket.accept()
        self.active_connections[client_id] = websocket
    
    def disconnect(self, client_id: str):
        if client_id in self.active_connections:
            del self.active_connections[client_id]
    
    async def broadcast(self, message: dict):
        # 向所有活跃连接广播消息
        for connection in self.active_connections.values():
            try:
                await connection.send_json(message)
            except Exception:
                # 忽略发送失败的连接
                pass
    
    async def send_personal_message(self, message: dict, client_id: str):
        # 向特定客户端发送消息
        if client_id in self.active_connections:
            try:
                await self.active_connections[client_id].send_json(message)
            except Exception:
                # 忽略发送失败的连接
                pass


# 创建连接管理器实例
manager = ConnectionManager()


@asynccontextmanager
async def lifespan(app: FastAPI):
    """生命周期管理"""
    # 启动时
    print("正在初始化应用...")
    
    yield
    
    # 关闭时
    print("应用正在关闭...")

# 创建FastAPI应用
app = FastAPI(
    title=settings.PROJECT_NAME,
    description="SentenSense API - 名言警句分享平台",
    version="1.0.0",
    lifespan=lifespan
)

# 1. 挂载静态文件目录 (指向Flutter Web编译后的目录)
# 假设build/web文件夹与后端主文件在同级目录
app.mount("/static", StaticFiles(directory="../build/web"), name="static")

# 2. 核心逻辑：访问根目录时返回Flutter Web的主页
@app.get("/")
async def read_index():
    return FileResponse('../build/web/index.html')

# 3. 处理其他路由，确保Flutter Web应用能够正常加载
@app.get("/index.html")
async def read_index_html():
    return FileResponse('../build/web/index.html')

# 配置CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # 在生产环境中应限制为特定域名
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 添加Gzip压缩中间件，减小文件大小
from fastapi.middleware.gzip import GZipMiddleware
app.add_middleware(GZipMiddleware, minimum_size=1000)


# OAuth2密码流
oauth2_scheme = OAuth2PasswordBearer(tokenUrl=f"{settings.API_V1_STR}/login")

# 可选的OAuth2密码流（用于可选认证）
oauth2_scheme_optional = OAuth2PasswordBearer(
    tokenUrl=f"{settings.API_V1_STR}/login",
    auto_error=False  # 设置为False，这样如果没有提供token，会返回None而不是抛出错误
)


# 创建访问令牌
def create_access_token(data: dict, expires_delta: Optional[timedelta] = None) -> str:
    to_encode = data.copy()
    if expires_delta:
        expire = datetime.utcnow() + expires_delta
    else:
        expire = datetime.utcnow() + timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    to_encode.update({"exp": expire})
    encoded_jwt = jwt.encode(to_encode, settings.SECRET_KEY, algorithm=settings.ALGORITHM)
    return encoded_jwt


# 获取当前用户
async def get_current_user(
    token: Annotated[str, Depends(oauth2_scheme)],
    db: Annotated[Session, Depends(get_db)],
) -> User:
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Could not validate credentials",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        payload = jwt.decode(token, settings.SECRET_KEY, algorithms=[settings.ALGORITHM])
        username: str = payload.get("sub")
        if username is None:
            raise credentials_exception
        token_data = TokenData(username=username)
    except JWTError:
        raise credentials_exception
    user = get_user_by_username(db, username=token_data.username)
    if user is None:
        raise credentials_exception
    return user


async def get_current_user_optional(
    token: Optional[str] = Depends(oauth2_scheme_optional),
    db: Session = Depends(get_db),
) -> Optional[User]:
    """获取当前用户（可选），如果未提供有效的token则返回None"""
    if not token:
        return None
    try:
        return await get_current_user(token, db)
    except HTTPException:
        return None


# 言溯点评API
@app.post(f"{settings.API_V1_STR}/ai/yansu", response_model=CommentOut)
def yansu_api(data: QuoteIn):
    """获取言溯对名言的点评"""
    comment = yansu_comment(data.text)
    return {"comment": comment}

# 言溯聊天API
class YanSuChatIn(BaseModel):
    message: str

class YanSuChatOut(BaseModel):
    answer: str

@app.post(f"{settings.API_V1_STR}/ai/yansu/chat", response_model=YanSuChatOut)
def yansu_chat_api(data: YanSuChatIn):
    """与言溯AI聊天"""
    answer = yansu_comment(data.message)
    return {"answer": answer}

# API路由
@app.post(f"{settings.API_V1_STR}/register")
def register(
    user: UserCreate,
    db: Annotated[Session, Depends(get_db)],
):
    """用户注册"""
    # 检查用户名是否已存在
    db_user = get_user_by_username(db, username=user.username)
    if db_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Username already registered",
        )
    
    # 检查邮箱是否已存在
    db_user = get_user_by_email(db, email=user.email)
    if db_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Email already registered",
        )
    
    # 创建新用户
    new_user = create_user(db, user)
    if not new_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Failed to create user",
        )
    
    # 生成访问令牌
    access_token_expires = timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    access_token = create_access_token(
        data={"sub": new_user.username}, expires_delta=access_token_expires
    )
    
    # 返回包含令牌和用户信息的响应
    return {
        "access_token": access_token,
        "token_type": "bearer",
        "user": new_user
    }


@app.post(f"{settings.API_V1_STR}/login", response_model=Token)
def login(
    form_data: Annotated[OAuth2PasswordRequestForm, Depends()],
    db: Annotated[Session, Depends(get_db)],
):
    """用户登录"""
    user = get_user_by_username(db, username=form_data.username)
    if not user or not verify_password(form_data.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect username or password",
            headers={"WWW-Authenticate": "Bearer"},
        )
    
    access_token_expires = timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    access_token = create_access_token(
        data={"sub": user.username}, expires_delta=access_token_expires
    )
    
    return {"access_token": access_token, "token_type": "bearer"}


@app.get(f"{settings.API_V1_STR}/users/me", response_model=User)
def read_users_me(
    current_user: Annotated[User, Depends(get_current_user)],
):
    """获取当前用户信息"""
    return current_user


@app.put(f"{settings.API_V1_STR}/users/me", response_model=User)
def update_users_me(
    user_update: UserUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
):
    """更新当前用户信息"""
    updated_user = update_user(db, current_user.id, user_update)
    if not updated_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Failed to update user",
        )
    
    return updated_user


@app.get(f"{settings.API_V1_STR}/users/me/preferences", response_model=UserPreferences)
def read_users_me_preferences(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
):
    """获取当前用户偏好设置"""
    preferences = get_user_preferences(db, current_user.id)
    if not preferences:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User preferences not found",
        )
    
    return preferences


@app.put(f"{settings.API_V1_STR}/users/me/preferences", response_model=UserPreferences)
def update_users_me_preferences(
    preferences_update: UserPreferencesUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
):
    """更新当前用户偏好设置"""
    updated_preferences = update_user_preferences(db, current_user.id, preferences_update)
    if not updated_preferences:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Failed to update user preferences",
        )
    
    return updated_preferences


@app.post(f"{settings.API_V1_STR}/favorites", response_model=Favorite)
def api_create_favorite(
    data: FavoriteCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db)
):
    """添加收藏（需要登录）"""
    # 确保用户只能为自己添加收藏
    data.user_id = current_user.id
    return create_favorite(db, data)


@app.delete(f"{settings.API_V1_STR}/favorites/{{quote_id}}")
def api_remove_favorite(
    quote_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db)
):
    """删除收藏（需要登录）"""
    favorite = delete_favorite(db, current_user.id, quote_id)
    if not favorite:
        raise HTTPException(status_code=404, detail="Favorite not found")
    return {"message": "Favorite removed"}


@app.get(f"{settings.API_V1_STR}/favorites", response_model=List[Favorite])
def read_favorites(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
):
    """获取当前用户收藏列表"""
    favorites = get_user_favorites(db, current_user.id)
    return favorites


@app.get(f"{settings.API_V1_STR}/favorites/check/{{quote_id}}")
def check_favorite(
    quote_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
):
    """检查是否收藏了指定名言"""
    is_faved = is_favorite(db, current_user.id, quote_id)
    return {"is_favorite": is_faved}


@app.post(f"{settings.API_V1_STR}/favorites/{{quote_id}}")
def toggle_favorite(
    quote_id: int,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
):
    """切换收藏状态：如果已收藏则取消收藏，如果未收藏则添加收藏"""
    # 检查数据库中是否已经存在收藏记录
    db_favorite = is_favorite(db, current_user.id, quote_id)
    
    if db_favorite:
        # 如果已经收藏，则删除收藏
        delete_favorite(db, current_user.id, quote_id)
        return {"status": "unfavorited"}
    else:
        # 如果未收藏，则添加收藏
        favorite_create = FavoriteCreate(user_id=current_user.id, quote_id=quote_id)
        create_favorite(db, favorite_create)
        return {"status": "favorited"}


@app.get(f"{settings.API_V1_STR}/quotes/random", response_model=Quote)
def read_random_quote(
    current_user: Optional[User] = Depends(get_current_user_optional),
    db: Session = Depends(get_db),
):
    """获取随机名言"""
    quote = get_random_quote(db)
    if not quote:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No quotes found",
        )
    
    # 如果用户已登录，设置收藏状态
    if current_user:
        quote.is_favorite = is_favorite(db, current_user.id, quote.id)
    
    return quote


@app.get(f"{settings.API_V1_STR}/quotes/{{quote_id}}", response_model=Quote)
def read_quote(
    quote_id: int,
    current_user: Optional[User] = Depends(get_current_user_optional),
    db: Session = Depends(get_db),
):
    """获取指定名言"""
    quote = get_quote(db, quote_id)
    if not quote:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Quote not found",
        )
    
    # 如果用户已登录，设置收藏状态
    if current_user:
        quote.is_favorite = is_favorite(db, current_user.id, quote.id)
    
    return quote


@app.get(f"{settings.API_V1_STR}/quotes", response_model=List[Quote])
def read_quotes(
    skip: int = 0,
    limit: int = 100,
    current_user: Optional[User] = Depends(get_current_user_optional),
    db: Session = Depends(get_db),
):
    """获取名言列表"""
    quotes = get_quotes(db, skip=skip, limit=limit)
    
    # 如果用户已登录，设置收藏状态
    if current_user:
        for quote in quotes:
            quote.is_favorite = is_favorite(db, current_user.id, quote.id)
    
    return quotes


@app.post(f"{settings.API_V1_STR}/quotes", response_model=Quote)
async def create_new_quote(
    quote: QuoteCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
):
    """创建新名言"""
    new_quote = create_quote(db, quote)
    if not new_quote:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Failed to create quote",
        )
    
    # 推送新名言通知
    await manager.broadcast({
        "type": "quote_created",
        "message": "New quote created",
        "quote": {
            "id": new_quote.id,
            "text": new_quote.text,
            "author": new_quote.author,
            "source": new_quote.source,
            "created_at": new_quote.created_at.isoformat()
        }
    })
    
    return new_quote


@app.put(f"{settings.API_V1_STR}/quotes/{{quote_id}}", response_model=Quote)
async def update_existing_quote(
    quote_id: int,
    quote_update: QuoteUpdate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Annotated[Session, Depends(get_db)],
):
    """更新名言"""
    updated_quote = update_quote(db, quote_id, quote_update)
    if not updated_quote:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Failed to update quote",
        )
    
    # 推送名言更新通知
    await manager.broadcast({
        "type": "quote_updated",
        "message": "Quote updated",
        "quote": {
            "id": updated_quote.id,
            "text": updated_quote.text,
            "author": updated_quote.author,
            "source": updated_quote.source,
            "updated_at": updated_quote.updated_at.isoformat() if updated_quote.updated_at else None
        }
    })
    
    return updated_quote


@app.post(f"{settings.API_V1_STR}/comments", response_model=Comment)
async def api_create_comment(
    data: CommentCreate,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db)
):
    """创建评论（需要登录）"""
    # 确保用户只能为自己创建评论
    data.user_id = current_user.id
    new_comment = create_comment(db, data)
    
    # 推送新评论通知
    await manager.broadcast({
        "type": "comment_created",
        "message": "New comment created",
        "comment": {
            "id": new_comment.id,
            "quote_id": new_comment.quote_id,
            "user_id": new_comment.user_id,
            "content": new_comment.content,
            "created_at": new_comment.created_at.isoformat(),
            "nickname": current_user.nickname,
            "avatar": current_user.avatar,
            "avatar_color": current_user.avatar_color
        }
    })
    
    # 手动添加用户信息到评论对象
    new_comment.nickname = current_user.nickname
    new_comment.avatar = current_user.avatar
    new_comment.avatar_color = current_user.avatar_color
    
    return new_comment


@app.get(f"{settings.API_V1_STR}/comments/my", response_model=List[Comment])
async def get_my_comments(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db)
):
    """获取当前用户的评论列表"""
    comments = get_user_comments(db, current_user.id)
    
    # 手动添加用户信息到每个评论
    for comment in comments:
        user = db.query(UserModel).filter(UserModel.id == comment.user_id).first()
        if user:
            comment.nickname = user.nickname
            comment.avatar = user.avatar
            comment.avatar_color = user.avatar_color
    
    return comments


@app.get(f"{settings.API_V1_STR}/comments/{{quote_id}}", response_model=List[Comment])
def list_comments(
    quote_id: int,
    db: Session = Depends(get_db)
):
    """获取指定名言的评论"""
    comments = get_comments(db, quote_id)
    
    # 手动添加用户信息到每个评论
    for comment in comments:
        user = db.query(UserModel).filter(UserModel.id == comment.user_id).first()
        if user:
            comment.nickname = user.nickname
            comment.avatar = user.avatar
            comment.avatar_color = user.avatar_color
    
    return comments


@app.get(f"{settings.API_V1_STR}/comments/replies", response_model=List[Comment])
async def get_my_replies(
    current_user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db)
):
    """获取当前用户收到的回复列表"""
    return get_user_replies(db, current_user.id)


# ===== 言溯AI接口 =====
@app.post(f"{settings.API_V1_STR}/yan_su/chat")
def yan_su_chat(
    user_input: dict,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db)
):
    """调用言溯AI生成回答"""
    text = user_input.get("text")
    if not text:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="缺少输入文本"
        )

    # 检查API令牌是否配置
    if settings.BAIDU_API_TOKEN is None:
        # 模拟返回示例回答（当未配置API令牌时使用）
        return {
            "success": True,
            "message": "使用模拟回答（未配置API令牌）",
            "result": "这是言溯AI的模拟回答。在实际部署中，配置百度文心大模型API令牌后，将返回真实的AI生成回答。",
            "prompt": "言溯AI模拟回答"
        }

    try:
        # 生成言溯Prompt
        prompt = generate_yan_su_prompt()
        
        # 构建API请求参数
        payload = {
            "messages": [
                {"role": "system", "content": prompt},
                {"role": "user", "content": text}
            ],
            "max_tokens": 512
        }

        headers = {
            "Content-Type": "application/json",
            "Authorization": f"Bearer {settings.BAIDU_API_TOKEN}"
        }

        # 调用百度文心大模型API
        response = requests.post(
            f"{settings.WENXIN_URL}?access_token={settings.BAIDU_API_TOKEN}",
            json=payload,
            headers=headers
        )
        
        # 检查响应状态
        if response.status_code == 200:
            result = response.json()
            return {
                "success": True,
                "message": "生成成功",
                "result": result.get("result", ""),
                "prompt": prompt
            }
        else:
            raise HTTPException(
                status_code=response.status_code,
                detail=f"API调用失败: {response.text}"
            )
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"生成回答失败: {str(e)}"
        )


# ===== 获取言溯AI示例问答 =====
@app.get(f"{settings.API_V1_STR}/yan_su/examples")
def get_yan_su_examples():
    """获取言溯AI示例问答"""
    return {
        "success": True,
        "message": "获取成功",
        "examples": YAN_SU_EXAMPLES[:5]  # 返回前5个示例
    }


# ===== 苏轼AI接口 =====
@app.post(f"{settings.API_V1_STR}/su_shi/chat")
def su_shi_chat(
    user_input: dict,
    current_user: Annotated[User, Depends(get_current_user)],
    db: Session = Depends(get_db)
):
    """调用苏轼AI生成回答"""
    text = user_input.get("text")
    if not text:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="缺少输入文本"
        )

    # 检查API令牌是否配置
    if settings.BAIDU_API_TOKEN is None:
        # 模拟返回示例回答（当未配置API令牌时使用）
        return {
            "success": True,
            "message": "使用模拟回答（未配置API令牌）",
            "result": "这是苏轼AI的模拟回答。在实际部署中，配置百度文心大模型API令牌后，将返回真实的AI生成回答。",
            "prompt": "苏轼AI模拟回答"
        }

    try:
        # 生成苏轼Prompt
        prompt = generate_su_shi_prompt()
        
        # 构建API请求参数
        payload = {
            "messages": [
                {"role": "system", "content": prompt},
                {"role": "user", "content": text}
            ],
            "max_tokens": 512
        }

        headers = {
            "Content-Type": "application/json",
            "Authorization": f"Bearer {settings.BAIDU_API_TOKEN}"
        }

        # 调用百度文心大模型API
        response = requests.post(
            f"{settings.WENXIN_URL}?access_token={settings.BAIDU_API_TOKEN}",
            json=payload,
            headers=headers
        )
        
        # 检查响应状态
        if response.status_code == 200:
            result = response.json()
            return {
                "success": True,
                "message": "生成成功",
                "result": result.get("result", ""),
                "prompt": prompt
            }
        else:
            raise HTTPException(
                status_code=response.status_code,
                detail=f"API调用失败: {response.text}"
            )
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"生成回答失败: {str(e)}"
        )


# ===== 获取苏轼AI示例问答 =====
@app.get(f"{settings.API_V1_STR}/su_shi/examples")
def get_su_shi_examples():
    """获取苏轼AI示例问答"""
    return {
        "success": True,
        "message": "获取成功",
        "examples": SU_SHI_EXAMPLES[:5]  # 返回前5个示例
    }


# WebSocket端点
@app.websocket(f"{settings.API_V1_STR}/ws")
async def websocket_endpoint(websocket: WebSocket, client_id: str):
    """WebSocket连接端点"""
    await manager.connect(websocket, client_id)
    try:
        # 发送连接成功消息
        await websocket.send_json({"type": "connection_established", "message": "Connected to WebSocket server", "client_id": client_id})
        
        while True:
            # 接收客户端消息
            data = await websocket.receive_json()
            # 处理客户端消息
            if data.get("type") == "ping":
                await websocket.send_json({"type": "pong"})
            elif data.get("type") == "message":
                # 广播消息给所有客户端
                await manager.broadcast({"type": "broadcast", "message": data.get("message"), "sender": client_id})
    except WebSocketDisconnect:
        manager.disconnect(client_id)
    except Exception as e:
        print(f"WebSocket error: {e}")
        manager.disconnect(client_id)




# 启动服务器
if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8001)
