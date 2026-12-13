<%@ Page Language="C#" AutoEventWireup="true" %>
<script runat="server">
    protected void Page_Load(object sender, EventArgs e)
    {
        string token = Session["token"] as string;
        if (!string.IsNullOrEmpty(token))
        {
            // POST api/Auth/logout (sets the token's Status to "Logged Out")
            ApiClient.Call("POST", "Auth/logout", null, token);
        }

        Session.Clear();
        Session.Abandon();
        Response.Redirect("Login.aspx");
    }
</script>
