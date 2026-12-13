<%@ WebHandler Language="C#" Class="FilterRecords" %>
using System;
using System.Web;
using System.Web.SessionState;

// counterpart of filterrecords.php
public class FilterRecords : IHttpHandler, IRequiresSessionState
{
    public void ProcessRequest(HttpContext context)
    {
        if (!ApiClient.RequireLoginApi(context)) return;

        string title = (context.Request.Form["a"] ?? "").Trim();

        // GET api/Movies?title=...
        ApiResult result = ApiClient.Call("GET", "Movies", null, ApiClient.Token(context),
            "title=" + Uri.EscapeDataString(title));

        if (result.Status == 401)
        {
            ApiClient.Fail(context, result);
            return;
        }
        if (!result.Ok)
        {
            context.Response.Write("<tr><td colspan=\"4\">" + ApiClient.Html(result.Error) + "</td></tr>");
            return;
        }
        context.Response.Write(ApiClient.RenderMovieRows(ApiClient.ParseArray(result.Body)));
    }

    public bool IsReusable { get { return false; } }
}
