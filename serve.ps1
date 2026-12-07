# Simple local server for the "Noise Detector" project (no Python needed).
# Serves the files of this folder at http://localhost:<port> and opens the browser.
# All events and errors are written to serve-log.txt next to this file.
# To stop: close this window or press Ctrl+C.

$root = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$log = Join-Path $root 'serve-log.txt'
function Write-Log($msg, $color = 'Gray') {
  $line = (Get-Date -Format 'HH:mm:ss') + '  ' + $msg
  Write-Host $line -ForegroundColor $color
  try { Add-Content -Path $log -Value $line -Encoding UTF8 } catch {}
}

try { Set-Content -Path $log -Value "=== Start $(Get-Date) ===" -Encoding UTF8 } catch {}
Write-Log "Folder: $root"
Write-Log "PowerShell: $($PSVersionTable.PSVersion)"

$types = @{
  '.html' = 'text/html; charset=utf-8'; '.js' = 'text/javascript; charset=utf-8'
  '.css'  = 'text/css; charset=utf-8';  '.json' = 'application/json; charset=utf-8'
  '.bin'  = 'application/octet-stream'; '.png' = 'image/png'; '.jpg' = 'image/jpeg'
  '.svg'  = 'image/svg+xml'; '.ico' = 'image/x-icon'; '.wav' = 'audio/wav'; '.mp3' = 'audio/mpeg'
}

# Try ports 8000..8010 until one is free
$listener = $null; $prefix = $null
foreach ($port in 8000..8010) {
  $l = New-Object System.Net.HttpListener
  $l.Prefixes.Add("http://localhost:$port/")
  try { $l.Start(); $listener = $l; $prefix = "http://localhost:$port/"; break }
  catch { Write-Log "Port $port is busy or unavailable: $($_.Exception.Message)" 'Yellow'; $l.Close() }
}
if (-not $listener) {
  Write-Log 'Could not start the server on any port.' 'Red'
  exit 1
}

Write-Log "Server is running: $prefix" 'Green'
Write-Log 'Do NOT close this window while you use the website.' 'Green'
try { Start-Process $prefix } catch { Write-Log "Open this address in your browser: $prefix" 'Yellow' }

try {
  while ($listener.IsListening) {
    $ctx = $listener.GetContext()
    $res = $ctx.Response
    $path = ''
    try {
      $path = [Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath).TrimStart('/')
      if ($path -eq '') { $path = 'index.html' }
      $full = [IO.Path]::GetFullPath((Join-Path $root $path))
      # Only serve files inside the project folder
      if ($full.StartsWith($root, [StringComparison]::OrdinalIgnoreCase) -and (Test-Path -LiteralPath $full -PathType Leaf)) {
        $bytes = [IO.File]::ReadAllBytes($full)
        $ext = [IO.Path]::GetExtension($full).ToLower()
        if ($types.ContainsKey($ext)) { $res.ContentType = $types[$ext] } else { $res.ContentType = 'application/octet-stream' }
        $res.ContentLength64 = $bytes.Length
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
        Write-Log "200 /$path"
      } else {
        $res.StatusCode = 404
        Write-Log "404 /$path" 'Yellow'
      }
    } catch {
      Write-Log "Error serving /$path : $($_.Exception.Message)" 'Red'
      try { $res.StatusCode = 500 } catch {}
    } finally {
      try { $res.Close() } catch {}
    }
  }
} catch {
  Write-Log "Server stopped with an error: $($_.Exception.Message)" 'Red'
} finally {
  $listener.Stop()
  Write-Log 'Server stopped.'
}
