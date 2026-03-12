package require mysqltcl

set DB_HOST localhost
set DB_USER cocozip
set DB_PASS "BB4-QerHVORyNIzr"
set DB_NAME zipcode_db


proc db_connect {} {
    global DB_HOST DB_USER DB_PASS DB_NAME
    mysqlconnect -host $DB_HOST -user $DB_USER -password $DB_PASS -db $DB_NAME
}


proc urldecode {data} {

    set data [string map {+ " "} $data]

    set result ""
    set i 0
    set len [string length $data]

    while {$i < $len} {

        set c [string index $data $i]

        if {$c eq "%"} {

            set hex [string range $data [expr {$i+1}] [expr {$i+2}]]
            append result [binary decode hex $hex]
            incr i 3

        } else {

            append result $c
            incr i
        }
    }

    return $result
}


proc parse_query {path key} {

    if {[regexp {\?(.*)} $path -> qs]} {

        foreach pair [split $qs &] {

            lassign [split $pair =] k v

            if {$k eq $key} {
                return [encoding convertfrom utf-8 [urldecode $v]]
            }
        }
    }

    return ""
}


proc search_addr {db addr} {

    set sql "SELECT zipcode,prefectures,city,town
             FROM zipcode
             WHERE CONCAT(prefectures,city,town) LIKE '%$addr%'
             LIMIT 50"

    return [mysqlsel $db $sql -list]
}


proc search_zip {db zip} {

    set sql "SELECT zipcode,prefectures,city,town
             FROM zipcode
             WHERE zipcode LIKE '$zip%'
             LIMIT 50"

    return [mysqlsel $db $sql -list]
}


proc build_rows {rows} {

    set html ""

    foreach row $rows {

        lassign $row zip pref city town

        set addr "$pref$city$town"

        set zipfmt "[string range $zip 0 2]-[string range $zip 3 6]"

        append html "<tr>"
        append html "<td style='font-weight:bold;color:#5e5086'>〒$zipfmt</td>"
        append html "<td style='font-size:1.05rem'>$addr</td>"
        append html "<td style='text-align:right'>"
        append html "<button class='map-btn' onclick=\"openMap('$addr')\">MAP</button>"
        append html "<button class='ai-btn' onclick=\"openAI('$addr')\">AI</button>"
        append html "</td>"
        append html "</tr>"
    }

    return $html
}


proc html_page {rows qAddr qZip} {

    set result_html ""

    if {[llength $rows] > 0} {

        append result_html "<div class='card'>"
        append result_html "<h2>検索結果</h2>"
        append result_html "<table>"
        append result_html [build_rows $rows]
        append result_html "</table>"
        append result_html "</div>"

    } elseif {$qAddr ne "" || $qZip ne ""} {

        append result_html "<div class='card'>該当なし</div>"
    }

return "<!DOCTYPE html>
<html>
<head>
<meta charset='utf-8'>
<title>Tcl DB サービス</title>

<link rel='icon' href='https://upload.wikimedia.org/wikipedia/commons/thumb/c/c6/Tcl9_logo.png/250px-Tcl9_logo.png'>

<style>

body{margin:0;font-family:sans-serif;background:#f0f2f5}

.header{
background:#007d9c;
color:white;
display:flex;
align-items:center;
justify-content:space-between;
padding:10px 25px;
}

.title-box{
display:flex;
align-items:center;
}

.title-box img{
height:42px;
margin-right:12px;
}

.title-text{
font-size:26px;
font-weight:bold;
}

.nav{
display:flex;
align-items:center;
gap:10px;
}

.nav-btn{
color:white;
border:1px solid rgba(255,255,255,0.5);
padding:6px 16px;
border-radius:20px;
text-decoration:none;
font-size:13px;
font-weight:bold;
}

.nav-btn:hover{
background:white;
color:#007d9c;
}

.container{
max-width:1000px;
margin:auto;
padding:40px;
}

.search-row{
display:flex;
gap:20px;
margin-bottom:25px;
}

.card{
background:white;
padding:24px;
border-radius:8px;
box-shadow:0 4px 6px rgba(0,0,0,0.1);
flex:1;
}

.card h2{
margin-top:0;
}

input{
width:100%;
padding:12px;
border:1px solid #ddd;
border-radius:4px;
box-sizing:border-box;
}

button{
cursor:pointer;
}

.search-btn{
width:100%;
margin-top:10px;
padding:12px;
background:#007d9c;
color:white;
border:none;
border-radius:4px;
font-weight:bold;
}

table{
width:100%;
border-collapse:collapse;
margin-top:15px;
}

td{
padding:12px;
border-bottom:1px solid #eee;
}

.map-btn{
background:#ea4335;
color:white;
border:none;
padding:8px 14px;
border-radius:6px;
margin-right:6px;
font-weight:bold;
}

.ai-btn{
background:#10a37f;
color:white;
border:none;
padding:8px 14px;
border-radius:6px;
font-weight:bold;
}

</style>

<script>

function openMap(addr){
window.open('https://www.google.com/maps/search/'+encodeURIComponent(addr),'_blank')
}

function openAI(addr){
window.open('https://chatgpt.com/?q='+encodeURIComponent(addr+' について詳しく教えて'),'_blank')
}

</script>

</head>

<body>

<div class='header'>

<div class='title-box'>

<img src='https://upload.wikimedia.org/wikipedia/commons/thumb/c/c6/Tcl9_logo.png/250px-Tcl9_logo.png'>

<div class='title-text'>Tcl DB サービス</div>

</div>

<div class='nav'>

<a class='nav-btn' href='https://ja.wikipedia.org/wiki/Tcl' target='_blank'>Info</a>
<a class='nav-btn' href='/docs/readme.html'>ReadMe</a>

<img src='https://sv1.etech21.net/assets/eTech21.png'
style='height:34px;margin-left:10px'>
<span style='font-size:1.5rem;color:#ccc;'>e-Tech21.net</span>
</div>

</div>


<div class='container'>

<div class='search-row'>

<div class='card'>
<h2>住所検索</h2>
<form method='GET'>
<input name='addr' placeholder='新宿区歌舞伎町' value='$qAddr'>
<button class='search-btn'>住所から調べる</button>
</form>
</div>

<div class='card'>
<h2>郵便番号検索</h2>
<form method='GET'>
<input name='zip' placeholder='1600021' maxlength='7' value='$qZip'>
<button class='search-btn'>番号から調べる</button>
</form>
</div>

</div>

$result_html

</div>

</body>
</html>"
}


proc handler {sock addr port} {

    gets $sock line
    set path [lindex [split $line " "] 1]

    set qAddr [parse_query $path addr]
    set qZip  [parse_query $path zip]

    set rows {}

    if {$qAddr ne "" || $qZip ne ""} {

        set db [db_connect]

        if {$qAddr ne ""} {
            set rows [search_addr $db $qAddr]
        }

        if {$qZip ne ""} {
            set rows [search_zip $db $qZip]
        }

        mysqlclose $db
    }

    set html [html_page $rows $qAddr $qZip]

    puts $sock "HTTP/1.1 200 OK"
    puts $sock "Content-Type: text/html; charset=utf-8"
    puts $sock ""
    puts $sock $html

    close $sock
}


socket -server handler 8119

puts "Tcl server start"
puts "http://127.0.0.1:8119/"
puts "https://tcl.etech21.net/"

vwait forever
