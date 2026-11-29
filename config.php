<?php

$servername = getenv('DB_HOST') ?: 'db';
$username   = getenv('DB_USER') ?: 'app';
$password   = getenv('DB_PASSWORD') ?: 'dev-password';
$dbname     = getenv('DB_NAME') ?: 'gestion';

// Create connection
$conn = new mysqli($servername, $username, $password, $dbname);

// Check connection
if ($conn->connect_error) {
    die("Connection failed: " . $conn->connect_error);
}
