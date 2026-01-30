import json
import pymysql
import sqlite3
import os
import sys
from datetime import datetime

# 连接MySQL数据库
def connect_to_mysql():
    return pymysql.connect(
        host='localhost',
        user='root',
        password='root',
        database='sentensense',
        charset='utf8mb4',
        cursorclass=pymysql.cursors.DictCursor
    )

# 连接SQLite数据库
def connect_to_sqlite(db_path):
    return sqlite3.connect(db_path)

# 从MySQL读取名言数据
def read_quotes_from_mysql():
    conn = None
    try:
        conn = connect_to_mysql()
        print("成功连接到MySQL数据库!")
        
        with conn.cursor() as cursor:
            cursor.execute("SELECT id, text, author, source, category, tags, priority FROM quotes")
            quotes = cursor.fetchall()
        
        print(f"从MySQL数据库读取到 {len(quotes)} 条名言数据!")
        return quotes
        
    except Exception as e:
        print(f"从MySQL读取数据失败: {e}")
        return []
    finally:
        if conn:
            conn.close()

# 将MySQL数据转换为SQLite格式
def convert_mysql_to_sqlite_format(mysql_quotes):
    converted_quotes = []
    
    for quote in mysql_quotes:
        # 处理tags字段
        tags = quote.get('tags', '[]')
        if isinstance(tags, str):
            # 尝试解析JSON字符串
            try:
                tags_list = json.loads(tags)
                tags_str = ','.join(tags_list)
            except:
                tags_str = tags
        else:
            tags_str = ''
        
        converted_quotes.append({
            'id': quote['id'],
            'text': quote['text'],
            'author': quote.get('author', '未知作者'),
            'source': quote.get('source', ''),
            'category': quote.get('category', '人生感悟'),
            'tags': tags_str,
            'priority': quote.get('priority', 1)
        })
    
    print(f"成功转换 {len(converted_quotes)} 条数据格式!")
    return converted_quotes

# 创建SQLite表结构
def create_sqlite_tables(conn):
    try:
        cursor = conn.cursor()
        
        # 创建quotes表
        cursor.execute('''
            CREATE TABLE IF NOT EXISTS quotes(
                id INTEGER PRIMARY KEY,
                text TEXT NOT NULL,
                author TEXT NOT NULL,
                source TEXT,
                category TEXT NOT NULL,
                tags TEXT NOT NULL,
                priority INTEGER NOT NULL
            )
        ''')
        
        # 创建索引
        cursor.execute('CREATE INDEX IF NOT EXISTS idx_category ON quotes(category)')
        cursor.execute('CREATE INDEX IF NOT EXISTS idx_priority ON quotes(priority)')
        
        conn.commit()
        print("成功创建SQLite表结构!")
        
    except Exception as e:
        print(f"创建SQLite表结构失败: {e}")
        conn.rollback()

# 导入数据到SQLite数据库
def import_to_sqlite(sqlite_conn, quotes):
    try:
        cursor = sqlite_conn.cursor()
        
        # 清空现有数据
        cursor.execute('DELETE FROM quotes')
        
        # 导入新数据
        for quote in quotes:
            cursor.execute(
                '''INSERT INTO quotes (id, text, author, source, category, tags, priority)
                   VALUES (?, ?, ?, ?, ?, ?, ?)''',
                (quote['id'], quote['text'], quote['author'], quote['source'], 
                 quote['category'], quote['tags'], quote['priority'])
            )
        
        sqlite_conn.commit()
        print(f"成功导入 {len(quotes)} 条数据到SQLite数据库!")
        
    except Exception as e:
        print(f"导入数据到SQLite失败: {e}")
        sqlite_conn.rollback()

# 主函数
def main():
    # SQLite数据库路径
    sqlite_db_path = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'sentensense.db')
    print(f"SQLite数据库路径: {sqlite_db_path}")
    
    try:
        # 1. 从MySQL读取名言数据
        mysql_quotes = read_quotes_from_mysql()
        
        if not mysql_quotes:
            print("没有读取到数据，程序退出!")
            return
        
        # 2. 转换数据格式
        converted_quotes = convert_mysql_to_sqlite_format(mysql_quotes)
        
        # 3. 连接SQLite数据库
        sqlite_conn = connect_to_sqlite(sqlite_db_path)
        print("成功连接到SQLite数据库!")
        
        # 4. 创建表结构
        create_sqlite_tables(sqlite_conn)
        
        # 5. 导入数据到SQLite
        import_to_sqlite(sqlite_conn, converted_quotes)
        
        # 6. 验证导入结果
        cursor = sqlite_conn.cursor()
        cursor.execute('SELECT COUNT(*) FROM quotes')
        count = cursor.fetchone()[0]
        print(f"SQLite数据库中现在有 {count} 条名言数据!")
        
    except Exception as e:
        print(f"程序执行出错: {e}")
    finally:
        if 'sqlite_conn' in locals():
            sqlite_conn.close()
            print("SQLite数据库连接已关闭")

if __name__ == "__main__":
    main()
