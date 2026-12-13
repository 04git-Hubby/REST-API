// ApiClient.cs - shared helper used by every page that calls the REST API
// (counterpart of api_client.php + config.php in the PHP front-end)
using System;
using System.Collections.Generic;
using System.IO;
using System.Net;
using System.Text;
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
}
