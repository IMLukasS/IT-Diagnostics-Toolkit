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

function Get-ResourceInfo{
    Write-Host "`n===CPU and Memory Information ===" -ForegroundColor Cyan

    try{
        $cpus = Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop
        foreach($cpu in $cpus){
            Write-Host "CPU: $($cpu.Name)"
            Write-Host "CPU load: $($cpu.LoadPercentage)%"
        }
    }
    catch{
        Write-Host "CPU check failed: $($_.Exception.Message)" -ForegroundColor Red
    }
    try{
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
        #Values are in GB
        $totalRAM = $os.TotalVisibleMemorySize / 1MB
        $freeRAM = $os.FreePhysicalMemory / 1MB
        Write-Host("RAM: $freeRAM GB free of $totalRAM GB")
    }
    catch{
        Write-Host "RAM check failed: $($_.Exception.Message)" -ForegroundColor Red
    }
    Write-Host "`n=== Disk Space ===" -ForegroundColor Cyan

    try{
        # DriveType 3 local fixed disks
        $disks = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DriveType=3" -ErrorAction Stop

        foreach($disk in $disks){
            if(-not $disk.Size){continue}

            $freePercent = ($disk.FreeSpace / $disk.Size) * 100
            Write-Host ("{0}  {1:N1} GB free of {2:N1} GB ({3:N0}% free)" -f $disk.DeviceID, ($disk.FreeSpace / 1GB), ($disk.Size / 1GB), $freePercent)

            if ($freePercent -lt 15) {
                Write-Host "WARNING: Low disk space on $($disk.DeviceID)" -ForegroundColor Yellow
            }
        }
    }
    catch{
        Write-Host "Disk check failed: $($_.Exception.Message)" -ForegroundColor Red
    }
}

Get-SystemInfo
Get-ResourceInfo