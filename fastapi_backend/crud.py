from sqlalchemy.orm import Session, joinedload
from sqlalchemy.exc import IntegrityError
from datetime import datetime
from typing import Optional, List
import random
import string
import hashlib
import json

from models import User, UserPreferences, Favorite, Quote, Comment
from schemas import (
    UserCreate, UserUpdate, UserPreferencesUpdate, 
    FavoriteCreate, CommentCreate, QuoteCreate, QuoteUpdate
)

# ================= 核心加密逻辑 (SHA256) =================

def get_password_hash(password: str) -> str:
    """使用原生 SHA256，彻底解决 Python 3.14 的 bcrypt 兼容性问题"""
    return hashlib.sha256(password.encode('utf-8')).hexdigest()

def verify_password(plain_password: str, hashed_password: str) -> bool:
    """验证明文密码"""
    return get_password_hash(plain_password) == hashed_password

# ================= 用户管理逻辑 =================

def generate_random_color() -> str:
    """生成随机头像颜色"""
    return f"#{''.join(random.choices('0123456789ABCDEF', k=6))}"

def create_user(db: Session, user: UserCreate) -> Optional[User]:
    """创建新用户并设置默认偏好"""
    try:
        hashed_password = get_password_hash(user.password)
        avatar_color = generate_random_color()
        
        db_user = User(
            username=user.username,
            email=user.email,
            nickname=user.nickname or user.username,
            avatar=user.avatar,
            password_hash=hashed_password,
            avatar_color=avatar_color,
            is_active=True,
            created_at=datetime.now(),
            updated_at=datetime.now(),
        )
        
        db.add(db_user)
        db.flush()  # 获取分配的 user.id
        
        # 创建默认偏好
        db_preferences = UserPreferences(
            user_id=db_user.id,
            theme="light",
            language="zh-CN",
            enable_notifications=True,
            enable_animations=True,
            default_category="人生感悟",
            auto_play=False,
            auto_play_interval=30,
            created_at=datetime.now(),
            updated_at=datetime.now(),
        )
        db.add(db_preferences)
        
        db.commit()
        db.refresh(db_user)
        return db_user
    except IntegrityError as e:
        print(f"数据库冲突 (用户名或邮箱已存在): {e}")
        db.rollback()
        return None
    except Exception as e:
        print(f"创建用户失败: {e}")
        db.rollback()
        return None

def get_user_by_username(db: Session, username: str) -> Optional[User]:
    return db.query(User).filter(User.username == username).first()

def get_user_by_email(db: Session, email: str) -> Optional[User]:
    return db.query(User).filter(User.email == email).first()

def get_user_by_id(db: Session, user_id: int) -> Optional[User]:
    return db.query(User).filter(User.id == user_id).first()

def update_user(db: Session, user_id: int, user_update: UserUpdate) -> Optional[User]:
    db_user = get_user_by_id(db, user_id)
    if db_user:
        if user_update.nickname is not None:
            db_user.nickname = user_update.nickname
        if user_update.avatar is not None:
            db_user.avatar = user_update.avatar
        db_user.updated_at = datetime.now()
        db.commit()
        db.refresh(db_user)
        return db_user
    return None

# ================= 偏好与收藏逻辑 =================

def get_user_preferences(db: Session, user_id: int) -> Optional[UserPreferences]:
    return db.query(UserPreferences).filter(UserPreferences.user_id == user_id).first()

def update_user_preferences(db: Session, user_id: int, preferences_update: UserPreferencesUpdate) -> Optional[UserPreferences]:
    db_preferences = get_user_preferences(db, user_id)
    if db_preferences:
        # 使用通用循环更新，避免 hardcode
        update_data = preferences_update.model_dump(exclude_unset=True) if hasattr(preferences_update, 'model_dump') else preferences_update.dict(exclude_unset=True)
        for key, value in update_data.items():
            setattr(db_preferences, key, value)
        db_preferences.updated_at = datetime.now()
        db.commit()
        db.refresh(db_preferences)
        return db_preferences
    return None

def create_favorite(db: Session, data: FavoriteCreate) -> Optional[Favorite]:
    try:
        favorite = Favorite(
            user_id=data.user_id,
            quote_id=data.quote_id,
            created_at=datetime.now(),
        )
        db.add(favorite)
        db.commit()
        db.refresh(favorite)
        return favorite
    except IntegrityError:
        db.rollback()
        return db.query(Favorite).filter(Favorite.user_id == data.user_id, Favorite.quote_id == data.quote_id).first()

def delete_favorite(db: Session, user_id: int, quote_id: int) -> Optional[Favorite]:
    favorite = db.query(Favorite).filter(Favorite.user_id == user_id, Favorite.quote_id == quote_id).first()
    if favorite:
        db.delete(favorite)
        db.commit()
    return favorite

def is_favorite(db: Session, user_id: int, quote_id: int) -> bool:
    return db.query(Favorite).filter(Favorite.user_id == user_id, Favorite.quote_id == quote_id).first() is not None

def get_user_favorites(db: Session, user_id: int) -> List[Favorite]:
    return db.query(Favorite).filter(Favorite.user_id == user_id).all()

# ================= 名言逻辑 =================

def get_quote(db: Session, quote_id: int) -> Optional[Quote]:
    return db.query(Quote).filter(Quote.id == quote_id).first()

def get_random_quote(db: Session) -> Optional[Quote]:
    count = db.query(Quote).count()
    if count == 0: return None
    offset = random.randint(0, count - 1)
    return db.query(Quote).offset(offset).first()

def get_quotes(db: Session, skip: int = 0, limit: int = 100) -> List[Quote]:
    return db.query(Quote).offset(skip).limit(limit).all()

def create_quote(db: Session, quote: QuoteCreate) -> Optional[Quote]:
    tags_json = json.dumps(quote.tags) if quote.tags else "[]"
    db_quote = Quote(
        text=quote.text,
        author=quote.author,
        source=quote.source,
        category=quote.category,
        tags=tags_json,
        priority=quote.priority,
        created_at=datetime.now(),
        updated_at=datetime.now(),
    )
    db.add(db_quote)
    db.commit()
    db.refresh(db_quote)
    return db_quote

def update_quote(db: Session, quote_id: int, quote_update: QuoteUpdate) -> Optional[Quote]:
    db_quote = get_quote(db, quote_id)
    if db_quote:
        update_data = quote_update.model_dump(exclude_unset=True) if hasattr(quote_update, 'model_dump') else quote_update.dict(exclude_unset=True)
        if 'tags' in update_data:
            update_data['tags'] = json.dumps(update_data['tags'])
        for key, value in update_data.items():
            setattr(db_quote, key, value)
        db_quote.updated_at = datetime.now()
        db.commit()
        db.refresh(db_quote)
        return db_quote
    return None

# ================= 评论逻辑 =================

def create_comment(db: Session, data: CommentCreate) -> Optional[Comment]:
    try:
        comment = Comment(
            user_id=data.user_id,
            quote_id=data.quote_id,
            content=data.content,
            created_at=datetime.now(),
        )
        db.add(comment)
        db.commit()
        db.refresh(comment)
        return comment
    except Exception as e:
        db.rollback()
        return None

def get_comments(db: Session, quote_id: int) -> List[Comment]:
    return db.query(Comment).options(joinedload(Comment.user)).filter(Comment.quote_id == quote_id).order_by(Comment.created_at.desc()).all()

def get_user_comments(db: Session, user_id: int) -> List[Comment]:
    return db.query(Comment).filter(Comment.user_id == user_id).order_by(Comment.created_at.desc()).all()

def get_user_replies(db: Session, user_id: int) -> List[Comment]:
    user_comment_ids = db.query(Comment.id).filter(Comment.user_id == user_id).subquery()
    return db.query(Comment).filter(Comment.parent_id.in_(user_comment_ids)).order_by(Comment.created_at.desc()).all()