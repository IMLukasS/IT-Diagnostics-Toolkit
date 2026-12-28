# IT Diagnostics Toolkit

A PowerShell command-line tool that runs basic Windows diagnostics and saves timestamped reports.

## Features
- Hostname, Windows version and uptime
- CPU, RAM and disk information, with a warning below 15% free space
- IP address, gateway and DNS servers
- Gateway, public host and DNS resolution tests
- Menu, per-check error handling and text reports

## Usage
From the project folder, in PowerShell:

```powershell
.\src\diagnostics.ps1
```

If scripts are blocked, allow them for the current session:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned
```

## How it works
Queries Windows through CIM or networking cmdlets. Outputs to `reports/`.