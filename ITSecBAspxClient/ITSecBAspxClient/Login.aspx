<%@ Page Language="C#" AutoEventWireup="true" %>
<%@ Import Namespace="System.Collections.Generic" %>
<script runat="server">
    protected void Page_Load(object sender, EventArgs e)
    {
        // already signed in -> go to the movies page
        if (Session["token"] != null)
        {
            Response.Redirect("Index.aspx");
            return;
        }

        // one-time message set by the Register page
        string flash = Session["flash"] as string;
        if (!string.IsNullOrEmpty(flash))
        {
            lblFlash.Text = Server.HtmlEncode(flash);
            pnlFlash.Visible = true;
            Session.Remove("flash");
        }
    }

    protected void btnLogin_Click(object sender, EventArgs e)
    {
        string username = txtUsername.Text.Trim();
        string password = txtPassword.Text;

        Dictionary<string, object> body = new Dictionary<string, object>();
        body["username"] = username;
        body["password"] = password;

        // POST api/Auth/login
        ApiResult result = ApiClient.Call("POST", "Auth/login", ApiClient.ToJson(body));
        Dictionary<string, object> data = ApiClient.ParseObject(result.Body);

        if (result.Status == 200 && data != null && data.ContainsKey("token") && data["token"] != null)
        {
            Session["token"] = Convert.ToString(data["token"]);
            Session["username"] = username;
            Response.Redirect("Index.aspx");
            return;
        }

        lblError.Text = Server.HtmlEncode(result.Status == 401
            ? "Invalid username or password."
            : "Cannot reach the API (status " + result.Status + "). Is the PHP API running?");
        pnlError.Visible = true;
    }
</script>
<!DOCTYPE html>
<html lang="en">
<head runat="server">
    <meta charset="UTF-8" />
    <title>Login - REST API Client Demo</title>
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
</head>
<body class="bg-light">
<form id="form1" runat="server" autocomplete="off">
<div class="container" style="max-width: 400px; margin-top: 12vh;">
    <div class="card shadow-sm">
        <div class="card-body p-4">
            <h4 class="mb-3 text-center">Sign in</h4>

            <asp:Panel ID="pnlFlash" runat="server" Visible="false" CssClass="alert alert-success py-2">
                <asp:Label ID="lblFlash" runat="server" />
            </asp:Panel>

            <asp:Panel ID="pnlError" runat="server" Visible="false" CssClass="alert alert-danger py-2">
                <asp:Label ID="lblError" runat="server" />
            </asp:Panel>

            <div class="mb-3">
                <label class="form-label">Username</label>
                <asp:TextBox ID="txtUsername" runat="server" CssClass="form-control" required="required" autofocus="autofocus" />
            </div>
            <div class="mb-3">
                <label class="form-label">Password</label>
                <asp:TextBox ID="txtPassword" runat="server" TextMode="Password" CssClass="form-control" required="required" />
            </div>
            <asp:Button ID="btnLogin" runat="server" Text="Login" CssClass="btn btn-primary w-100" OnClick="btnLogin_Click" />

            <p class="text-center mt-3 mb-0">
                No account yet? <a href="Register.aspx">Register</a>
            </p>
        </div>
    </div>
</div>
</form>
</body>
</html>
