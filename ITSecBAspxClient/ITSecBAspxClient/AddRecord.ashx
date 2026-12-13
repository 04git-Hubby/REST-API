<%@ WebHandler Language="C#" Class="AddRecord" %>
using System;
using System.Collections.Generic;
using System.Web;
using System.Web.SessionState;

// counterpart of addrecord.php
public class AddRecord : IHttpHandler, IRequiresSessionState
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

        Dictionary<string, object> body = new Dictionary<string, object>();
        body["title"] = (context.Request.Form["a"] ?? "").Trim();
        body["genre"] = (context.Request.Form["b"] ?? "").Trim();
        body["releaseDate"] = context.Request.Form["c"] ?? "";

        // POST api/Movies
        ApiResult result = ApiClient.Call("POST", "Movies", ApiClient.ToJson(body), ApiClient.Token(context));

        if (!result.Ok)
        {
            ApiClient.Fail(context, result);
            return;
        }
        context.Response.Write("New Movie record saved.");
    }

    public bool IsReusable { get { return false; } }
}

// Table restexamtbl 
// 1 account no amount
// 1 89-8999-10 5000
// 2 89-8999-10 -400
// 3 89-8999-10 500