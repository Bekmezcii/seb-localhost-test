# HSC - Adim 1.1 deneyi: yardimciya (127.0.0.1:47321) hangi program baglaniyor, imzasi kimin?
# Urun koduna dokunmaz, hicbir yere bir sey gondermez. Yonetici PowerShell'de calistir.
# Akis: 1) SEB klasorundeki programlarin imzalari  2) SEB'i deney .seb dosyasiyla acar,
#        sen SEB'den cikinca  3) Chrome'da yardimcinin sayfasini acar  4) sonucu panoya kopyalar.
#Requires -RunAsAdministrator
param([int]$Minutes = 15, [switch]$ChromeOnly)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Port = 47321
$Base = 'https://bekmezcii.github.io/seb-localhost-test'
$Log = Join-Path $env:PUBLIC 'hsc-spike.txt'
$SebFile = Join-Path $env:PUBLIC 'hsc-spike.seb'
Set-Content -Path $Log -Value "HSC spike v2  $(Get-Date -Format s)  $env:COMPUTERNAME" -Encoding UTF8

function Out-Log([string]$text) { Write-Host $text; Add-Content -Path $Log -Value $text -Encoding UTF8 }

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class HscTcp {
    [DllImport("iphlpapi.dll")]
    static extern uint GetExtendedTcpTable(IntPtr table, ref int size, bool order, int af, int cls, uint reserved);
    static int P(int raw) { return ((raw & 0xFF) << 8) | ((raw >> 8) & 0xFF); }
    // Istemci tarafi baglantilar: hedefi 127.0.0.1:port olanlar. [yerelPort, pid, durum]
    public static List<int[]> Clients(int port) {
        var res = new List<int[]>();
        for (int attempt = 0; attempt < 3; attempt++) {
            int size = 0;
            GetExtendedTcpTable(IntPtr.Zero, ref size, false, 2, 5, 0);
            IntPtr buf = Marshal.AllocHGlobal(size);
            try {
                if (GetExtendedTcpTable(buf, ref size, false, 2, 5, 0) != 0) continue;
                int n = Marshal.ReadInt32(buf);
                for (int i = 0; i < n; i++) {
                    IntPtr row = IntPtr.Add(buf, 4 + i * 24);
                    int state = Marshal.ReadInt32(row, 0);
                    int lport = P(Marshal.ReadInt32(row, 8));
                    uint raddr = (uint)Marshal.ReadInt32(row, 12);
                    int rport = P(Marshal.ReadInt32(row, 16));
                    int pid = Marshal.ReadInt32(row, 20);
                    if (rport == port && raddr == 0x0100007F && pid > 4) res.Add(new int[] { lport, pid, state });
                }
                return res;
            } finally { Marshal.FreeHGlobal(buf); }
        }
        return res;
    }
}
'@

function Get-Signer([string]$path) {
    if (-not $path -or -not (Test-Path -LiteralPath $path)) { return 'dosya yok' }
    $s = Get-AuthenticodeSignature -LiteralPath $path
    if (-not $s.SignerCertificate) { return "imza yok ($($s.Status))" }
    $subj = $s.SignerCertificate.Subject
    $o = if ($subj -match 'O="?([^",]+)') { $Matches[1] } else { $subj }
    return "$($s.Status) | $o"
}

function Get-ProcLine($procId) {
    $p = Get-CimInstance Win32_Process -Filter "ProcessId=$procId" -ErrorAction SilentlyContinue
    if (-not $p) { return @{ Text = "pid $procId (kapanmis)"; Parent = 0 } }
    $cmd = [string]$p.CommandLine
    $type = ([regex]::Matches($cmd, '--(type|utility-sub-type)=\S+') | ForEach-Object { $_.Value }) -join ' '
    $text = "pid $procId  $($p.Name)  $type`n      yol: $($p.ExecutablePath)`n      imza: $(Get-Signer $p.ExecutablePath)"
    return @{ Text = $text; Parent = [int]$p.ParentProcessId }
}

$seen = @{}
$phase = 'hazirlik'
function Watch-Once {
    foreach ($c in [HscTcp]::Clients($Port)) {
        $procId = $c[1]
        $key = "$phase/$procId"
        if ($seen.ContainsKey($key)) { $seen[$key]++; continue }
        $seen[$key] = 1
        Out-Log "`n[$phase] $(Get-Date -Format HH:mm:ss.fff) yardimciya baglanan (yerel port $($c[0])):"
        $info = Get-ProcLine $procId
        Out-Log "  $($info.Text)"
        $parent = $info.Parent
        for ($i = 1; $i -le 4 -and $parent -gt 4; $i++) {
            $pinfo = Get-ProcLine $parent
            Out-Log "  ust $i : $($pinfo.Text)"
            $parent = $pinfo.Parent
        }
    }
}
function Watch-For([scriptblock]$until, [int]$seconds) {
    $end = (Get-Date).AddSeconds($seconds)
    while ((Get-Date) -lt $end) {
        Watch-Once
        if (& $until) { return $true }
        Start-Sleep -Milliseconds 15
    }
    return $false
}
# Yalniz SEB'in kendisi; SafeExamBrowser.Service hep calisan bir Windows servisidir, sayilmaz.
function Seb-Running { [bool](Get-Process -Name 'SafeExamBrowser', 'SafeExamBrowser.Client' -ErrorAction SilentlyContinue) }

try {
    # 0) Yardimci calisiyor mu
    try { $null = Invoke-WebRequest "http://127.0.0.1:$Port/exam/9" -UseBasicParsing -TimeoutSec 5; Out-Log 'Yardimci: CALISIYOR' }
    catch { Out-Log "Yardimci: YANIT YOK ($($_.Exception.Message)) - deney anlamsiz olur"; throw }

    # 1) SEB klasorundeki programlar ve imzalari
    $sebDirs = @("$env:ProgramFiles\SafeExamBrowser", "${env:ProgramFiles(x86)}\SafeExamBrowser") | Where-Object { Test-Path $_ }
    Out-Log "`n== SEB klasoru: $($sebDirs -join ', ')"
    foreach ($d in $sebDirs) {
        Get-ChildItem -Path $d -Recurse -Filter *.exe -ErrorAction SilentlyContinue | ForEach-Object {
            Out-Log ("  {0}  [{1}]  {2}" -f $_.FullName.Substring($d.Length), $_.VersionInfo.FileVersion, (Get-Signer $_.FullName))
        }
    }

    # 2) SEB
    if (-not $ChromeOnly) {
    Invoke-WebRequest "$Base/hsc-spike.seb?v=1" -UseBasicParsing -OutFile $SebFile
    $phase = 'SEB'
    Out-Log "`n== SEB aciliyor. Sinav cercevesinde hata/giris mesaji normal. 20-30 sn bekle, sonra SEB'den cik (sag alttaki cikis dugmesi ya da Ctrl+Q)."
    Start-Process -FilePath $SebFile
    if (-not (Watch-For { Seb-Running } 60)) { Out-Log 'SEB 60 sn icinde acilmadi.' }
    $null = Watch-For { -not (Seb-Running) } ($Minutes * 60)
    Out-Log "`n== SEB kapandi."
    }

    # 3) Chrome
    $phase = 'Chrome'
    Out-Log "== Chrome'da yardimcinin sayfasi aciliyor (15 sn izlenir)."
    try { Start-Process -FilePath 'chrome.exe' -ArgumentList "http://127.0.0.1:$Port/exam/9" }
    catch { Out-Log "Chrome acilamadi: $($_.Exception.Message)" }
    $null = Watch-For { $false } 15
}
finally {
    Out-Log "`n== Ozet (asama/pid = gorulme sayisi):"
    foreach ($k in $seen.Keys | Sort-Object) { Out-Log "  $k = $($seen[$k])" }
    Out-Log "== Bitti. Kayit: $Log"
    try { Get-Content -Path $Log -Raw | Set-Clipboard; Write-Host "`nSonuc panoya kopyalandi, sohbete yapistir." -ForegroundColor Green } catch {}
}
