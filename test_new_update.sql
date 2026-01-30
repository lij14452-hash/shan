-- 新的测试脚本：更新quotes表中的一条记录，触发心跳更新
UPDATE quotes SET text = CONCAT('这是一条全新的测试名言 ', NOW()) WHERE id = 1;