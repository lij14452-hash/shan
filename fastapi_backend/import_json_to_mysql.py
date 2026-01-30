import json
import pymysql
from datetime import datetime

# 连接MySQL
def connect_to_mysql():
    return pymysql.connect(
        host='localhost',
        user='root',
        password='root',
        database='sentensense',
        charset='utf8mb4',
        cursorclass=pymysql.cursors.DictCursor
    )

# 创建数据库和表
def create_database_and_tables(conn):
    with conn.cursor() as cursor:
        # 创建数据库
        cursor.execute("CREATE DATABASE IF NOT EXISTS sentensense")
        cursor.execute("USE sentensense")
        
        # 创建用户表
        cursor.execute("""
        CREATE TABLE IF NOT EXISTS users (
            id INT AUTO_INCREMENT PRIMARY KEY,
            username VARCHAR(50) UNIQUE NOT NULL,
            email VARCHAR(100) UNIQUE NOT NULL,
            nickname VARCHAR(50),
            avatar VARCHAR(255),
            password_hash VARCHAR(100) NOT NULL,
            avatar_color VARCHAR(10) NOT NULL,
            is_active BOOLEAN DEFAULT TRUE,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        )
        """)
        
        # 创建用户偏好设置表
        cursor.execute("""
        CREATE TABLE IF NOT EXISTS user_preferences (
            id INT AUTO_INCREMENT PRIMARY KEY,
            user_id INT UNIQUE NOT NULL,
            theme ENUM('light', 'dark', 'auto') DEFAULT 'light',
            language ENUM('en-US', 'zh-CN') DEFAULT 'zh-CN',
            enable_notifications BOOLEAN DEFAULT TRUE,
            enable_animations BOOLEAN DEFAULT TRUE,
            default_category VARCHAR(50) DEFAULT '人生感悟',
            auto_play BOOLEAN DEFAULT FALSE,
            auto_play_interval INT DEFAULT 30,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        )
        """)
        
        # 创建名言表
        cursor.execute("""
        CREATE TABLE IF NOT EXISTS quotes (
            id INT AUTO_INCREMENT PRIMARY KEY,
            text TEXT NOT NULL,
            author VARCHAR(50) NOT NULL,
            source VARCHAR(100),
            category VARCHAR(50) NOT NULL,
            tags JSON DEFAULT (JSON_ARRAY()),
            priority INT DEFAULT 1,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        )
        """)
        
        # 创建收藏表
        cursor.execute("""
        CREATE TABLE IF NOT EXISTS favorites (
            id INT AUTO_INCREMENT PRIMARY KEY,
            user_id INT NOT NULL,
            quote_id INT NOT NULL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
            FOREIGN KEY (quote_id) REFERENCES quotes(id) ON DELETE CASCADE,
            UNIQUE KEY idx_user_quote (user_id, quote_id)
        )
        """)
        
        # 创建评论表
        cursor.execute("""
        CREATE TABLE IF NOT EXISTS comments (
            id INT AUTO_INCREMENT PRIMARY KEY,
            user_id INT NOT NULL,
            quote_id INT NOT NULL,
            content TEXT NOT NULL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
            FOREIGN KEY (quote_id) REFERENCES quotes(id) ON DELETE CASCADE
        )
        """)
    conn.commit()

# 导入JSON数据到数据库
def import_quotes_from_json(conn, json_file_path):
    with open(json_file_path, 'r', encoding='utf-8') as f:
        data = json.load(f)
    
    with conn.cursor() as cursor:
        for item in data:
            # 处理tags字段
            tags = item.get('tags', [])
            if isinstance(tags, list):
                tags_json = json.dumps(tags)
            elif isinstance(tags, str):
                # 如果tags是字符串，尝试转换为列表
                try:
                    tags_json = json.dumps([tag.strip() for tag in tags.split(',')])
                except:
                    tags_json = json.dumps([])
            else:
                tags_json = json.dumps([])
            
            # 插入数据
            cursor.execute(
                "INSERT INTO quotes (text, author, source, category, tags, priority) VALUES (%s, %s, %s, %s, %s, %s)",
                (
                    item['text'],
                    item.get('author', '未知作者'),
                    item.get('source', ''),
                    item.get('category', '人生感悟'),
                    tags_json,
                    item.get('priority', 1)
                )
            )
    conn.commit()
    print(f"成功导入 {len(data)} 条名言到数据库!")

# 主函数
def main():
    json_file_path = '../assets/quotes.json'  # JSON文件路径
    
    try:
        # 连接数据库
        conn = connect_to_mysql()
        print("成功连接到MySQL数据库!")
        
        # 创建数据库和表
        create_database_and_tables(conn)
        print("成功创建数据库和表结构!")
        
        # 导入数据
        import_quotes_from_json(conn, json_file_path)
        
    except Exception as e:
        print(f"导入失败: {e}")
    finally:
        if 'conn' in locals():
            conn.close()
            print("数据库连接已关闭")

if __name__ == "__main__":
    main()
