Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile","-ExecutionPolicy","Bypass","-Command","Set-Location 'C:\noc-stack\prometheus'; .\prometheus.exe --web.listen-address=:8080"
Start-Sleep -Seconds 2
Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile","-ExecutionPolicy","Bypass","-Command","Set-Location 'C:\noc-stack\snmp'; .\snmp_exporter.exe"
Start-Sleep -Seconds 2
Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile","-ExecutionPolicy","Bypass","-Command","Set-Location 'C:\noc-stack\grafana\bin'; .\grafana-server.exe"
