# ITSecBRestPhp: PHP counterpart of the ASP.NET Core REST API (ITSecBRestDemo)

Same endpoints, JSON, status codes and security as your Lab 6 project:
- POST /api/Auth/register, /api/Auth/login, /api/Auth/logout
- GET/POST /api/Movies, GET/PUT/DELETE /api/Movies/{id}  (GET /api/Movies?title=...)
- Login returns a GUID token stored in the Tokens table with Status "Logged In".
  Send it as   Authorization: Bearer <token>   on every Movies call and on logout.
  After logout the Status is "Logged Out" and the token no longer works.

## Setup (XAMPP)
1. Start Apache and MySQL in the XAMPP Control Panel.
2. http://localhost/phpmyadmin > Import > choose database.sql > Go.
   (Creates database SecBMovieContext with Movies, Users, Tokens. Login: admin / admin123.)
3. Copy THIS folder (the one containing index.php) to C:\xampp\htdocs\  and name it  ITSecBRestPhp
4. If your MySQL root has a password, edit config.php.

## Test
- Swagger page: http://localhost/ITSecBRestPhp/swagger.html
  1. POST /api/Auth/login  -> Try it out -> {"username":"admin","password":"admin123"} -> Execute -> copy the token.
  2. Click Authorize (top right), paste the token, Authorize.
  3. Try GET, POST, PUT, DELETE on /api/Movies.
  4. POST /api/Auth/logout, then GET /api/Movies again -> 401.
- Base address for the front-end:  http://localhost/ITSecBRestPhp/api/
- If /api/... gives a 404 from Apache, mod_rewrite/.htaccess is not active. As a fallback use
  http://localhost/ITSecBRestPhp/index.php/api/Movies   (the same API).
