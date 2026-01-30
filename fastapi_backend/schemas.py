from pydantic import BaseModel, Field
from datetime import datetime
from typing import Optional, List
from enum import Enum


# 枚举类型：主题
class ThemeType(str, Enum):
    LIGHT = "light"
    DARK = "dark"
    AUTO = "auto"


# 枚举类型：语言
class LanguageType(str, Enum):
    EN = "en-US"
    ZH = "zh-CN"


# 响应：令牌
class Token(BaseModel):
    access_token: str
    token_type: str


# 请求：令牌数据
class TokenData(BaseModel):
    username: Optional[str] = None


# 请求：用户注册
class UserCreate(BaseModel):
    username: str = Field(..., min_length=3, max_length=50)
    email: str
    password: str = Field(..., min_length=6, max_length=100)
    nickname: Optional[str] = Field(None, max_length=50)
    avatar: Optional[str] = Field(None, max_length=255)


# 请求：用户登录
class UserLogin(BaseModel):
    username: str
    password: str


# 请求：更新用户资料
class UserUpdate(BaseModel):
    nickname: Optional[str] = Field(None, max_length=50)
    avatar: Optional[str] = Field(None, max_length=255)


# 响应：用户信息
class User(BaseModel):
    id: int
    username: str
    email: str
    nickname: Optional[str]
    avatar: Optional[str]
    avatar_color: str
    is_active: bool
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


# 请求：更新用户偏好设置
class UserPreferencesUpdate(BaseModel):
    theme: Optional[ThemeType] = None
    language: Optional[LanguageType] = None
    enable_notifications: Optional[bool] = None
    enable_animations: Optional[bool] = None
    default_category: Optional[str] = Field(None, max_length=50)
    auto_play: Optional[bool] = None
    auto_play_interval: Optional[int] = Field(None, gt=0, le=300)


# 响应：用户偏好设置
class UserPreferences(BaseModel):
    id: int
    user_id: int
    theme: ThemeType
    language: LanguageType
    enable_notifications: bool
    enable_animations: bool
    default_category: str
    auto_play: bool
    auto_play_interval: int
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


# 请求：添加收藏
class FavoriteCreate(BaseModel):
    user_id: int
    quote_id: int


# 响应：用户收藏
class Favorite(BaseModel):
    id: int
    user_id: int
    quote_id: int
    created_at: datetime

    class Config:
        from_attributes = True


# 请求：创建评论
class CommentCreate(BaseModel):
    user_id: Optional[int] = None
    quote_id: int
    content: str = Field(..., min_length=1, max_length=500)


# 响应：评论
class Comment(BaseModel):
    id: int
    user_id: int
    quote_id: int
    content: str
    created_at: datetime
    nickname: Optional[str] = None
    avatar: Optional[str] = None
    avatar_color: Optional[str] = None

    class Config:
        from_attributes = True
    
    @classmethod
    def model_validate(cls, obj, *args, **kwargs):
        # 处理关联的用户信息
        if hasattr(obj, 'user') and obj.user:
            return cls(
                id=obj.id,
                user_id=obj.user_id,
                quote_id=obj.quote_id,
                content=obj.content,
                created_at=obj.created_at,
                nickname=obj.user.nickname,
                avatar=obj.user.avatar,
                avatar_color=obj.user.avatar_color
            )
        return super().model_validate(obj, *args, **kwargs)


# 请求：创建名言
class QuoteCreate(BaseModel):
    text: str = Field(..., min_length=1, max_length=255)
    author: str = Field(..., min_length=1, max_length=50)
    source: Optional[str] = Field(None, max_length=100)
    category: str = Field(..., min_length=1, max_length=50)
    tags: Optional[List[str]] = Field(default_factory=list)
    priority: Optional[int] = Field(1, ge=1, le=5)


# 请求：更新名言
class QuoteUpdate(BaseModel):
    text: Optional[str] = Field(None, min_length=1, max_length=255)
    author: Optional[str] = Field(None, min_length=1, max_length=50)
    source: Optional[str] = Field(None, max_length=100)
    category: Optional[str] = Field(None, min_length=1, max_length=50)
    tags: Optional[List[str]] = None
    priority: Optional[int] = Field(None, ge=1, le=5)


# 响应：名言
class Quote(BaseModel):
    id: int
    text: str
    author: str
    source: Optional[str]
    category: str
    tags: Optional[str]
    priority: int
    created_at: datetime
    updated_at: datetime
    is_favorite: Optional[bool] = None  # 当前用户是否收藏

    class Config:
        from_attributes = True
