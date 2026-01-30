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

# 更新quotes表结构
def update_quotes_table(conn):
    with conn.cursor() as cursor:
        print("=== 开始更新quotes表结构 ===")
        
        # 1. 查看当前quotes表结构
        print("\n1. 当前quotes表结构：")
        cursor.execute("DESCRIBE quotes")
        columns = cursor.fetchall()
        for column in columns:
            print(f"   - {column['Field']}: {column['Type']} (Null: {column['Null']})")
        
        # 2. 查看并删除相关外键约束
        print("\n2. 查找并删除相关外键约束：")
        cursor.execute("""
        SELECT 
            TABLE_NAME, 
            CONSTRAINT_NAME 
        FROM 
            INFORMATION_SCHEMA.KEY_COLUMN_USAGE 
        WHERE 
            REFERENCED_TABLE_NAME = 'quotes' AND 
            TABLE_SCHEMA = 'sentensense'
        """)
        foreign_keys = cursor.fetchall()
        
        for fk in foreign_keys:
            table_name = fk['TABLE_NAME']
            constraint_name = fk['CONSTRAINT_NAME']
            print(f"   - 删除表 {table_name} 的外键约束 {constraint_name}")
            cursor.execute(f"ALTER TABLE {table_name} DROP FOREIGN KEY {constraint_name}")
        
        # 3. 修改quotes表结构
        print("\n3. 修改quotes表结构：")
        
        # 添加缺失的列
        columns_to_add = [
            ("source", "VARCHAR(100)"),
            ("category", "VARCHAR(50) NOT NULL DEFAULT '人生感悟'"),
            ("tags", "JSON DEFAULT (JSON_ARRAY())"),
            ("priority", "INT DEFAULT 1"),
            ("created_at", "TIMESTAMP DEFAULT CURRENT_TIMESTAMP"),
            ("updated_at", "TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP")
        ]
        
        for column_name, column_def in columns_to_add:
            try:
                cursor.execute(f"ALTER TABLE quotes ADD COLUMN {column_name} {column_def}")
                print(f"   - 成功添加列 {column_name}")
            except pymysql.err.OperationalError as e:
                if e.args[0] == 1060:  # Column already exists
                    print(f"   - 列 {column_name} 已存在，跳过")
                else:
                    print(f"   - 添加列 {column_name} 失败: {e}")
        
        # 修改现有列的定义
        try:
            cursor.execute("ALTER TABLE quotes MODIFY COLUMN author VARCHAR(50) NOT NULL")
            print("   - 成功修改author列")
        except pymysql.err.OperationalError as e:
            print(f"   - 修改author列失败: {e}")
        
        # 4. 重新创建外键约束
        print("\n4. 重新创建外键约束：")
        foreign_key_constraints = [
            ("comments", "quote_id", "quotes", "id"),
            ("favorites", "quote_id", "quotes", "id"),
            ("role_interpretations", "quote_id", "quotes", "id")
        ]
        
        for table_name, column_name, ref_table, ref_column in foreign_key_constraints:
            constraint_name = f"{table_name}_ibfk_1"
            try:
                cursor.execute(f"""
                ALTER TABLE {table_name} 
                ADD CONSTRAINT {constraint_name} 
                FOREIGN KEY ({column_name}) 
                REFERENCES {ref_table}({ref_column})
                ON DELETE CASCADE
                """)
                print(f"   - 成功为表 {table_name} 创建外键约束")
            except pymysql.err.OperationalError as e:
                print(f"   - 为表 {table_name} 创建外键约束失败: {e}")
        
        # 5. 查看更新后的表结构
        print("\n5. 更新后的quotes表结构：")
        cursor.execute("DESCRIBE quotes")
        columns = cursor.fetchall()
        for column in columns:
            print(f"   - {column['Field']}: {column['Type']} (Null: {column['Null']})")
        
        print("\n=== quotes表结构更新完成 ===")
    
    conn.commit()

# 主函数
def main():
    try:
        # 连接数据库
        conn = connect_to_mysql()
        print("成功连接到MySQL数据库!")
        
        # 更新表结构
        update_quotes_table(conn)
        
    except Exception as e:
        print(f"错误: {e}")
    finally:
        if 'conn' in locals():
            conn.close()
            print("\n数据库连接已关闭")

if __name__ == "__main__":
    main()
