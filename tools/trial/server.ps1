# CamtrapDP Studio: a small local web server for the trial package (Windows).
# Serves the "app" folder at http://localhost:<port>/ with PowerShell only.
# No administrator rights and no extra software are needed.
param(
  [string]$Root = (Join-Path $PSScriptRoot 'app'),
  [int]$Port = 7447,
  [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path $Root).Path.TrimEnd('\')

$mime = @{
  '.html' = 'text/html; charset=utf-8'
  '.js'   = 'text/javascript; charset=utf-8'
  '.mjs'  = 'text/javascript; charset=utf-8'
  '.cjs'  = 'text/javascript; charset=utf-8'
  '.css'  = 'text/css; charset=utf-8'
  '.json' = 'application/json'
  '.map'  = 'application/json'
  '.wasm' = 'application/wasm'
  '.svg'  = 'image/svg+xml'
  '.png'  = 'image/png'
  '.jpg'  = 'image/jpeg'
  '.ico'  = 'image/x-icon'
  '.webm' = 'video/webm'
  '.vtt'  = 'text/vtt; charset=utf-8'
  '.woff2'= 'font/woff2'
  '.ttf'  = 'font/ttf'
  '.txt'  = 'text/plain; charset=utf-8'
  '.md'   = 'text/plain; charset=utf-8'
}

# Use the first free port from $Port upwards.
$listener = $null
foreach ($p in $Port..($Port + 20)) {
  $l = New-Object System.Net.HttpListener
  $l.Prefixes.Add("http://localhost:$p/")
  try { $l.Start(); $listener = $l; $Port = $p; break } catch { $l.Close() }
}
if (-not $listener) {
  Write-Host 'エラー：使えるポートが見つかりませんでした。PC を再起動してからもう一度お試しください。'
  Read-Host 'Enter キーで閉じます'
  exit 1
}

$url = "http://localhost:$Port/"
Write-Host ''
Write-Host '========================================================'
Write-Host '  CamtrapDP Studio（試運転版）を起動しました'
Write-Host "  アドレス：$url"
Write-Host ''
Write-Host '  ・ブラウザ（Edge または Chrome）が自動で開きます。'
Write-Host '  ・使っている間は、この黒い画面を閉じないでください。'
Write-Host '  ・終わったら、この画面を右上の × で閉じてください。'
Write-Host '========================================================'
Write-Host ''
if (-not $NoBrowser) { Start-Process $url }

while ($listener.IsListening) {
  $ctx = $listener.GetContext()
  $req = $ctx.Request
  $res = $ctx.Response
  try {
    $rel = [Uri]::UnescapeDataString($req.Url.AbsolutePath).TrimStart('/').Replace('/', '\')
    $path = [IO.Path]::GetFullPath((Join-Path $Root $rel))
    if (-not ($path -eq $Root -or $path.StartsWith($Root + '\'))) {
      $res.StatusCode = 403
    } elseif (Test-Path -LiteralPath $path -PathType Container) {
      if (-not $req.Url.AbsolutePath.EndsWith('/')) {
        $res.StatusCode = 301
        $res.RedirectLocation = $req.Url.AbsolutePath + '/'
      } else {
        $path = Join-Path $path 'index.html'
      }
    }
    if ($res.StatusCode -eq 200) {
      if (Test-Path -LiteralPath $path -PathType Leaf) {
        $ext = [IO.Path]::GetExtension($path).ToLower()
        $type = $mime[$ext]
        if (-not $type) { $type = 'application/octet-stream' }
        $res.ContentType = $type
        $res.AddHeader('Cache-Control', 'no-cache')
        $fs = [IO.File]::OpenRead($path)
        try {
          $res.ContentLength64 = $fs.Length
          if ($req.HttpMethod -ne 'HEAD') { $fs.CopyTo($res.OutputStream) }
        } finally { $fs.Close() }
      } else {
        $res.StatusCode = 404
      }
    }
  } catch {
    # The browser may cancel a request (for example when a video is seeked); ignore it.
  } finally {
    try { $res.Close() } catch {}
  }
}
