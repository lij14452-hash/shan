import pymysql
import os
from dotenv import load_dotenv

# 加载环境变量
load_dotenv()

def test_mysql_connection():
    print("测试MySQL连接...")
    
    try:
        # 使用pymysql直接连接
        connection = pymysql.connect(
            host='127.0.0.1',
            user='root',
            password='root',
            database='sentensense',
            charset='utf8mb4',
            cursorclass=pymysql.cursors.DictCursor
        )
        
        print("✅ MySQL连接成功!")
        
        # 测试查询
        with connection.cursor() as cursor:
            cursor.execute("SELECT VERSION()")
            result = cursor.fetchone()
            print(f"📌 MySQL版本: {result['VERSION()']}")
            
            cursor.execute("SHOW TABLES")
            tables = cursor.fetchall()
            print(f"📊 数据库中有 {len(tables)} 个表:")
            for table in tables:
                print(f"   - {table['Tables_in_sentensense']}")
        
        connection.close()
        return True
        
    except pymysql.err.OperationalError as e:
        print(f"❌ 连接失败: {e}")
        print("\n🔍 错误分析:")
        if e.args[0] == 1045:
            print("   - 错误码 1045: 用户名或密码错误")
            print("   - 请检查.env文件中的数据库密码")
        elif e.args[0] == 1049:
            print("   - 错误码 1049: 数据库不存在")
            print("   - 请先创建sentensense数据库")
        else:
            print(f"   - 其他操作错误: {e.args[1]}")
        
    except Exception as e:
        print(f"❌ 其他错误: {e}")
        import traceback
        traceback.print_exc()
    
    return False

if __name__ == "__main__":
    test_mysql_connection()
