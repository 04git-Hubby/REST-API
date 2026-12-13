// ApiClient.cs - shared helper used by every page and handler that calls the REST API
// (counterpart of api_client.php + auth.php + config.php in the PHP front-end)
using System;
using System.Collections.Generic;
using System.IO;
using System.Net;
using System.Text;
using System.Web;
using System.Web.Script.Serialization;

public class ApiResult
{
    public bool Ok;
    public int Status;
    public string Body;
    public string Error;
}

public static class ApiClient
{
    // config.php equivalent: address of the PHP REST API (no slash at the end)
    public const string BaseUrl = "http://localhost/ITSecBRestPhp/api";

    // Step 2d turns this on to show the blue "JQuery" id button in the server-made rows
    public static bool JQueryButtons = false;

    /// <summary>
    /// Calls the PHP REST API. Same job as callApi() in api_client.php.
    /// Status is 0 when the API cannot be reached.
    /// </summary>
    public static ApiResult Call(string method, string path, string jsonBody = null, string token = null, string query = null)
    {
        string url = BaseUrl + "/" + path.TrimStart('/');
        if (!string.IsNullOrEmpty(query))
        {
            url += "?" + query;
        }

        try
        {
            HttpWebRequest req = (HttpWebRequest)WebRequest.Create(url);
            req.Method = method;
            req.Accept = "application/json";
            req.Timeout = 15000;
            req.ReadWriteTimeout = 15000;
            req.ServicePoint.Expect100Continue = false;

            if (!string.IsNullOrEmpty(token))
            {
                req.Headers["Authorization"] = "Bearer " + token;
            }

            if (jsonBody != null)
            {
                byte[] data = Encoding.UTF8.GetBytes(jsonBody);
                req.ContentType = "application/json";
                req.ContentLength = data.Length;
                using (Stream s = req.GetRequestStream())
                {
                    s.Write(data, 0, data.Length);
                }
            }
            else if (method == "POST" || method == "PUT")
            {
                req.ContentLength = 0;
            }

            using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse())
            {
                return Build(resp);
            }
        }
        catch (WebException ex)
        {
            if (ex.Response != null)
            {
                // 4xx / 5xx answers still carry a status and a body
                using (HttpWebResponse resp = (HttpWebResponse)ex.Response)
                {
                    return Build(resp);
                }
            }
            return new ApiResult
            {
                Ok = false,
                Status = 0,
                Body = "",
                Error = "Could not reach the API: " + ex.Message
            };
        }
    }

    private static ApiResult Build(HttpWebResponse resp)
    {
        string body = "";
        using (Stream stream = resp.GetResponseStream())
        {
            if (stream != null)
            {
                using (StreamReader reader = new StreamReader(stream, Encoding.UTF8))
                {
                    body = reader.ReadToEnd();
                }
            }
        }

        int status = (int)resp.StatusCode;
        bool ok = status >= 200 && status < 300;

        return new ApiResult
        {
            Ok = ok,
            Status = status,
            Body = body,
            Error = ok ? null : "API returned HTTP " + status + (body.Length > 0 ? ": " + body : "")
        };
    }

    public static string ToJson(object value)
    {
        return new JavaScriptSerializer().Serialize(value);
    }

    // Returns the JSON object as a dictionary, or null when the text is empty or not an object
    public static Dictionary<string, object> ParseObject(string json)
    {
        if (string.IsNullOrWhiteSpace(json))
        {
            return null;
        }
        try
        {
            return new JavaScriptSerializer().DeserializeObject(json) as Dictionary<string, object>;
        }
        catch (Exception)
        {
            return null;
        }
    }

    // Returns the JSON array as a list of objects, or null when the text is not an array
    public static object[] ParseArray(string json)
    {
        if (string.IsNullOrWhiteSpace(json))
        {
            return null;
        }
        try
        {
            return new JavaScriptSerializer().DeserializeObject(json) as object[];
        }
        catch (Exception)
        {
            return null;
        }
    }

    // ---------- helpers used by the .ashx handlers (counterparts of the PHP files) ----------

    public static string Html(string value)
    {
        return HttpUtility.HtmlEncode(value ?? "");
    }

    public static string Token(HttpContext context)
    {
        return context.Session["token"] as string;
    }

    // Same as require_login_api(): answers 401 when nobody is logged in. Returns true when OK to continue.
    public static bool RequireLoginApi(HttpContext context)
    {
        if (string.IsNullOrEmpty(Token(context)))
        {
            context.Response.TrySkipIisCustomErrors = true;
            context.Response.StatusCode = 401;
            context.Response.ContentType = "application/json";
            context.Response.Write("{\"message\":\"Not logged in.\"}");
            return false;
        }
        return true;
    }

    // Same as: http_response_code($result['status'] ?: 502); exit($result['error']);
    public static void Fail(HttpContext context, ApiResult result)
    {
        context.Response.TrySkipIisCustomErrors = true;
        context.Response.StatusCode = result.Status != 0 ? result.Status : 502;
        context.Response.ContentType = "text/plain";
        context.Response.Write(result.Error);
    }

    // Same as ctype_digit(): true when the text is only digits
    public static bool IsDigits(string value)
    {
        if (string.IsNullOrEmpty(value))
        {
            return false;
        }
        foreach (char c in value)
        {
            if (c < '0' || c > '9')
            {
                return false;
            }
        }
        return true;
    }

    // Same as renderMovieRows() in api_client.php: builds the <tr> rows of the movie table
    public static string RenderMovieRows(object[] movies)
    {
        if (movies == null || movies.Length == 0)
        {
            return "<tr><td colspan=\"4\">No movies found.</td></tr>";
        }

        StringBuilder sb = new StringBuilder();
        foreach (object item in movies)
        {
            Dictionary<string, object> m = item as Dictionary<string, object>;
            if (m == null)
            {
                continue;
            }

            int id = Convert.ToInt32(m["id"]);
            string title = m.ContainsKey("title") ? Convert.ToString(m["title"]) : "";
            string genre = m.ContainsKey("genre") ? Convert.ToString(m["genre"]) : "";
            string releaseDate = m.ContainsKey("releaseDate") ? Convert.ToString(m["releaseDate"]) : "";
            if (releaseDate.Length > 10)
            {
                releaseDate = releaseDate.Substring(0, 10);
            }

            sb.Append("<tr><td>");
            if (JQueryButtons)
            {
                sb.Append("<button type=\"button\" class=\"btn btn-primary\" onclick=\"getrecordbyid(" + id + ")\">" + id + "</button> ");
            }
            sb.Append("<button type=\"button\" class=\"btn btn-success\" onclick=\"getrecordbyidasp(" + id + ")\">" + id + "</button>");
            sb.Append("</td><td>" + Html(title) + "</td><td>" + Html(genre) + "</td><td>" + Html(releaseDate) + "</td></tr>");
        }
        return sb.ToString();
    }
}
