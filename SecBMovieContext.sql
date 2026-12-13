-- MySQL version of SecBMovieContext (tables: Movies, Users, Tokens)
CREATE DATABASE IF NOT EXISTS SecBMovieContext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE SecBMovieContext;

CREATE TABLE IF NOT EXISTS Movies (
    Id INT AUTO_INCREMENT PRIMARY KEY,
    Title VARCHAR(255) NOT NULL,
    Genre VARCHAR(255) NOT NULL,
    ReleaseDate DATETIME NOT NULL
);

CREATE TABLE IF NOT EXISTS Users (
    Id INT AUTO_INCREMENT PRIMARY KEY,
    Username VARCHAR(50) NOT NULL UNIQUE,
    PasswordHash VARCHAR(255) NOT NULL,
    CreatedAt DATETIME NOT NULL
);

CREATE TABLE IF NOT EXISTS Tokens (
    TokenId CHAR(36) NOT NULL PRIMARY KEY,
    UserId INT NOT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Logged In',
    DateCreated DATETIME NOT NULL,
    DateUpdated DATETIME NULL,
    CONSTRAINT FK_Tokens_Users FOREIGN KEY (UserId) REFERENCES Users(Id) ON DELETE CASCADE
);

-- Default account: admin / admin123
INSERT INTO Users (Username, PasswordHash, CreatedAt)
SELECT 'admin', '$2y$10$KXb7j41H1kOc26j6tQ6azOxABkfo4pRvFtLXOT7/TILu5V8W2cdDG', NOW()
WHERE NOT EXISTS (SELECT 1 FROM Users WHERE Username = 'admin');

-- Sample movies
INSERT INTO Movies (Title, Genre, ReleaseDate)
SELECT * FROM (SELECT 'The Matrix' AS Title, 'Sci-Fi' AS Genre, '1999-03-31 00:00:00' AS ReleaseDate
               UNION ALL SELECT 'Titanic', 'Romance', '1997-12-19 00:00:00'
               UNION ALL SELECT 'Inception', 'Sci-Fi', '2010-07-16 00:00:00') AS seed
WHERE NOT EXISTS (SELECT 1 FROM Movies);
