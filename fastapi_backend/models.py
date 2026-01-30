from sqlalchemy import Column, Integer, String, DateTime, Boolean, ForeignKey, Enum, Index
from sqlalchemy.orm import relationship
from datetime import datetime
from database import Base
import enum


# 枚举类型：主题
class ThemeType(str, enum.Enum):
    LIGHT = "light"
    DARK = "dark"
    AUTO = "auto"


# 枚举类型：语言
class LanguageType(str, enum.Enum):
    EN = "en-US"
    ZH = "zh-CN"


# 用户模型
class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    username = Column(String(50), unique=True, index=True, nullable=False)
    email = Column(String(100), unique=True, index=True, nullable=False)
    nickname = Column(String(50))
    avatar = Column(String(255))
    password_hash = Column(String(100), nullable=False)
    avatar_color = Column(String(10), nullable=False)
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime, default=datetime.now)
    updated_at = Column(DateTime, default=datetime.now, onupdate=datetime.now)

    # 关系
    preferences = relationship("UserPreferences", back_populates="user", uselist=False, cascade="all, delete-orphan")
    favorites = relationship("Favorite", back_populates="user", cascade="all, delete-orphan")
    comments = relationship("Comment", back_populates="user", cascade="all, delete-orphan")


# 用户偏好设置模型
class UserPreferences(Base):
    __tablename__ = "user_preferences"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False)
    theme = Column(Enum(ThemeType), default=ThemeType.LIGHT)
    language = Column(Enum(LanguageType), default=LanguageType.ZH)
    enable_notifications = Column(Boolean, default=True)
    enable_animations = Column(Boolean, default=True)
    default_category = Column(String(50), default="人生感悟")
    auto_play = Column(Boolean, default=False)
    auto_play_interval = Column(Integer, default=30)
    created_at = Column(DateTime, default=datetime.now)
    updated_at = Column(DateTime, default=datetime.now, onupdate=datetime.now)

    # 关系
    user = relationship("User", back_populates="preferences")


# 用户收藏模型
class Favorite(Base):
    __tablename__ = "favorites"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    quote_id = Column(Integer, ForeignKey("quotes.id", ondelete="CASCADE"), nullable=False, index=True)
    created_at = Column(DateTime, default=datetime.now)

    # 唯一索引，确保用户对同一名言只能收藏一次
    __table_args__ = (
        Index('idx_user_quote_unique', 'user_id', 'quote_id', unique=True),
    )

    # 关系
    user = relationship("User", back_populates="favorites")


# 名言模型
class Quote(Base):
    __tablename__ = "quotes"

    id = Column(Integer, primary_key=True, index=True)
    text = Column(String(255), nullable=False)
    author = Column(String(50), nullable=False)
    source = Column(String(100))
    category = Column(String(50), nullable=False)
    tags = Column(String(255), default='')  # 标签数组，以逗号分隔的字符串格式
    priority = Column(Integer, default=1)
    created_at = Column(DateTime, default=datetime.now)
    updated_at = Column(DateTime, default=datetime.now, onupdate=datetime.now)

    # 关系
    comments = relationship("Comment", back_populates="quote", cascade="all, delete-orphan")
    role_interpretations = relationship("RoleInterpretation", back_populates="quote", cascade="all, delete-orphan")


# 评论模型
class Comment(Base):
    __tablename__ = "comments"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    quote_id = Column(Integer, ForeignKey("quotes.id", ondelete="CASCADE"), nullable=False)
    content = Column(String(500), nullable=False)
    created_at = Column(DateTime, default=datetime.now)
    updated_at = Column(DateTime, default=datetime.now, onupdate=datetime.now)

    # 关系
    user = relationship("User", back_populates="comments")
    quote = relationship("Quote", back_populates="comments")


# 角色解读模型
class RoleInterpretation(Base):
    __tablename__ = "role_interpretations"

    id = Column(Integer, primary_key=True, index=True)
    quote_id = Column(Integer, ForeignKey("quotes.id", ondelete="CASCADE"), nullable=False)
    character_name = Column(String(50), nullable=False)
    interpretation = Column(String(500), nullable=False)
    created_at = Column(DateTime, default=datetime.now)
    updated_at = Column(DateTime, default=datetime.now, onupdate=datetime.now)

    # 关系
    quote = relationship("Quote", back_populates="role_interpretations")
