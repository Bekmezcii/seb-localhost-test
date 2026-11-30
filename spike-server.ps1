# B yolu deneyi: yerel sayfa (http://127.0.0.1:47400/) internetteki sayfayi cercevede acar.
# v7: /exam/{id}?t=TOKEN sinavi start-framed ile cercevede acar (Faz 7 - Adim 7.1, S8).
# Yonetici PowerShell'de calistir. Durdurmak icin pencereyi kapat (ya da Ctrl+C).
$html = @'
<!doctype html>
<html lang="tr"><head><meta charset="utf-8"><title>Spike yerel sayfa</title>
<style>
 body{font-family:system-ui,sans-serif;margin:12px}
 button{font-size:15px;padding:6px 12px}
 .ok{color:#106b10;font-weight:600}.bad{color:#b00020;font-weight:600}
 iframe{width:100%;height:230px;border:2px solid #446;margin-top:8px}
 iframe.big{height:420px}
</style></head><body>
<h2>Yerel sayfa (http://127.0.0.1:47400) &middot; deney surumu v7</h2>
<p>S1. <button onclick="s1()">Yerel sayfadan yardimciya istek</button> <span id="s1"></span></p>
<style>iframe.frame{height:300px}</style>
<iframe class="frame" src="https://bekmezcii.github.io/seb-localhost-test/spike-frame.html?v=3"></iframe>
<p>S7. Sunucunun verdigi cerez cercevede saklaniyor mu? <button onclick="s7()">S7'yi baslat</button> <span id="s7"></span></p>
<iframe id="s7set" class="frame" style="height:120px"></iframe>
<p>S7 kontrol cercevesi (sunucunun gordugu cerezler):</p>
<iframe id="s7see" class="frame" style="height:160px"></iframe>
<p>S4. AITutor sinav sayfasi cercevede aciliyor mu? (Giris istemesi normal; bos/hata sayfasi olmamali)</p>
<iframe class="big" src="https://aitutor.academy/exam/7"></iframe>
<script>
const H = "http://127.0.0.1:47321/v1/info";
async function probe() {
  const c = new AbortController(); const t = setTimeout(() => c.abort(), 6000);
  const t0 = performance.now();
  try {
    const r = await fetch(H, { mode: "no-cors", cache: "no-store", signal: c.signal });
    return { ok: true, detail: r.type + ", " + Math.round(performance.now() - t0) + " ms" };
  } catch (e) {
    return { ok: false, detail: (e && e.name) + ", " + Math.round(performance.now() - t0) + " ms" };
  } finally { clearTimeout(t); }
}
async function s1() {
  const el = document.getElementById("s1"); el.textContent = "...";
  const d = await probe();
  el.innerHTML = d.ok ? '<span class="ok">ULASTI</span> (' + d.detail + ')' : '<span class="bad">ENGELLENDI</span> (' + d.detail + ')';
}

async function s7() {
  const el = document.getElementById("s7"); el.textContent = "...";
  const ck = (v) => "Set-Cookie=" + encodeURIComponent(v);
  const url = "https://httpbin.org/response-headers?" +
    ck("s7part=1; Secure; SameSite=None; Partitioned; Path=/; Max-Age=600") + "&" +
    ck("s7none=1; Secure; SameSite=None; Path=/; Max-Age=600") + "&" +
    ck("s7lax=1; Secure; SameSite=Lax; Path=/; Max-Age=600");
  const f = document.getElementById("s7set");
  const loaded = new Promise((res) => { f.onload = res; setTimeout(res, 8000); });
  f.src = url; await loaded;
  document.getElementById("s7see").src = "https://httpbin.org/cookies?ts=" + Date.now();
  const c = new AbortController(); const t = setTimeout(() => c.abort(), 8000);
  try {
    const r = await fetch("https://httpbin.org/cookies", { credentials: "include", cache: "no-store", signal: c.signal });
    const k = (await r.json()).cookies || {};
    const v = (n) => k[n] ? '<span class="ok">VAR</span>' : '<span class="bad">YOK</span>';
    el.innerHTML = "Partitioned: " + v("s7part") + " &middot; None: " + v("s7none") + " &middot; Lax: " + v("s7lax");
  } catch (e) {
    el.innerHTML = '<span class="bad">OLCULEMEDI</span> (' + (e && e.name) + ') - alttaki kontrol cercevesine bak: s7part / s7none yaziyor mu?';
  } finally { clearTimeout(t); }
}
window.addEventListener("message", async (e) => {
  if (e.origin !== "https://bekmezcii.github.io" || !e.data || e.data.type !== "probe") return;
  const d = await probe();
  e.source.postMessage({ type: "probe-result", ok: d.ok, detail: d.detail }, e.origin);
});
</script></body></html>
'@
$bytes = [Text.Encoding]::UTF8.GetBytes($html)
$examHtml = @'
<!doctype html>
<html lang="tr"><head><meta charset="utf-8"><title>Spike sinav cercevesi</title>
<style>
 html,body{margin:0;height:100%;font-family:system-ui,sans-serif}
 #bar{height:28px;line-height:28px;padding:0 10px;font-size:13px;background:#223;color:#fff}
 iframe{display:block;width:100%;height:calc(100% - 28px);border:0}
</style></head><body>
<div id="bar"></div>
<iframe id="exam" allow="fullscreen"></iframe>
<script>
// Adim 7.1 (S8): SEB bu sayfayi test .seb'in Start URL'iyle acar:
//   http://127.0.0.1:47400/exam/{id}?t=TOKEN   (TOKEN: Chrome'daki Open in Safe Exam Browser)
// Sinav cercevede https://aitutor.academy/exam/{id}/start-framed?t=TOKEN ile acilir.
const id = location.pathname.split("/")[2];
const t = new URLSearchParams(location.search).get("t");
const src = "https://aitutor.academy/exam/" + encodeURIComponent(id) +
  (t ? "/start-framed?t=" + encodeURIComponent(t) : "");
document.getElementById("bar").textContent =
  "Yerel cerceve v7 (S8) - sinav " + id + " - token: " + (t ? "VAR" : "YOK (cerceve oturumsuz acilir)");
document.getElementById("exam").src = src;
// Sunucuya girilen Config Key (sinav 9'un test .seb'i). SEB'in bu sayfa icin verdigi
// hash ile karsilastirilir: ESLESTI ise anahtar dogru hesaplanmis demektir.
const CK = "49101cb5d07b927b7450300495f172cad2a46585eb1fd1d42767bba5c5a8e443";
async function ckCheck() {
  const bar = document.getElementById("bar");
  const seb = window.SafeExamBrowser;
  if (!seb || !seb.security) { bar.textContent += " - JS API YOK"; return; }
  const sent = seb.security.configKey || "";
  const url = location.href.split("#")[0];
  const buf = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(url + CK));
  const mine = Array.from(new Uint8Array(buf)).map((b) => b.toString(16).padStart(2, "0")).join("");
  bar.textContent += " - Config Key: " + (sent && sent.toLowerCase() === mine ? "ESLESTI" : "ESLESMEDI (" + sent.slice(0, 12) + ")");
}
// SEB sayfaya JS API'yi eszamansiz ekler: 5 sn'ye kadar bekle.
(function waitApi(n) {
  if (window.SafeExamBrowser || n >= 50) { ckCheck(); return; }
  setTimeout(() => waitApi(n + 1), 100);
})(0);
</script></body></html>
'@
$examBytes = [Text.Encoding]::UTF8.GetBytes($examHtml)
$l = New-Object System.Net.HttpListener
$l.Prefixes.Add('http://127.0.0.1:47400/')
$l.Start()
Write-Host 'Yerel sayfa hazir: http://127.0.0.1:47400/  (kapatmak icin pencereyi kapat)' -ForegroundColor Green
while ($l.IsListening) {
  $c = $l.GetContext()
  try {
    $c.Response.ContentType = 'text/html; charset=utf-8'
    $path = $c.Request.Url.AbsolutePath
    $body = $null
    if ($path -eq '/') { $body = $bytes }
    elseif ($path -match '^/exam/\d+$') { $body = $examBytes }
    if ($null -eq $body) {
      $c.Response.StatusCode = 404
    } else {
      $c.Response.ContentLength64 = $body.Length
      if ($c.Request.HttpMethod -ne 'HEAD') { $c.Response.OutputStream.Write($body, 0, $body.Length) }
    }
  } catch {
    Write-Host ("Istek hatasi (onemsiz): " + $_.Exception.Message) -ForegroundColor Yellow
  } finally {
    try { $c.Response.Close() } catch {}
  }
}
