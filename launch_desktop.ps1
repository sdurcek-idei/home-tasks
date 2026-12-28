$port = 8765
$url = "http://127.0.0.1:$port"

# Check if local server is already listening
$isRunning = $false
try {
    $tcp = New-Object System.Net.Sockets.TcpClient
    $tcp.Connect("127.0.0.1", $port)
    $tcp.Close()
    $isRunning = $true
} catch {
    $isRunning = $false
}

if (-not $isRunning) {
    $serverScript = Join-Path $PSScriptRoot "desktop_server.ps1"
    Start-Process -FilePath "powershell.exe" -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$serverScript`"" -WindowStyle Hidden
    # Wait briefly for server to start
    for ($i = 0; $i -lt 20; $i++) {
        Start-Sleep -Milliseconds 150
        try {
            $tcp = New-Object System.Net.Sockets.TcpClient
            $tcp.Connect("127.0.0.1", $port)
            $tcp.Close()
            break
        } catch {}
    }
}

# Launch in clean standalone app window (Edge or Chrome)
$browsers = @(
    "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
    "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
    "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe",
    "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe"
)

$browserExe = $browsers | Where-Object { Test-Path $_ } | Select-Object -First 1

if ($browserExe) {
    Start-Process -FilePath $browserExe -ArgumentList "--app=$url --window-size=1280,820"
} else {
    Start-Process $url
}
