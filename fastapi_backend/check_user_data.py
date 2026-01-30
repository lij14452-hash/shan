from database import SessionLocal
from models import User

db = SessionLocal()
try:
    users = db.query(User).all()
    print('Users found:', len(users))
    for user in users:
        print(f'User {user.id}:')
        print(f'  Username: {user.username}')
        print(f'  Nickname: {user.nickname}')
        print(f'  Avatar: {user.avatar}')
        print(f'  Avatar color: {user.avatar_color}')
        print(f'  Email: {user.email}')
finally:
    db.close()
