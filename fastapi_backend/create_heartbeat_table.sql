-- 创建心跳表
CREATE TABLE IF NOT EXISTS ws_notify_heartbeat (
    id INT PRIMARY KEY AUTO_INCREMENT,
    table_name VARCHAR(50) NOT NULL COMMENT '表名',
    last_update TIMESTAMP(3) DEFAULT CURRENT_TIMESTAMP(3) COMMENT '最后更新时间（精确到毫秒）',
    KEY idx_table_name (table_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 为quotes表创建心跳记录
INSERT IGNORE INTO ws_notify_heartbeat (table_name) VALUES ('quotes');

-- 为comments表创建心跳记录
INSERT IGNORE INTO ws_notify_heartbeat (table_name) VALUES ('comments');

-- 为quotes表创建触发器
DELIMITER $$

CREATE TRIGGER IF NOT EXISTS after_quotes_update
AFTER UPDATE ON quotes
FOR EACH ROW
BEGIN
    UPDATE ws_notify_heartbeat
    SET last_update = NOW(3)
    WHERE table_name = 'quotes';
END$$

CREATE TRIGGER IF NOT EXISTS after_quotes_insert
AFTER INSERT ON quotes
FOR EACH ROW
BEGIN
    UPDATE ws_notify_heartbeat
    SET last_update = NOW(3)
    WHERE table_name = 'quotes';
END$$

-- 为comments表创建触发器
CREATE TRIGGER IF NOT EXISTS after_comments_update
AFTER UPDATE ON comments
FOR EACH ROW
BEGIN
    UPDATE ws_notify_heartbeat
    SET last_update = NOW(3)
    WHERE table_name = 'comments';
END$$

CREATE TRIGGER IF NOT EXISTS after_comments_insert
AFTER INSERT ON comments
FOR EACH ROW
BEGIN
    UPDATE ws_notify_heartbeat
    SET last_update = NOW(3)
    WHERE table_name = 'comments';
END$$

DELIMITER ;
