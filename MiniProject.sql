CREATE DATABASE IF NOT EXISTS social_network;
USE social_network;
drop database social_network;
CREATE TABLE users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE posts (
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    is_deleted BOOLEAN DEFAULT FALSE,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE comments (
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE friends (
    user_id INT,
    friend_id INT,
    status VARCHAR(20) CHECK (status IN ('pending', 'accepted')),
    PRIMARY KEY (user_id, friend_id),
    CHECK (user_id != friend_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (friend_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE likes (
    user_id INT,
    post_id INT,
    PRIMARY KEY (user_id, post_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
);

CREATE INDEX idx_post_created_at ON posts(created_at);

CREATE VIEW view_user_info AS
SELECT user_id, username, email, created_at
FROM users;

CREATE VIEW view_post_statistics AS
SELECT 
    p.post_id, 
    p.content, 
    u.username AS author, 
    COUNT(DISTINCT l.user_id) AS total_likes, 
    COUNT(DISTINCT c.comment_id) AS total_comments
FROM posts p
JOIN users u ON p.user_id = u.user_id
LEFT JOIN likes l ON p.post_id = l.post_id
LEFT JOIN comments c ON p.post_id = c.post_id
WHERE p.is_deleted = FALSE
GROUP BY p.post_id, u.username;

DELIMITER //

CREATE PROCEDURE sp_add_user(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100)
)
BEGIN
    IF EXISTS (SELECT 1 FROM users WHERE email = p_email) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email đã được sử dụng';
    ELSE
        INSERT INTO users (username, password, email) VALUES (p_username, p_password, p_email);
    END IF;
END //

CREATE PROCEDURE sp_create_post(
    IN p_user_id INT,
    IN p_content TEXT,
    OUT p_new_post_id INT
)
BEGIN
    INSERT INTO posts (user_id, content) VALUES (p_user_id, p_content);
    SET p_new_post_id = LAST_INSERT_ID();
END //

CREATE PROCEDURE sp_get_friends(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    SELECT u.username, u.email
    FROM friends f
    JOIN users u ON f.friend_id = u.user_id
    WHERE f.user_id = p_user_id AND f.status = 'accepted'
    UNION
    SELECT u.username, u.email
    FROM friends f
    JOIN users u ON f.user_id = u.user_id
    WHERE f.friend_id = p_user_id AND f.status = 'accepted'
    LIMIT p_limit OFFSET p_offset;
END //

DELIMITER ;

INSERT INTO users (username, password, email) VALUES 
('minh_anh', 'pass1', 'minhanh@social.com'),
('thu_huong', 'pass2', 'thuhuong@social.com'),
('quoc_bao', 'pass3', 'quocbao@social.com');

INSERT INTO posts (user_id, content) VALUES 
(1, 'Noi dung bai viet 1'),
(2, 'Noi dung bai viet 2'),
(3, 'Noi dung bai viet 3');

INSERT INTO friends (user_id, friend_id, status) VALUES 
(1, 2, 'accepted'),
(1, 3, 'accepted');

INSERT INTO likes (user_id, post_id) VALUES 
(2, 1),
(3, 1),
(1, 2);

INSERT INTO comments (post_id, user_id, content) VALUES 
(1, 2, 'Binh luan 1'),
(2, 1, 'Binh luan 2');

SELECT * FROM view_user_info;
SELECT * FROM view_post_statistics;
CALL sp_add_user('user_moi', 'secret', 'new@social.com');
CALL sp_create_post(1, 'Bai viet moi nhat', @post_id);
SELECT @post_id;
CALL sp_get_friends(1, 5, 0);