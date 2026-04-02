Set-Location "C:\noc-stack"
$ErrorActionPreference = "SilentlyContinue"

Get-Process prometheus -ErrorAction SilentlyContinue | Stop-Process -Force
Get-Process snmp_exporter -ErrorAction SilentlyContinue | Stop-Process -Force
Get-Process grafana-server -ErrorAction SilentlyContinue | Stop-Process -Force
Get-Process blackbox_exporter -ErrorAction SilentlyContinue | Stop-Process -Force

Start-Sleep -Seconds 2

Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile","-ExecutionPolicy","Bypass","-Command","Set-Location 'C:\noc-stack\prometheus'; .\prometheus.exe --config.file='C:\noc-stack\prometheus\prometheus.yml' --web.listen-address=:8080"

Start-Sleep -Seconds 3

Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile","-ExecutionPolicy","Bypass","-Command","Set-Location 'C:\noc-stack\snmp'; .\snmp_exporter.exe --config.file='C:\noc-stack\snmp\snmp.yml'"

Start-Sleep -Seconds 3

Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile","-ExecutionPolicy","Bypass","-Command","& 'C:\noc-stack\blackbox\blackbox_exporter-0.25.0.windows-amd64\blackbox_exporter.exe' --config.file='C:\noc-stack\blackbox\blackbox.yml'"

Start-Sleep -Seconds 3

Get-Process grafana-server -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 2
Remove-Item -Recurse -Force "C:\noc-stack\grafana\data\unified-search" -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force "C:\noc-stack\grafana\data\png" -ErrorAction SilentlyContinue
Remove-Item -Recurse -Force "C:\noc-stack\grafana\data\cache" -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile","-ExecutionPolicy","Bypass","-Command","Set-Location 'C:\noc-stack\grafana\bin'; .\grafana-server.exe"
