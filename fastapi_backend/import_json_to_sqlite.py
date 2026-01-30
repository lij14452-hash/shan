import json
import sys
import os

# 将项目根目录添加到Python路径
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from sqlalchemy.orm import Session
from database import engine, Base, get_db
from models import Quote
from datetime import datetime

# 创建数据库表
Base.metadata.create_all(bind=engine)

# 读取JSON文件
def read_json_file(file_path):
    with open(file_path, 'r', encoding='utf-8') as f:
        return json.load(f)

# 导入数据到数据库
def import_data_to_db(json_data):
    db = next(get_db())
    
    try:
        for item in json_data:
            # 检查名言是否已存在
            existing_quote = db.query(Quote).filter(Quote.text == item['text']).first()
            if existing_quote:
                print(f"名言已存在，跳过: {item['text']}")
                continue
            
            # 处理tags字段
            tags = item.get('tags', [])
            if isinstance(tags, list):
                tags_str = ','.join(tags)
            elif isinstance(tags, str):
                tags_str = tags
            else:
                tags_str = ''
            
            # 创建名言对象
            new_quote = Quote(
                text=item['text'],
                author=item.get('author', '未知作者'),
                source=item.get('source', ''),
                category=item.get('category', '人生感悟'),
                tags=tags_str,
                priority=item.get('priority', 1),
                created_at=datetime.now(),
                updated_at=datetime.now()
            )
            
            # 添加到数据库
            db.add(new_quote)
        
        # 提交更改
        db.commit()
        print(f"成功导入 {len(json_data)} 条名言到数据库!")
        
    except Exception as e:
        print(f"导入过程中出错: {e}")
        db.rollback()
    finally:
        db.close()

# 主函数
def main():
    # JSON文件路径
    json_file_path = '../assets/quotes.json'
    
    if not os.path.exists(json_file_path):
        print(f"JSON文件不存在: {json_file_path}")
        return
    
    try:
        # 读取JSON数据
        json_data = read_json_file(json_file_path)
        print(f"成功读取 {len(json_data)} 条名言数据!")
        
        # 导入到数据库
        import_data_to_db(json_data)
        
    except Exception as e:
        print(f"程序执行出错: {e}")

if __name__ == "__main__":
    main()
