# B yolu deneyi: yerel sayfa (http://127.0.0.1:47400/) internetteki sayfayi cercevede acar.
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
<h2>Yerel sayfa (http://127.0.0.1:47400) &middot; deney surumu v3</h2>
<p>S1. <button onclick="s1()">Yerel sayfadan yardimciya istek</button> <span id="s1"></span></p>
<style>iframe.frame{height:300px}</style>
<iframe class="frame" src="https://bekmezcii.github.io/seb-localhost-test/spike-frame.html?v=3"></iframe>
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
window.addEventListener("message", async (e) => {
  if (e.origin !== "https://bekmezcii.github.io" || !e.data || e.data.type !== "probe") return;
  const d = await probe();
  e.source.postMessage({ type: "probe-result", ok: d.ok, detail: d.detail }, e.origin);
});
</script></body></html>
'@
$bytes = [Text.Encoding]::UTF8.GetBytes($html)
$l = New-Object System.Net.HttpListener
$l.Prefixes.Add('http://127.0.0.1:47400/')
$l.Start()
Write-Host 'Yerel sayfa hazir: http://127.0.0.1:47400/  (kapatmak icin pencereyi kapat)' -ForegroundColor Green
while ($l.IsListening) {
  $c = $l.GetContext()
  try {
    $c.Response.ContentType = 'text/html; charset=utf-8'
    if ($c.Request.Url.AbsolutePath -ne '/') {
      $c.Response.StatusCode = 404
    } else {
      $c.Response.ContentLength64 = $bytes.Length
      if ($c.Request.HttpMethod -ne 'HEAD') { $c.Response.OutputStream.Write($bytes, 0, $bytes.Length) }
    }
  } catch {
    Write-Host ("Istek hatasi (onemsiz): " + $_.Exception.Message) -ForegroundColor Yellow
  } finally {
    try { $c.Response.Close() } catch {}
  }
}
