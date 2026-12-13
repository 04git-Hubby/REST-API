<%@ WebHandler Language="C#" Class="UpdateRecord" %>
using System;
using System.Collections.Generic;
using System.Web;
using System.Web.SessionState;

// counterpart of updaterecord.php
public class UpdateRecord : IHttpHandler, IRequiresSessionState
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

        Dictionary<string, object> body = new Dictionary<string, object>();
        body["id"] = int.Parse(id);
        body["title"] = (context.Request.Form["b"] ?? "").Trim();
        body["genre"] = (context.Request.Form["c"] ?? "").Trim();
        body["releaseDate"] = context.Request.Form["d"] ?? "";

        // PUT api/Movies/{id}
        ApiResult result = ApiClient.Call("PUT", "Movies/" + id, ApiClient.ToJson(body), ApiClient.Token(context));

        if (!result.Ok)
        {
            ApiClient.Fail(context, result);
            return;
        }
        context.Response.Write("Movie record updated.");
    }

    public bool IsReusable { get { return false; } }
}
