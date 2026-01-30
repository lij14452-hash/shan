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

# 查看相关表
def check_related_tables(conn):
    with conn.cursor() as cursor:
        # 1. 查看所有表
        cursor.execute("SHOW TABLES")
        tables = cursor.fetchall()
        print("数据库中的所有表：")
        for table in tables:
            print(f"  - {list(table.values())[0]}")
        
        # 2. 查看role_interpretations表的结构
        if 'role_interpretations' in [list(table.values())[0] for table in tables]:
            print("\nrole_interpretations表的结构：")
            cursor.execute("DESCRIBE role_interpretations")
            columns = cursor.fetchall()
            for column in columns:
                print(f"  - {column['Field']}: {column['Type']} (Null: {column['Null']}, Key: {column['Key']}, Default: {column['Default']})")
            
            # 3. 查看role_interpretations表的数据
            cursor.execute("SELECT * FROM role_interpretations LIMIT 10")
            data = cursor.fetchall()
            print(f"\nrole_interpretations表中的数据量：{len(data)}")
            if data:
                print("前几条数据：")
                for row in data:
                    print(f"  - {row}")
        
        # 4. 查看外键约束
        cursor.execute("""
        SELECT 
            TABLE_NAME, 
            COLUMN_NAME, 
            CONSTRAINT_NAME, 
            REFERENCED_TABLE_NAME, 
            REFERENCED_COLUMN_NAME 
        FROM 
            INFORMATION_SCHEMA.KEY_COLUMN_USAGE 
        WHERE 
            REFERENCED_TABLE_NAME = 'quotes' AND 
            TABLE_SCHEMA = 'sentensense'
        """)
        foreign_keys = cursor.fetchall()
        if foreign_keys:
            print("\n引用quotes表的外键约束：")
            for fk in foreign_keys:
                print(f"  - 表 {fk['TABLE_NAME']} 的 {fk['COLUMN_NAME']} 列引用了 quotes 表的 {fk['REFERENCED_COLUMN_NAME']} 列")
        else:
            print("\n没有表引用quotes表的外键约束")

# 主函数
def main():
    try:
        # 连接数据库
        conn = connect_to_mysql()
        print("成功连接到MySQL数据库!")
        
        # 查看相关表
        check_related_tables(conn)
        
    except Exception as e:
        print(f"错误: {e}")
    finally:
        if 'conn' in locals():
            conn.close()
            print("\n数据库连接已关闭")

if __name__ == "__main__":
    main()
