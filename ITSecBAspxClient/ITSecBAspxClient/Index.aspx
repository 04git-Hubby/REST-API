<%@ Page Language="C#" AutoEventWireup="true" %>
<script runat="server">
    protected void Page_Load(object sender, EventArgs e)
    {
        // not signed in -> back to the login page (same as require_login())
        if (Session["token"] == null)
        {
            Response.Redirect("Login.aspx");
        }
    }
</script>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>REST API Client Demo</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="css/jquery.dataTables.min.css">
    <link rel="stylesheet" href="css/styles.css">
</head>
<body>
<div class="container py-3">

<div class="d-flex justify-content-end align-items-center gap-2 py-2">
    <span class="text-muted">Signed in as <strong><%: Session["username"] %></strong></span>
    <a href="Logout.aspx" class="btn btn-outline-danger btn-sm">Logout</a>
</div>

<form class="row g-3" onsubmit="return false;">
    <div class="row g-3">
        <div class="col-lg-3 col-md-12">
            <div class="form-floating">
                <input type="text" class="form-control" id="txtSearch2" placeholder="Search">
                <label class="form-label">Search Title using ASP.NET</label>
            </div>
        </div>
        <div class="col-lg-1 col-md-12">
            <button type="button" class="btn btn-primary" onclick="filtertitleasp()">Go</button>
        </div>
    </div>
    <div class="row g-3">
        <div class="col-lg-3 col-md-12">
            <div class="form-floating">
                <input type="text" class="form-control" id="txtId" placeholder="Id">
                <label class="form-label">Id</label>
            </div>
        </div>
        <div class="col-lg-3 col-md-12">
            <div class="form-floating">
                <input type="text" class="form-control" id="txtTitle" placeholder="Title">
                <label class="form-label">Title</label>
            </div>
        </div>
        <div class="col-lg-3 col-md-12">
            <div class="form-floating">
                <input type="text" class="form-control" id="txtGenre" placeholder="Genre">
                <label class="form-label">Genre</label>
            </div>
        </div>
        <div class="col-lg-3 col-md-12">
            <div class="form-floating">
                <input type="date" class="form-control" id="txtReleaseDate" placeholder="Release Date">
                <label class="form-label">Release Date</label>
            </div>
        </div>
    </div>
    <div class="row g-3" align="center">
        <div class="col-lg-12 col-md-12">
            <button type="button" class="btn btn-primary" onclick="addrecordsasp()">ASP.NET POST</button>
            <button type="button" class="btn btn-warning" onclick="updaterecordsasp()">ASP.NET PUT</button>
            <button type="button" class="btn btn-danger" onclick="deleterecordsasp()">ASP.NET DELETE</button>
            <button type="button" class="btn btn-info" onclick="getrecordsasp()">ASP.NET GET</button>
        </div>
    </div>
    <hr>
    <table class="table" id="table-movie">
        <thead>
            <tr>
                <th>Id</th>
                <th>Title</th>
                <th>Genre</th>
                <th>Release Date</th>
            </tr>
        </thead>
        <tbody id="resulthere"></tbody>
    </table>
</form>

</div>

<script src="js/jquery-3.7.0.js"></script>
<script src="js/bootstrap.bundle.min.js"></script>
<script src="js/jquery.dataTables.min.js"></script>
<script src="js/sweetalert2.all.js"></script>
<script src="js/all.js"></script>

<script>
// token expired or logged out -> back to login
$(document).ajaxError(function (event, xhr) {
    if (xhr.status === 401) {
        window.location.href = 'Logout.aspx';
    }
});

/* ---------- shared helpers ---------- */

function val(id) {
    return document.getElementById(id).value.trim();
}

function clearInputs() {
    $('#txtId, #txtTitle, #txtGenre, #txtReleaseDate').val('');
}

function showError(action, xhr) {
    if (xhr.status === 401) return; // handled by ajaxError above
    console.log(action, xhr.status, xhr.responseText);
    const hint = xhr.status === 0
        ? "Cannot reach the server."
        : "Status " + xhr.status + ": " + xhr.responseText;
    Swal.fire({ title: "Error!", text: action + " failed. " + hint, icon: "error" });
}

function showSuccess(title, text) {
    Swal.fire({ title: title, text: text, icon: "success" });
}

function confirmDelete(onYes) {
    Swal.fire({
        title: 'Are you sure?',
        text: "Delete this Record Now?",
        icon: 'warning',
        showCancelButton: true,
        confirmButtonColor: '#3085d6',
        cancelButtonColor: '#d33',
        confirmButtonText: 'Yes'
    }).then((result) => {
        if (result.isConfirmed) onYes();
    });
}

// replaces the table rows and rebuilds the DataTable
function showRows(html) {
    if ($.fn.DataTable.isDataTable('#table-movie')) {
        $('#table-movie').DataTable().destroy();
    }
    $('#resulthere').html(html);

    // a "no records / error" row uses colspan, which DataTables cannot read
    if ($('#resulthere td[colspan]').length === 0) {
        loadtable();
    }
}

function loadtable() {
    $('#table-movie').DataTable({
        lengthMenu: [5, 10, 20, 50],
        pageLength: 5
    });
}

function fillForm(data) {
    $('#txtId').val(data.id);
    $('#txtTitle').val(data.title);
    $('#txtGenre').val(data.genre);
    // take the date part directly so the timezone does not shift it by a day
    $('#txtReleaseDate').val((data.releaseDate || '').substring(0, 10));
}

function hasFields(ids) {
    const ok = ids.every(id => val(id) !== "");
    if (!ok) {
        Swal.fire({ title: "Missing input", text: "Please fill in the required fields.", icon: "warning" });
    }
    return ok;
}

/* ---------- ASP.NET (browser -> .ashx handler -> API) ---------- */

function postAsp(file, data, action, onSuccess) {
    $.ajax({
        url: file,
        type: "POST",
        data: data, // jQuery encodes the values
        success: onSuccess,
        error: function (xhr) { showError(action, xhr); }
    });
}

function getrecordsasp() {
    clearInputs();
    postAsp("GetRecords.ashx", {}, "Retrieve", showRows);
}

function filtertitleasp() {
    clearInputs();
    postAsp("FilterRecords.ashx", { a: val('txtSearch2') }, "Search", showRows);
}

function getrecordbyidasp(id) {
    postAsp("GetById.ashx", { a: id }, "Retrieve", function (response) {
        if (response.status === 'success') fillForm(response.data);
    });
}

function addrecordsasp() {
    if (!hasFields(['txtTitle', 'txtGenre', 'txtReleaseDate'])) return;
    const data = { a: val('txtTitle'), b: val('txtGenre'), c: val('txtReleaseDate') };
    postAsp("AddRecord.ashx", data, "Save", function (message) {
        showSuccess("Saved!", message);
        getrecordsasp();
    });
}

function updaterecordsasp() {
    if (!hasFields(['txtId', 'txtTitle', 'txtGenre', 'txtReleaseDate'])) return;
    const data = { a: val('txtId'), b: val('txtTitle'), c: val('txtGenre'), d: val('txtReleaseDate') };
    postAsp("UpdateRecord.ashx", data, "Update", function (message) {
        showSuccess("Updated!", message);
        getrecordsasp();
    });
}

function deleterecordsasp() {
    if (!hasFields(['txtId'])) return;
    const id = val('txtId');
    confirmDelete(function () {
        postAsp("DeleteRecord.ashx", { a: id }, "Delete", function (message) {
            showSuccess("Deleted!", message);
            getrecordsasp();
        });
    });
}

$(document).ready(getrecordsasp);
</script>
</body>
</html>
