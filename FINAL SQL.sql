CREATE VIEW view_user_info AS 
SELECT user_id,user_name,email,created_at
FROM Users 

-- chức năng 2 
DELIMITER //
CREATE PROCEDURE sp_add_user(
IN p_username VARCHAR(50),
IN p_password VARCHAR (250),
IN p_email VARCHAR (50)
)
BEGIN
IF EXISTS (SELECT 1 FROM Users WHERE email = p_email) THEN
    SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Email đã được sử dụng';
ELSEIF EXISTS (SELECT 1 FROM Users WHERE user_name = p_username) THEN
    SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Tên người dùng đã được sử dụng';
ELSE
    INSERT INTO Users(user_name, email, password)
    VALUES (p_username, p_email, p_password);
END IF;
END //
DELIMITER ;
-- chức năng 3 
DELIMITER //
-- Trigger cộng like khi có INSERT
CREATE TRIGGER tg_after_like_insert
AFTER INSERT ON likes
FOR EACH ROW
BEGIN
    UPDATE posts
    SET like_count = like_count + 1
    WHERE id = NEW.post_id;
END;

-- Trigger trừ like khi có DELETE
CREATE TRIGGER tg_after_like_delete
AFTER DELETE ON likes
FOR EACH ROW
BEGIN
    UPDATE posts
    SET like_count = CASE 
        WHEN like_count > 0 THEN like_count - 1
        ELSE 0
    END
    WHERE id = OLD.post_id;
END;

-- Trigger cộng comment khi có INSERT
CREATE TRIGGER tg_after_comment_insert
AFTER INSERT ON comments
FOR EACH ROW
BEGIN
    UPDATE posts
    SET comment_count = comment_count + 1
    WHERE id = NEW.post_id;
END;

-- Trigger trừ comment khi có DELETE
CREATE TRIGGER tg_after_comment_delete
AFTER DELETE ON comments
FOR EACH ROW
BEGIN
    UPDATE posts
    SET comment_count = CASE 
        WHEN comment_count > 0 THEN comment_count - 1
        ELSE 0
    WHERE id = OLD.post_id;
END //
CREATE PROCEDURE sp_user_activity_report()
BEGIN
    SELECT u.id AS user_id,
           u.username,
           COUNT(DISTINCT p.id) AS post_count,
           COUNT(DISTINCT l.id) AS like_count,
           COUNT(DISTINCT c.id) AS comment_count
    FROM users u
    LEFT JOIN posts p ON u.id = p.user_id
    LEFT JOIN likes l ON u.id = l.user_id
    LEFT JOIN comments c ON u.id = c.user_id
    GROUP BY u.id, u.username;
END;
CREATE PROCEDURE sp_delete_user(IN p_user_id INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK; -- Nếu lỗi thì rollback toàn bộ
    END;

    START TRANSACTION;

    DELETE FROM likes WHERE user_id = p_user_id;
    DELETE FROM comments WHERE user_id = p_user_id;
    DELETE FROM friends WHERE user_id = p_user_id OR friend_id = p_user_id;
    DELETE FROM posts WHERE user_id = p_user_id;
    DELETE FROM users WHERE id = p_user_id;

    COMMIT;
END;
CREATE TRIGGER tg_before_friend_insert
BEFORE INSERT ON friends
FOR EACH ROW
BEGIN
    -- 1. Tự kết bạn với chính mình
    IF NEW.user_id = NEW.friend_id THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Không thể kết bạn với chính mình';
    END IF;

    -- 2. Trùng lặp dữ liệu
    IF EXISTS (SELECT 1 FROM friends 
               WHERE user_id = NEW.user_id 
                 AND friend_id = NEW.friend_id) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cặp bạn bè đã tồn tại';
    END IF;

    -- 3. Lời mời đảo chiều
    IF EXISTS (SELECT 1 FROM friends 
               WHERE user_id = NEW.friend_id 
                 AND friend_id = NEW.user_id) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Đã có lời mời đảo chiều';
    END IF;
END;

