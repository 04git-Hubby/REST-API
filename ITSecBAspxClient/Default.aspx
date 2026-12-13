<%@ Page Language="C#" AutoEventWireup="true" %>
<script runat="server">
    protected void Page_Load(object sender, EventArgs e)
    {
        Response.Redirect(Session["token"] == null ? "Login.aspx" : "Index.aspx");
    }
</script>
