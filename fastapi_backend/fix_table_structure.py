import pymysql

# 连接MySQL
def connect_to_mysql():
    return pymysql.connect(
        host='127.0.0.1',
        user='root',
        password='root',
        database='sentensense',
        charset='utf8mb4',
        cursorclass=pymysql.cursors.DictCursor
    )

# 修复表结构
def fix_table_structure(conn):
    with conn.cursor() as cursor:
        # 1. 删除旧的quotes表（如果存在）
        cursor.execute("DROP TABLE IF EXISTS quotes")
        print("已删除旧的quotes表")
        
        # 2. 创建完整的quotes表结构
        cursor.execute("""
        CREATE TABLE quotes (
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
        print("已创建完整的quotes表结构")
        
        # 3. 查看新的表结构
        cursor.execute("DESCRIBE quotes")
        columns = cursor.fetchall()
        
        print("\n新的quotes表结构：")
        print("+---------------+---------------------+------+-----+---------------+----------------+")
        print("| Field         | Type                | Null | Key | Default       | Extra          |")
        print("+---------------+---------------------+------+-----+---------------+----------------+")
        for column in columns:
            field = column['Field']
            type = column['Type']
            null = column['Null']
            key = column['Key']
            default = column['Default'] if column['Default'] is not None else "NULL"
            extra = column['Extra']
            print(f"| {field:<13} | {type:<19} | {null:<4} | {key:<3} | {default:<13} | {extra:<14} |")
        print("+---------------+---------------------+------+-----+---------------+----------------+")

    conn.commit()

# 主函数
def main():
    try:
        # 连接数据库
        conn = connect_to_mysql()
        print("成功连接到MySQL数据库!")
        
        # 修复表结构
        fix_table_structure(conn)
        print("\n表结构修复完成!")
        
    except Exception as e:
        print(f"错误: {e}")
    finally:
        if 'conn' in locals():
            conn.close()
            print("数据库连接已关闭")

if __name__ == "__main__":
    main()
