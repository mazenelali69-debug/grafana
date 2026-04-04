Set-Location "C:\noc-stack"

$cssFiles = Get-ChildItem "C:\Program Files\GrafanaLabs\grafana\public\build\grafana.*.css"

$inject = @"

/* =========================
   V4.2 AGGRESSIVE OVERDRIVE
   ========================= */

/* FORCE PANEL GLOW */
.react-grid-item .panel-container {
  border-radius: 18px !important;
  border: 1px solid rgba(168,85,247,0.35) !important;

  box-shadow:
    0 0 12px rgba(168,85,247,0.25),
    0 0 25px rgba(59,130,246,0.18),
    inset 0 0 0 1px rgba(255,255,255,0.04) !important;

  background:
    linear-gradient(180deg, rgba(12,18,22,0.98), rgba(5,10,14,1)) !important;

  transition: all .18s ease !important;
}

/* HOVER = WOW */
.react-grid-item .panel-container:hover {
  transform: translateY(-4px) scale(1.02) !important;

  box-shadow:
    0 0 25px rgba(168,85,247,0.45),
    0 0 60px rgba(59,130,246,0.25),
    0 0 80px rgba(168,85,247,0.18) !important;

  border-color: rgba(168,85,247,0.8) !important;
}

/* TOP NEON BAR STRONG */
.react-grid-item .panel-container::before {
  content: "";
  position: absolute;
  top: 0;
  left: 0;
  right: 0;
  height: 3px;

  background: linear-gradient(90deg, #22c55e, #3b82f6, #a855f7);
  box-shadow: 0 0 20px rgba(34,197,94,0.8);

  z-index: 10;
}

/* GRAPH GLOW HARD */
canvas {
  filter:
    drop-shadow(0 0 12px rgba(168,85,247,0.35))
    drop-shadow(0 0 20px rgba(59,130,246,0.25)) !important;
}

/* GAUGE GLOW HARD */
svg path,
svg circle {
  filter:
    drop-shadow(0 0 10px rgba(168,85,247,0.4))
    drop-shadow(0 0 20px rgba(34,197,94,0.2)) !important;
}

/* BIG VALUES POP */
.big-value,
[data-testid='big-value'] {
  font-weight: 900 !important;
  text-shadow:
    0 0 12px rgba(168,85,247,0.5),
    0 0 25px rgba(34,197,94,0.3) !important;
}

/* DASHBOARD BACKGROUND STRONG */
main {
  background:
    radial-gradient(circle at 50% -20%, rgba(168,85,247,0.25), transparent 30%),
    radial-gradient(circle at 10% 0%, rgba(59,130,246,0.2), transparent 30%),
    linear-gradient(180deg, #020617, #020617) !important;
}
"@

foreach ($file in $cssFiles) {
  Add-Content $file.FullName "`r`n$inject`r`n"
  Write-Host "BOOSTED => $($file.Name)" -ForegroundColor Green
}

Get-Process grafana-server -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep 2
Start-Process "C:\Program Files\GrafanaLabs\grafana\bin\grafana-server.exe"

Write-Host "V4.2 AGGRESSIVE APPLIED 🔥" -ForegroundColor Cyan