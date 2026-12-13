<%@ Page Language="C#" AutoEventWireup="true" %>
<%@ Import Namespace="System.Collections" %>
<%@ Import Namespace="System.Collections.Generic" %>
<%@ Import Namespace="System.Text" %>
<script runat="server">
    protected void Page_Load(object sender, EventArgs e)
    {
        // already signed in -> go to the movies page
        if (Session["token"] != null)
        {
            Response.Redirect("Index.aspx");
            return;
        }
    }

    private void ShowErrors(List<string> errors)
    {
        StringBuilder sb = new StringBuilder();
        foreach (string err in errors)
        {
            sb.Append("<div>").Append(Server.HtmlEncode(err)).Append("</div>");
        }
        litErrors.Text = sb.ToString();
        pnlErrors.Visible = true;
    }

    protected void btnRegister_Click(object sender, EventArgs e)
    {
        string username = txtUsername.Text.Trim();
        string password = txtPassword.Text;
        string confirm = txtConfirm.Text;
        List<string> errors = new List<string>();

        if (username == "" || username.Length > 50)
        {
            errors.Add("Username is required (max 50 characters).");
        }
        if (password.Length < 6)
        {
            errors.Add("Password must be at least 6 characters.");
        }
        if (password != confirm)
        {
            errors.Add("Passwords do not match.");
        }

        if (errors.Count == 0)
        {
            Dictionary<string, object> body = new Dictionary<string, object>();
            body["username"] = username;
            body["password"] = password;

            // POST api/Auth/register
            ApiResult result = ApiClient.Call("POST", "Auth/register", ApiClient.ToJson(body));

            if (result.Status == 200)
            {
                Session["flash"] = "Account created. You can now log in.";
                Response.Redirect("Login.aspx");
                return;
            }
            else if (result.Status == 409)
            {
                errors.Add("That username is already taken.");
            }
            else if (result.Status == 400)
            {
                // validation messages sent by the API: { "errors": { "Password": ["..."] } }
                Dictionary<string, object> data = ApiClient.ParseObject(result.Body);
                if (data != null && data.ContainsKey("errors") && data["errors"] is Dictionary<string, object>)
                {
                    Dictionary<string, object> apiErrors = (Dictionary<string, object>)data["errors"];
                    foreach (KeyValuePair<string, object> field in apiErrors)
                    {
                        IEnumerable messages = field.Value as IEnumerable;
                        if (messages != null && !(field.Value is string))
                        {
                            foreach (object message in messages)
                            {
                                errors.Add(Convert.ToString(message));
                            }
                        }
                    }
                }
                if (errors.Count == 0)
                {
                    errors.Add("The API rejected the request (status 400).");
                }
            }
            else
            {
                errors.Add("Cannot reach the API (status " + result.Status + "). Is the PHP API running?");
            }
        }

        if (errors.Count > 0)
        {
            ShowErrors(errors);
        }
    }
</script>
<!DOCTYPE html>
<html lang="en">
<head runat="server">
    <meta charset="UTF-8" />
    <title>Register - REST API Client Demo</title>
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
</head>
<body class="bg-light">
<form id="form1" runat="server" autocomplete="off">
<div class="container" style="max-width: 400px; margin-top: 10vh;">
    <div class="card shadow-sm">
        <div class="card-body p-4">
            <h4 class="mb-3 text-center">Create account</h4>

            <asp:Panel ID="pnlErrors" runat="server" Visible="false" CssClass="alert alert-danger py-2">
                <asp:Literal ID="litErrors" runat="server" />
            </asp:Panel>

            <div class="mb-3">
                <label class="form-label">Username</label>
                <asp:TextBox ID="txtUsername" runat="server" CssClass="form-control" MaxLength="50" required="required" autofocus="autofocus" />
            </div>
            <div class="mb-3">
                <label class="form-label">Password</label>
                <asp:TextBox ID="txtPassword" runat="server" TextMode="Password" CssClass="form-control" minlength="6" required="required" />
            </div>
            <div class="mb-3">
                <label class="form-label">Confirm password</label>
                <asp:TextBox ID="txtConfirm" runat="server" TextMode="Password" CssClass="form-control" minlength="6" required="required" />
            </div>
            <asp:Button ID="btnRegister" runat="server" Text="Register" CssClass="btn btn-primary w-100" OnClick="btnRegister_Click" />

            <p class="text-center mt-3 mb-0">
                Already have an account? <a href="Login.aspx">Login</a>
            </p>
        </div>
    </div>
</div>
</form>
</body>
</html>
