-- 重新创建触发器
-- 设置分隔符
DELIMITER //

-- quotes表的AFTER UPDATE触发器
CREATE TRIGGER after_quotes_update AFTER UPDATE ON quotes
FOR EACH ROW
BEGIN
    UPDATE ws_notify_heartbeat SET last_update = NOW(3) WHERE table_name = 'quotes';
END //

-- quotes表的AFTER INSERT触发器
CREATE TRIGGER after_quotes_insert AFTER INSERT ON quotes
FOR EACH ROW
BEGIN
    UPDATE ws_notify_heartbeat SET last_update = NOW(3) WHERE table_name = 'quotes';
END //

-- comments表的AFTER UPDATE触发器
CREATE TRIGGER after_comments_update AFTER UPDATE ON comments
FOR EACH ROW
BEGIN
    UPDATE ws_notify_heartbeat SET last_update = NOW(3) WHERE table_name = 'comments';
END //

-- comments表的AFTER INSERT触发器
CREATE TRIGGER after_comments_insert AFTER INSERT ON comments
FOR EACH ROW
BEGIN
    UPDATE ws_notify_heartbeat SET last_update = NOW(3) WHERE table_name = 'comments';
END //

-- 恢复默认分隔符
DELIMITER ;