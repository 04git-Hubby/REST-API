<?php
// PHP counterpart of ITSecBRestDemo (AuthController, MoviesController, TokenAuthHandler)
class Api
{
    private PDO $db;

    public function __construct(PDO $db)
    {
        $this->db = $db;
    }

    /** @return array{status:int, body:mixed, headers:array} */
    public function handle(string $method, string $path, array $query, ?string $body, string $authHeader, string $baseUrl = ''): array
    {
        $method = strtoupper($method);
        $seg = array_values(array_filter(explode('/', trim($path, '/')), fn($s) => $s !== ''));
        $first = strtolower($seg[0] ?? '');
        $second = strtolower($seg[1] ?? '');

        if ($first !== 'api') {
            return $this->out(404, ['message' => 'Not found.']);
        }

        // ---------- /api/Auth/* ----------
        if ($second === 'auth' && count($seg) === 3) {
            $action = strtolower($seg[2]);
            if (!in_array($action, ['register', 'login', 'logout'], true)) {
                return $this->out(404, ['message' => 'Not found.']);
            }
            if ($method !== 'POST') {
                return $this->out(405, ['message' => 'Method not allowed.']);
            }
            if ($action === 'register') return $this->register($body);
            if ($action === 'login') return $this->login($body);
            return $this->logout($authHeader);
        }

        // ---------- /api/Movies ----------
        if ($second === 'movies' && count($seg) <= 3) {
            $allowed = count($seg) === 2 ? ['GET', 'POST'] : ['GET', 'PUT', 'DELETE'];
            if (!in_array($method, $allowed, true)) {
                return $this->out(405, ['message' => 'Method not allowed.']);
            }
            // Same as [Authorize]: a valid "Logged In" token is required on every endpoint
            if ($this->authenticate($authHeader) === null) {
                return $this->out(401, ['message' => 'Unauthorized: missing, invalid or logged-out token.']);
            }
            if (count($seg) === 2) {
                return $method === 'GET'
                    ? $this->getMovies((string)($query['title'] ?? ''))
                    : $this->postMovie($body, $baseUrl);
            }
            if (!ctype_digit($seg[2])) {
                return $this->out(404, ['message' => 'Not found.']);
            }
            $id = (int)$seg[2];
            if ($method === 'GET') return $this->getMovie($id);
            if ($method === 'PUT') return $this->putMovie($id, $body);
            return $this->deleteMovie($id);
        }

        return $this->out(404, ['message' => 'Not found.']);
    }

    // ===================== Auth =====================

    private function register(?string $body): array
    {
        $data = $this->json($body);
        if ($data === null) return $this->emptyBody();

        $username = (string)($data['username'] ?? '');
        $password = (string)($data['password'] ?? '');
        $errors = [];
        if (trim($username) === '') $errors['Username'][] = 'The Username field is required.';
        elseif (strlen($username) > 50) $errors['Username'][] = "The field Username must be a string with a maximum length of 50.";
        if ($password === '') $errors['Password'][] = 'The Password field is required.';
        elseif (strlen($password) < 6) $errors['Password'][] = "The field Password must be a string with a minimum length of 6.";
        if ($errors) return $this->validation($errors);

        $st = $this->db->prepare('SELECT COUNT(*) FROM Users WHERE Username = ?');
        $st->execute([$username]);
        if ((int)$st->fetchColumn() > 0) {
            return $this->out(409, ['message' => 'Username already taken.']);
        }

        $st = $this->db->prepare('INSERT INTO Users (Username, PasswordHash, CreatedAt) VALUES (?, ?, ?)');
        $st->execute([$username, password_hash($password, PASSWORD_BCRYPT), date('Y-m-d H:i:s')]);
        return $this->out(200, ['message' => 'Registered successfully.']);
    }

    private function login(?string $body): array
    {
        $data = $this->json($body);
        if ($data === null) return $this->emptyBody();

        $username = (string)($data['username'] ?? '');
        $password = (string)($data['password'] ?? '');
        $errors = [];
        if ($username === '') $errors['Username'][] = 'The Username field is required.';
        if ($password === '') $errors['Password'][] = 'The Password field is required.';
        if ($errors) return $this->validation($errors);

        $st = $this->db->prepare('SELECT Id, PasswordHash FROM Users WHERE Username = ?');
        $st->execute([$username]);
        $user = $st->fetch();
        if (!$user || !password_verify($password, $user['PasswordHash'])) {
            return $this->out(401, ['message' => 'Invalid username or password.']);
        }

        // New GUID token, valid while Status is "Logged In"
        $tokenId = $this->guid();
        $st = $this->db->prepare('INSERT INTO Tokens (TokenId, UserId, Status, DateCreated) VALUES (?, ?, ?, ?)');
        $st->execute([$tokenId, (int)$user['Id'], 'Logged In', date('Y-m-d H:i:s')]);
        return $this->out(200, ['token' => $tokenId, 'status' => 'Logged In']);
    }

    private function logout(string $authHeader): array
    {
        $raw = $this->bearer($authHeader);
        if ($raw === null) return $this->out(401, ['message' => 'Missing token.']);
        if (!$this->isGuid($raw)) return $this->out(401, ['message' => 'Invalid token.']);

        $st = $this->db->prepare('SELECT COUNT(*) FROM Tokens WHERE TokenId = ? AND Status = ?');
        $st->execute([strtolower($raw), 'Logged In']);
        if ((int)$st->fetchColumn() === 0) {
            return $this->out(401, ['message' => 'Token is invalid or already logged out.']);
        }

        $st = $this->db->prepare('UPDATE Tokens SET Status = ?, DateUpdated = ? WHERE TokenId = ?');
        $st->execute(['Logged Out', date('Y-m-d H:i:s'), strtolower($raw)]);
        return $this->out(200, ['message' => 'Logged out.']);
    }

    // Same job as TokenAuthHandler: token must exist, be a GUID and have Status "Logged In"
    private function authenticate(string $authHeader): ?array
    {
        $raw = $this->bearer($authHeader);
        if ($raw === null || !$this->isGuid($raw)) return null;

        $st = $this->db->prepare(
            'SELECT u.Id, u.Username FROM Tokens t JOIN Users u ON u.Id = t.UserId
             WHERE t.TokenId = ? AND t.Status = ?'
        );
        $st->execute([strtolower($raw), 'Logged In']);
        $row = $st->fetch();
        return $row ?: null;
    }

    // ===================== Movies =====================

    private function getMovies(string $title): array
    {
        if (trim($title) !== '') {
            $st = $this->db->prepare('SELECT Id, Title, Genre, ReleaseDate FROM Movies WHERE Title LIKE ? ORDER BY Id');
            $st->execute(['%' . $title . '%']);
        } else {
            $st = $this->db->query('SELECT Id, Title, Genre, ReleaseDate FROM Movies ORDER BY Id');
        }
        return $this->out(200, array_map([$this, 'movie'], $st->fetchAll()));
    }

    private function getMovie(int $id): array
    {
        $row = $this->findMovie($id);
        if (!$row) return $this->notFound($id);
        return $this->out(200, $this->movie($row));
    }

    private function postMovie(?string $body, string $baseUrl): array
    {
        $data = $this->json($body);
        if ($data === null) return $this->emptyBody();
        [$title, $genre, $date, $errors] = $this->readMovie($data);
        if ($errors) return $this->validation($errors);

        $st = $this->db->prepare('INSERT INTO Movies (Title, Genre, ReleaseDate) VALUES (?, ?, ?)');
        $st->execute([$title, $genre, $date]);
        $id = (int)$this->db->lastInsertId();

        return $this->out(201, $this->movie($this->findMovie($id)), ['Location' => $baseUrl . '/api/Movies/' . $id]);
    }

    private function putMovie(int $id, ?string $body): array
    {
        $data = $this->json($body);
        if ($data === null) return $this->emptyBody();
        [$title, $genre, $date, $errors] = $this->readMovie($data);
        if ($errors) return $this->validation($errors);

        if ((int)($data['id'] ?? 0) !== $id) {
            return $this->out(400, ['message' => 'The id in the URL must match the id in the body.']);
        }
        if (!$this->findMovie($id)) return $this->notFound($id);

        $st = $this->db->prepare('UPDATE Movies SET Title = ?, Genre = ?, ReleaseDate = ? WHERE Id = ?');
        $st->execute([$title, $genre, $date, $id]);
        return $this->out(204, null);
    }

    private function deleteMovie(int $id): array
    {
        if (!$this->findMovie($id)) return $this->notFound($id);
        $st = $this->db->prepare('DELETE FROM Movies WHERE Id = ?');
        $st->execute([$id]);
        return $this->out(204, null);
    }

    // ===================== Helpers =====================

    private function findMovie(int $id): ?array
    {
        $st = $this->db->prepare('SELECT Id, Title, Genre, ReleaseDate FROM Movies WHERE Id = ?');
        $st->execute([$id]);
        $row = $st->fetch();
        return $row ?: null;
    }

    private function movie(array $r): array
    {
        return [
            'id' => (int)$r['Id'],
            'title' => $r['Title'],
            'genre' => $r['Genre'],
            'releaseDate' => (new DateTime($r['ReleaseDate']))->format('Y-m-d\TH:i:s'),
        ];
    }

    /** @return array{0:string,1:string,2:string,3:array} */
    private function readMovie(array $data): array
    {
        $title = trim((string)($data['title'] ?? ''));
        $genre = trim((string)($data['genre'] ?? ''));
        $errors = [];
        if ($title === '') $errors['Title'][] = 'Title is required.';
        if ($genre === '') $errors['Genre'][] = 'Genre is required.';

        $date = '';
        $rawDate = (string)($data['releaseDate'] ?? '');
        if ($rawDate === '') {
            $errors['ReleaseDate'][] = 'ReleaseDate is required.';
        } else {
            try {
                $date = (new DateTime($rawDate))->format('Y-m-d H:i:s');
            } catch (Exception $e) {
                $errors['ReleaseDate'][] = 'The value is not a valid date.';
            }
        }
        return [$title, $genre, $date, $errors];
    }

    private function json(?string $body): ?array
    {
        if ($body === null || trim($body) === '') return null;
        $data = json_decode($body, true);
        return is_array($data) ? $data : null;
    }

    private function bearer(string $header): ?string
    {
        if (stripos($header, 'Bearer ') !== 0) return null;
        return trim(substr($header, 7));
    }

    private function isGuid(string $s): bool
    {
        return (bool)preg_match('/^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$/', $s);
    }

    private function guid(): string
    {
        $d = random_bytes(16);
        $d[6] = chr((ord($d[6]) & 0x0f) | 0x40);
        $d[8] = chr((ord($d[8]) & 0x3f) | 0x80);
        return vsprintf('%s%s-%s-%s-%s-%s%s%s', str_split(bin2hex($d), 4));
    }

    private function notFound(int $id): array
    {
        return $this->out(404, ['message' => "Movie with id $id was not found."]);
    }

    private function emptyBody(): array
    {
        return $this->validation(['' => ['A non-empty request body is required.']]);
    }

    private function validation(array $errors): array
    {
        return $this->out(400, [
            'type' => 'https://tools.ietf.org/html/rfc9110#section-15.5.1',
            'title' => 'One or more validation errors occurred.',
            'status' => 400,
            'errors' => $errors,
        ]);
    }

    private function out(int $status, $body, array $headers = []): array
    {
        return ['status' => $status, 'body' => $body, 'headers' => $headers];
    }
}
