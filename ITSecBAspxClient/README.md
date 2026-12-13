# ITSecBAspxClient - Step 2a: project + login (ASP.NET counterpart of php-client)

Files in this step: ApiClient.cs, Default.aspx, Login.aspx, Index.aspx (temporary), Logout.aspx
The API address is the BaseUrl line at the top of ApiClient.cs:
    http://localhost/ITSecBRestPhp/api

## Create the project
1. Visual Studio > Create a new project > "ASP.NET Web Application (.NET Framework)" (C#) > Next.
2. Project name: ITSecBAspxClient. Framework: .NET Framework 4.8 > Create.
3. Choose the "Empty" template and tick "Web Forms" > Create.

## Add the files
1. Extract this zip. In Visual Studio: right-click the project > Add > Existing Item...
2. Select ALL five files (ApiClient.cs, Default.aspx, Login.aspx, Index.aspx, Logout.aspx) > Add.
3. Right-click Login.aspx > Set As Start Page.

## Run and test
1. Start Apache and MySQL in XAMPP (the PHP API must be running).
2. Press F5 in Visual Studio.
3. Login with admin / admin123 -> you should land on Index.aspx showing "Signed in as admin".
4. Wrong password -> "Invalid username or password."
5. Click Logout -> back to the login page; check the Tokens table in phpMyAdmin: Status = Logged Out.
(The Register link works after Step 2b.)
