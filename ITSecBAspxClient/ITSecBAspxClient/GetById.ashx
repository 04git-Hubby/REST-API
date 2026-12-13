<%@ WebHandler Language="C#" Class="GetById" %>
using System;
using System.Collections.Generic;
using System.Web;
using System.Web.SessionState;

// counterpart of getbyid.php
public class GetById : IHttpHandler, IRequiresSessionState
{
    public void ProcessRequest(HttpContext context)
    {
        if (!ApiClient.RequireLoginApi(context)) return;

        context.Response.ContentType = "application/json";
        string id = context.Request.Form["a"] ?? "";

        if (!ApiClient.IsDigits(id))
        {
            Error(context, 400, "Invalid ID.");
            return;
        }

        // GET api/Movies/{id}
        ApiResult result = ApiClient.Call("GET", "Movies/" + id, null, ApiClient.Token(context));

        if (!result.Ok)
        {
            string message = (result.Status == 404) ? "Record not found." : result.Error;
            Error(context, result.Status != 0 ? result.Status : 502, message);
            return;
        }

        // the API's movie JSON is passed through as "data"
        context.Response.Write("{\"status\":\"success\",\"data\":" + result.Body + "}");
    }

    private void Error(HttpContext context, int status, string message)
    {
        context.Response.TrySkipIisCustomErrors = true;
        context.Response.StatusCode = status;
        Dictionary<string, object> body = new Dictionary<string, object>();
        body["status"] = "error";
        body["message"] = message;
        context.Response.Write(ApiClient.ToJson(body));
    }

    public bool IsReusable { get { return false; } }
}
