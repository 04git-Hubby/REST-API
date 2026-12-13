<%@ WebHandler Language="C#" Class="GetRecords" %>
using System;
using System.Web;
using System.Web.SessionState;

// counterpart of getrecords.php
public class GetRecords : IHttpHandler, IRequiresSessionState
{
    public void ProcessRequest(HttpContext context)
    {
        if (!ApiClient.RequireLoginApi(context)) return;

        // GET api/Movies
        ApiResult result = ApiClient.Call("GET", "Movies", null, ApiClient.Token(context));

        if (result.Status == 401)
        {
            ApiClient.Fail(context, result);   // token expired -> the page sends the user to login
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
