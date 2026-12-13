<%@ Page Language="C#" AutoEventWireup="true" %>
<script runat="server">
    protected void Page_Load(object sender, EventArgs e)
    {
        // not signed in -> back to the login page
        if (Session["token"] == null)
        {
            Response.Redirect("Login.aspx");
        }
    }
</script>
<!DOCTYPE html>
<html lang="en">
<head runat="server">
    <meta charset="UTF-8" />
    <title>REST API Client Demo</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" />
</head>
<body>
<form id="form1" runat="server">
<div class="container py-3">
    <div class="d-flex justify-content-end align-items-center gap-2 py-2">
        <span class="text-muted">Signed in as <strong><%: Session["username"] %></strong></span>
        <a href="Logout.aspx" class="btn btn-outline-danger btn-sm">Logout</a>
    </div>
    <p class="text-success">Login works. The movies page comes in Step 2c.</p>
</div>
</form>
</body>
</html>
