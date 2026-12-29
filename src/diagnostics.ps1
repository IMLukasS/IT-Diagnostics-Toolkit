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
        Write-Host ("RAM: {0:N1} GB free of {1:N1} GB" -f $freeRAM, $totalRAM)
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

            if($freePercent -lt 15){
                Write-Host "WARNING: Low disk space on $($disk.DeviceID)" -ForegroundColor Yellow
            }
        }
    }
    catch{
        Write-Host "Disk check failed: $($_.Exception.Message)" -ForegroundColor Red
    }
}

function Get-NetworkInfo{
    Write-Host "`n=== Network Configuration ===" -ForegroundColor Cyan

    $gateway = $null
    try{
        # Only adapters with a default gateway
        $configs = Get-NetIPConfiguration -ErrorAction Stop | Where-Object{$_.IPv4DefaultGateway}

        if(-not $configs){
            Write-Host "WARNING: No adapter with a default gateway found" -ForegroundColor Yellow
        }

        foreach($config in $configs){
            $dns = Get-DnsClientServerAddress -InterfaceIndex $config.InterfaceIndex -AddressFamily IPv4 -ErrorAction Stop

            Write-Host "Adapter: $($config.InterfaceAlias)"
            Write-Host "IP address: $($config.IPv4Address.IPAddress -join ', ')"
            Write-Host "Gateway: $($config.IPv4DefaultGateway.NextHop -join ', ')"
            Write-Host "DNS servers: $($dns.ServerAddresses -join ', ')"

            if(-not $gateway){
                $gateway = @($config.IPv4DefaultGateway.NextHop)[0]
            }
        }
    }
    catch{
        Write-Host "Network configuration check failed: $($_.Exception.Message)" -ForegroundColor Red
    }

    Write-Host "`n=== Connectivity Tests ===" -ForegroundColor Cyan

    $targets = [ordered]@{"Gateway" = $gateway; "Public host" = "1.1.1.1"}

    foreach($name in $targets.Keys){
        $target = $targets[$name]
        if(-not $target){
            Write-Host "$name test skipped: no address" -ForegroundColor Yellow
            continue
        }

        try{
            if(Test-Connection -ComputerName $target -Count 2 -Quiet -ErrorAction Stop){
                Write-Host "$name ($target): reachable" -ForegroundColor Green
            }
            else{
                Write-Host "$name ($target): no ping reply" -ForegroundColor Yellow
            }
        }
        catch{
            Write-Host "$name test failed: $($_.Exception.Message)" -ForegroundColor Red
        }
    }

    try{
        Resolve-DnsName -Name "microsoft.com" -ErrorAction Stop | Out-Null
        Write-Host "DNS resolution: working" -ForegroundColor Green
    }
    catch{
        Write-Host "DNS resolution failed: $($_.Exception.Message)" -ForegroundColor Red
    }
}

function Get-ServiceInfo{
    Write-Host "`n=== Stopped Automatic Services ===" -ForegroundColor Cyan

    try{
        $services = Get-CimInstance -ClassName Win32_Service -Filter "StartMode='Auto' AND State<>'Running'" -ErrorAction Stop

        if(-not $services){
            Write-Host "All automatic services are running" -ForegroundColor Green
        }
        foreach($service in $services){
            Write-Host "$($service.Name) - $($service.DisplayName) ($($service.State))" -ForegroundColor Yellow
        }
    }
    catch{
        Write-Host "Service check failed: $($_.Exception.Message)" -ForegroundColor Red
    }
}

function Get-EventInfo{
    Write-Host "`n=== System Errors (last 24 hours, newest 10) ===" -ForegroundColor Cyan

    try{
        # Level 1 = Critical, 2 = Error
        $filter = @{LogName = "System"; Level = 1, 2; StartTime = (Get-Date).AddHours(-24)}
        $entries = Get-WinEvent -FilterHashtable $filter -MaxEvents 10 -ErrorAction Stop

        foreach($entry in $entries){
            $firstLine = ("$($entry.Message)" -split "`r?`n")[0]
            Write-Host "$($entry.TimeCreated)  ID $($entry.Id)  $($entry.ProviderName)"
            Write-Host "  $firstLine"
        }
    }
    catch{
        if($_.FullyQualifiedErrorId -like "NoMatchingEventsFound*"){
            Write-Host "No critical or error events found" -ForegroundColor Green
        }
        else{
            Write-Host "Event log check failed: $($_.Exception.Message)" -ForegroundColor Red
        }
    }
}

function Invoke-Report {
    param([string[]]$Checks)

    $reportDir = Join-Path (Split-Path $PSScriptRoot -Parent) "reports"
    $timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
    $reportPath = Join-Path $reportDir "diagnostics_$timestamp.txt"
    $recording = $false

    try{
        New-Item -ItemType Directory -Path $reportDir -Force -ErrorAction Stop | Out-Null
        Start-Transcript -Path $reportPath -ErrorAction Stop | Out-Null
        $recording = $true
    }
    catch{
        Write-Host "Could not create report: $($_.Exception.Message)" -ForegroundColor Red
    }

    try{
        foreach($check in $Checks) { & $check }
    }
    finally{
        if($recording) {
            Stop-Transcript | Out-Null
            Write-Host "`nReport saved to: $reportPath" -ForegroundColor Green
        }
    }
}

do{
    Write-Host "`n=== IT Diagnostics Toolkit ===" -ForegroundColor Cyan
    Write-Host "1. System information"
    Write-Host "2. CPU, RAM and disk"
    Write-Host "3. Network diagnostics"
    Write-Host "4. Run all checks"
    Write-Host "5. Stopped services"
    Write-Host "6. Recent system errors"
    Write-Host "Q. Quit"
    $choice = Read-Host "Choose an option"

    switch($choice){
        "1" { Invoke-Report "Get-SystemInfo" }
        "2" { Invoke-Report "Get-ResourceInfo" }
        "3" { Invoke-Report "Get-NetworkInfo" }
        "4" { Invoke-Report "Get-SystemInfo", "Get-ResourceInfo", "Get-NetworkInfo", "Get-ServiceInfo", "Get-EventInfo" }
        "5" { Invoke-Report "Get-ServiceInfo" }
        "6" { Invoke-Report "Get-EventInfo" }
        "q" { Write-Host "Goodbye" }
        default{ Write-Host "Invalid option" -ForegroundColor Yellow }
    }
} while ($choice -ne "q")