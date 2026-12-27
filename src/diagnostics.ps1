#IT Diagnostics Toolkit

function Get-SystemInfo{
    Write-Host "`n=== System Information ===" -ForegroundColor Cyan

    try{
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
        $uptime = (Get-Date) - $os.LastBootUpTime

        Write-Host "Hostname: $($env:COMPUTERNAME)"
        Write-Host "OS: $($os.Caption)"
        Write-Host "Version: $($os.Version)"
        Write-Host "Uptime: $($uptime.Days) days, $($uptime.Hours) hours, $($uptime.Minutes) minutes"
    }
    catch{
        Write-Host "System check failed: $($_.Exception.Message)" -ForegroundColor Red
    }
}

Get-SystemInfo