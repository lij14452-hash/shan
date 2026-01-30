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

# 检查表结构
def check_table_structure(conn):
    with conn.cursor() as cursor:
        # 查看quotes表的结构
        cursor.execute("DESCRIBE quotes")
        columns = cursor.fetchall()
        
        print("quotes表的结构：")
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

        # 查看表中的数据
        cursor.execute("SELECT COUNT(*) as total FROM quotes")
        count = cursor.fetchone()
        print(f"\nquotes表中的数据量：{count['total']}")

        # 查看前3条数据
        cursor.execute("SELECT * FROM quotes LIMIT 3")
        sample_data = cursor.fetchall()
        if sample_data:
            print("\n前3条数据样本：")
            for i, data in enumerate(sample_data, 1):
                print(f"\n数据 {i}：")
                for key, value in data.items():
                    print(f"  {key}: {value}")

# 主函数
def main():
    try:
        # 连接数据库
        conn = connect_to_mysql()
        print("成功连接到MySQL数据库!")
        
        # 检查表结构
        check_table_structure(conn)
        
    except Exception as e:
        print(f"错误: {e}")
    finally:
        if 'conn' in locals():
            conn.close()
            print("\n数据库连接已关闭")

if __name__ == "__main__":
    main()
