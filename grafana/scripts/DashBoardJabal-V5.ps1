Set-Location "C:\noc-stack"

$grafanaUrl   = "http://localhost:3000"
$username     = "admin"
$password     = "morad3alamdar"
$dashboardUid = "c5c-jabal"
$backupDir    = "C:\noc-stack\grafana\dashboards\backup"

New-Item -ItemType Directory -Force -Path $backupDir | Out-Null

$pair   = "$username`:$password"
$bytes  = [System.Text.Encoding]::ASCII.GetBytes($pair)
$base64 = [Convert]::ToBase64String($bytes)

$headers = @{
    Authorization = "Basic $base64"
    "Content-Type" = "application/json"
    Accept         = "application/json"
}

# ------------------------------------------------------------
# Resolve Prometheus datasource
# ------------------------------------------------------------
$datasources = Invoke-RestMethod -Uri "$grafanaUrl/api/datasources" -Headers $headers -Method Get
$promDs = $datasources | Where-Object { $_.type -eq "prometheus" -and $_.name -eq "Prometheus" } | Select-Object -First 1
if (-not $promDs) {
    $promDs = $datasources | Where-Object { $_.type -eq "prometheus" } | Select-Object -First 1
}
if (-not $promDs) {
    throw "No Prometheus datasource found."
}

$dsObj = @{
    type = "prometheus"
    uid  = $promDs.uid
}

# ------------------------------------------------------------
# Pull existing dashboard
# ------------------------------------------------------------
$existing  = Invoke-RestMethod -Uri "$grafanaUrl/api/dashboards/uid/$dashboardUid" -Headers $headers -Method Get
$dashboard = $existing.dashboard

$timestamp  = Get-Date -Format "yyyyMMdd-HHmmss"
$backupPath = Join-Path $backupDir "DashBoardJabal-v5-backup-$timestamp.json"
($dashboard | ConvertTo-Json -Depth 100) | Set-Content -Path $backupPath -Encoding UTF8

# ------------------------------------------------------------
# Safe dashboard properties
# ------------------------------------------------------------
$dashboard.title   = "DashBoardJabal"
$dashboard.refresh = "5s"

if ($dashboard.PSObject.Properties.Name -notcontains "time") {
    $dashboard | Add-Member -NotePropertyName time -NotePropertyValue @{
        from = "now-6h"
        to   = "now"
    }
} else {
    $dashboard.time = @{
        from = "now-6h"
        to   = "now"
    }
}

if ($dashboard.PSObject.Properties.Name -notcontains "tags") {
    $dashboard | Add-Member -NotePropertyName tags -NotePropertyValue @("C5C","Jabal","V5","Grafana","FinalPolish")
} else {
    $dashboard.tags = @("C5C","Jabal","V5","Grafana","FinalPolish")
}

# ------------------------------------------------------------
# Nodes
# ------------------------------------------------------------
$nodes = @(
    @{ Name = "NODE 10"; Ip = "88.88.88.10"; IfName = "ether4"; X = 0  },
    @{ Name = "NODE 11"; Ip = "88.88.88.11"; IfName = "ether5"; X = 6  },
    @{ Name = "NODE 12"; Ip = "88.88.88.12"; IfName = "ether2"; X = 12 },
    @{ Name = "NODE 13"; Ip = "88.88.88.13"; IfName = "ether2"; X = 18 }
)

# ------------------------------------------------------------
# Expressions
# ------------------------------------------------------------
function Get-StatusExpr([string]$ip) {
    "max_over_time(probe_success{instance=`"$ip`"}[2m])"
}
function Get-PingExpr([string]$ip) {
    "avg_over_time(probe_duration_seconds{instance=`"$ip`"}[2m]) * 1000"
}
function Get-JitterExpr([string]$ip) {
    "stddev_over_time(probe_duration_seconds{instance=`"$ip`"}[5m]) * 1000"
}
function Get-LossExpr([string]$ip) {
    "(1 - avg_over_time(probe_success{instance=`"$ip`"}[5m])) * 100"
}
function Get-UptimeExpr([string]$ip) {
    "max((sysUpTime{instance=`"$ip`"} or sysUpTimeInstance{instance=`"$ip`"})) / 100"
}
function Get-RxExpr([string]$ip, [string]$ifName) {
    "rate(ifHCInOctets{instance=`"$ip`",ifName=`"$ifName`"}[2m]) * 8 / 1000000"
}
function Get-TxExpr([string]$ip, [string]$ifName) {
    "rate(ifHCOutOctets{instance=`"$ip`",ifName=`"$ifName`"}[2m]) * 8 / 1000000"
}
function Get-TotalExpr([string]$ip, [string]$ifName) {
    "((rate(ifHCInOctets{instance=`"$ip`",ifName=`"$ifName`"}[2m]) + rate(ifHCOutOctets{instance=`"$ip`",ifName=`"$ifName`"}[2m])) * 8) / 1000000"
}

# ------------------------------------------------------------
# Panel builders
# ------------------------------------------------------------
function New-StatusStrip {
    param(
        [int]$Id,
        [string]$NodeName,
        [string]$Ip,
        [string]$Expr,
        [int]$X,
        [int]$Y
    )

    [ordered]@{
        id = $Id
        type = "stat"
        title = "$NodeName  |  $Ip"
        datasource = $dsObj
        gridPos = @{
            h = 1
            w = 6
            x = $X
            y = $Y
        }
        fieldConfig = @{
            defaults = @{
                unit = "none"
                mappings = @(
                    @{
                        type = "value"
                        options = @{
                            "0" = @{
                                text  = "DOWN"
                                color = "red"
                            }
                            "1" = @{
                                text  = "UP"
                                color = "green"
                            }
                        }
                    }
                )
                thresholds = @{
                    mode = "absolute"
                    steps = @(
                        @{ color = "red"; value = $null }
                        @{ color = "green"; value = 1 }
                    )
                }
                color = @{
                    mode = "background"
                }
            }
            overrides = @()
        }
        options = @{
            reduceOptions = @{
                values = $false
                calcs  = @("lastNotNull")
                fields = ""
            }
            orientation = "horizontal"
            colorMode   = "background_solid"
            graphMode   = "none"
            justifyMode = "center"
            textMode    = "name"
            wideLayout  = $true
        }
        targets = @(
            @{
                refId = "A"
                datasource = $dsObj
                editorMode = "code"
                expr = $Expr
                instant = $true
                range = $false
                legendFormat = "Status"
            }
        )
        transparent = $false
    }
}

function New-PingGauge {
    param(
        [int]$Id,
        [string]$Expr,
        [int]$X,
        [int]$Y
    )

    [ordered]@{
        id = $Id
        type = "gauge"
        title = ""
        datasource = $dsObj
        gridPos = @{
            h = 4
            w = 6
            x = $X
            y = $Y
        }
        fieldConfig = @{
            defaults = @{
                unit = "ms"
                min  = 0
                max  = 80
                decimals = 2
                color = @{
                    mode = "thresholds"
                }
                thresholds = @{
                    mode = "absolute"
                    steps = @(
                        @{ color = "green";  value = $null }
                        @{ color = "yellow"; value = 10 }
                        @{ color = "orange"; value = 20 }
                        @{ color = "red";    value = 40 }
                    )
                }
                mappings = @()
            }
            overrides = @()
        }
        options = @{
            reduceOptions = @{
                values = $false
                calcs  = @("lastNotNull")
                fields = ""
            }
            showThresholdLabels  = $false
            showThresholdMarkers = $false
            orientation = "horizontal"
        }
        targets = @(
            @{
                refId = "A"
                datasource = $dsObj
                editorMode = "code"
                expr = $Expr
                instant = $true
                range = $false
                legendFormat = "Ping"
            }
        )
        transparent = $false
    }
}

function New-TrafficGraph {
    param(
        [int]$Id,
        [string]$IfName,
        [string]$RxExpr,
        [string]$TxExpr,
        [string]$TotalExpr,
        [int]$X,
        [int]$Y
    )

    [ordered]@{
        id = $Id
        type = "timeseries"
        title = "Traffic  |  $IfName"
        datasource = $dsObj
        gridPos = @{
            h = 7
            w = 6
            x = $X
            y = $Y
        }
        fieldConfig = @{
            defaults = @{
                unit = "Mbps"
                color = @{
                    mode = "palette-classic"
                }
                custom = @{
                    axisBorderShow = $false
                    axisCenteredZero = $false
                    axisColorMode = "text"
                    axisLabel = ""
                    axisPlacement = "auto"
                    barAlignment = 0
                    drawStyle = "line"
                    fillOpacity = 32
                    gradientMode = "opacity"
                    hideFrom = @{
                        legend = $false
                        tooltip = $false
                        viz = $false
                    }
                    insertNulls = $false
                    lineInterpolation = "smooth"
                    lineWidth = 3
                    pointSize = 2
                    scaleDistribution = @{
                        type = "linear"
                    }
                    showPoints = "never"
                    spanNulls = $true
                    stacking = @{
                        group = "A"
                        mode = "none"
                    }
                    thresholdsStyle = @{
                        mode = "off"
                    }
                }
                mappings = @()
                thresholds = @{
                    mode = "absolute"
                    steps = @(
                        @{ color = "green"; value = $null }
                        @{ color = "red";   value = 1000 }
                    )
                }
            }
            overrides = @(
                @{
                    matcher = @{
                        id = "byName"
                        options = "RX"
                    }
                    properties = @(
                        @{
                            id = "color"
                            value = @{
                                mode = "fixed"
                                fixedColor = "purple"
                            }
                        },
                        @{
                            id = "custom.fillOpacity"
                            value = 40
                        }
                    )
                },
                @{
                    matcher = @{
                        id = "byName"
                        options = "TX"
                    }
                    properties = @(
                        @{
                            id = "color"
                            value = @{
                                mode = "fixed"
                                fixedColor = "red"
                            }
                        },
                        @{
                            id = "custom.fillOpacity"
                            value = 16
                        }
                    )
                },
                @{
                    matcher = @{
                        id = "byName"
                        options = "TOTAL"
                    }
                    properties = @(
                        @{
                            id = "color"
                            value = @{
                                mode = "fixed"
                                fixedColor = "white"
                            }
                        },
                        @{
                            id = "custom.lineWidth"
                            value = 2
                        },
                        @{
                            id = "custom.fillOpacity"
                            value = 0
                        }
                    )
                }
            )
        }
        options = @{
            tooltip = @{
                mode = "multi"
                sort = "desc"
            }
            legend = @{
                showLegend = $true
                displayMode = "list"
                placement = "bottom"
            }
        }
        targets = @(
            @{
                refId = "A"
                datasource = $dsObj
                editorMode = "code"
                expr = $RxExpr
                legendFormat = "RX"
                range = $true
            },
            @{
                refId = "B"
                datasource = $dsObj
                editorMode = "code"
                expr = $TxExpr
                legendFormat = "TX"
                range = $true
            },
            @{
                refId = "C"
                datasource = $dsObj
                editorMode = "code"
                expr = $TotalExpr
                legendFormat = "TOTAL"
                range = $true
            }
        )
        transparent = $false
    }
}

function New-MiniStat {
    param(
        [int]$Id,
        [string]$Title,
        [string]$Expr,
        [string]$Unit,
        [int]$X,
        [int]$Y,
        [int]$W,
        [array]$Steps
    )

    [ordered]@{
        id = $Id
        type = "stat"
        title = ""
        datasource = $dsObj
        gridPos = @{
            h = 2
            w = $W
            x = $X
            y = $Y
        }
        fieldConfig = @{
            defaults = @{
                unit = $Unit
                decimals = 2
                color = @{
                    mode = "thresholds"
                }
                thresholds = @{
                    mode = "absolute"
                    steps = $Steps
                }
                mappings = @()
            }
            overrides = @()
        }
        options = @{
            reduceOptions = @{
                values = $false
                calcs  = @("lastNotNull")
                fields = ""
            }
            orientation = "horizontal"
            colorMode   = "value"
            graphMode   = "none"
            justifyMode = "center"
            textMode    = "value_and_name"
            wideLayout  = $true
        }
        targets = @(
            @{
                refId = "A"
                datasource = $dsObj
                editorMode = "code"
                expr = $Expr
                instant = $true
                range = $false
                legendFormat = $Title
            }
        )
        transparent = $false
    }
}

# ------------------------------------------------------------
# Build panels with tighter layout
# ------------------------------------------------------------
$panels = @()
$id = 5000

foreach ($n in $nodes) {
    $name   = [string]$n.Name
    $ip     = [string]$n.Ip
    $ifName = [string]$n.IfName
    $x      = [int]$n.X

    $panels += New-StatusStrip -Id $id -NodeName $name -Ip $ip -Expr (Get-StatusExpr $ip) -X $x -Y 0
    $id++

    $panels += New-PingGauge -Id $id -Expr (Get-PingExpr $ip) -X $x -Y 1
    $id++

    $panels += New-TrafficGraph -Id $id `
        -IfName $ifName `
        -RxExpr (Get-RxExpr $ip $ifName) `
        -TxExpr (Get-TxExpr $ip $ifName) `
        -TotalExpr (Get-TotalExpr $ip $ifName) `
        -X $x -Y 5
    $id++

    $panels += New-MiniStat -Id $id `
        -Title "Jitter" `
        -Expr (Get-JitterExpr $ip) `
        -Unit "ms" `
        -X $x -Y 12 -W 2 `
        -Steps @(
            @{ color = "green";  value = $null }
            @{ color = "yellow"; value = 5 }
            @{ color = "orange"; value = 15 }
            @{ color = "red";    value = 30 }
        )
    $id++

    $panels += New-MiniStat -Id $id `
        -Title "Loss" `
        -Expr (Get-LossExpr $ip) `
        -Unit "percent" `
        -X ($x + 2) -Y 12 -W 2 `
        -Steps @(
            @{ color = "green";  value = $null }
            @{ color = "yellow"; value = 1 }
            @{ color = "orange"; value = 5 }
            @{ color = "red";    value = 15 }
        )
    $id++

    $panels += New-MiniStat -Id $id `
        -Title "Uptime" `
        -Expr (Get-UptimeExpr $ip) `
        -Unit "dtdurations" `
        -X ($x + 4) -Y 12 -W 2 `
        -Steps @(
            @{ color = "red";    value = $null }
            @{ color = "yellow"; value = 3600 }
            @{ color = "green";  value = 86400 }
        )
    $id++
}

$dashboard.panels = $panels

if (-not $dashboard.version) {
    $dashboard.version = 1
} else {
    $dashboard.version = [int]$dashboard.version + 1
}

$body = @{
    dashboard = $dashboard
    overwrite = $true
    message   = "DashBoardJabal V5 Grafana Final Polish"
} | ConvertTo-Json -Depth 100

$result = Invoke-RestMethod -Uri "$grafanaUrl/api/dashboards/db" -Method Post -Headers $headers -Body $body

Write-Host ""
Write-Host "DONE: DashBoardJabal V5 updated." -ForegroundColor Green
Write-Host "Slug   => $($result.slug)" -ForegroundColor Cyan
Write-Host "Backup => $backupPath" -ForegroundColor Yellow