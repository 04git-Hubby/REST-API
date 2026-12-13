<?php
// Front controller:  http://localhost/ITSecBRestPhp/api/...
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/Api.php';

// CORS, so the jQuery buttons in the front-end can call this API from the browser
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Headers: Authorization, Content-Type');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');

$method = $_SERVER['REQUEST_METHOD'];
if ($method === 'OPTIONS') {
    http_response_code(204);
    exit;
}

// Work out the path after this folder, e.g. /api/Movies/5
$path = rawurldecode((string)parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH));
$base = rtrim(str_replace('\\', '/', dirname($_SERVER['SCRIPT_NAME'])), '/');
if ($base !== '' && stripos($path, $base) === 0) {
    $path = substr($path, strlen($base));
}
$path = preg_replace('#^/index\.php#i', '', $path);

// Read the Authorization header (Apache sometimes hides it)
$auth = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
if ($auth === '' && function_exists('getallheaders')) {
    foreach (getallheaders() as $name => $value) {
        if (strcasecmp($name, 'Authorization') === 0) {
            $auth = $value;
        }
    }
}

$scheme = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') ? 'https' : 'http';
$baseUrl = $scheme . '://' . $_SERVER['HTTP_HOST'] . $base;

try {
    $api = new Api(getDb());
    $res = $api->handle($method, $path, $_GET, file_get_contents('php://input'), $auth, $baseUrl);
} catch (Throwable $e) {
    $res = ['status' => 500, 'body' => ['message' => 'Server error: ' . $e->getMessage()], 'headers' => []];
}

http_response_code($res['status']);
foreach ($res['headers'] as $name => $value) {
    header("$name: $value");
}
if ($res['body'] !== null) {
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode($res['body'], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
}
