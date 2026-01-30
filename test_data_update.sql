-- 测试脚本：更新quotes表中的一条记录，触发心跳更新
UPDATE quotes SET text = '这是一条更新后的测试名言' WHERE id = 1;

-- 等待1秒
SELECT SLEEP(1);

-- 再次更新，确保心跳时间变化
UPDATE quotes SET text = '这是另一条更新后的测试名言' WHERE id = 1;