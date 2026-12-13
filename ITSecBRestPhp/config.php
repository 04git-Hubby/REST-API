<?php
// MySQL settings (XAMPP defaults)
const DB_HOST = '127.0.0.1';
const DB_NAME = 'SecBMovieContext';
const DB_USER = 'root';
const DB_PASS = 'dev-era0405:>'; // the one you type in Command Prompt

function getDb(): PDO
{
    return new PDO(
        'mysql:host=' . DB_HOST . ';dbname=' . DB_NAME . ';charset=utf8mb4',
        DB_USER,
        DB_PASS,
        [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        ]
    );
}
