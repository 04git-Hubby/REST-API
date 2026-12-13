<%@ WebHandler Language="C#" Class="DeleteRecord" %>
using System;
using System.Web;
using System.Web.SessionState;

// counterpart of deleterecord.php
public class DeleteRecord : IHttpHandler, IRequiresSessionState
{
    public void ProcessRequest(HttpContext context)
    {
        if (!ApiClient.RequireLoginApi(context)) return;

        context.Response.ContentType = "text/plain";
        if (context.Request.HttpMethod != "POST")
        {
            context.Response.TrySkipIisCustomErrors = true;
            context.Response.StatusCode = 405;
            context.Response.Write("Invalid request method.");
            return;
        }

        string id = context.Request.Form["a"] ?? "";
        if (!ApiClient.IsDigits(id))
        {
            context.Response.TrySkipIisCustomErrors = true;
            context.Response.StatusCode = 400;
            context.Response.Write("Invalid ID.");
            return;
        }

        // DELETE api/Movies/{id}
        ApiResult result = ApiClient.Call("DELETE", "Movies/" + id, null, ApiClient.Token(context));

        if (!result.Ok)
        {
            ApiClient.Fail(context, result);
            return;
        }
        context.Response.Write("Movie record deleted.");
    }

    public bool IsReusable { get { return false; } }
}
