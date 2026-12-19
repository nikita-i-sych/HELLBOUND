param([string]$Godot = 'C:\Godot\Godot.exe')
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
New-Item -ItemType Directory -Force "$root/build" | Out-Null
$bin=$Godot
$pin=[guid]::NewGuid().ToString("N").Substring(0,16)
$procs=@()
foreach ($i in @(0,4,1,2,3)){
 $role=if ($i -eq 0) {'server'} elseif ($i -eq 4) {'client invalid'} else {'client'}
 $procs+=Start-Process -FilePath $bin -WindowStyle Hidden -WorkingDirectory $root -ArgumentList "--headless --log-file build/peer$i.log --script forge/network.gd -- fixture $role pin=$pin idx=$i" -PassThru
 if ($i -eq 0) { Start-Sleep -Milliseconds 800 } else { Start-Sleep -Milliseconds 180 }
}
foreach($p in $procs){if(!$p.WaitForExit(25000)){throw "Timeout $($p.Id)"}}
foreach($i in 0..4){Write-Output "peer$i"; Get-Content -LiteralPath "$root/build/peer$i.log" | Where-Object {$_ -match 'ERROR|WARNING|NET |FAIL|PASS|SHOP|ACK'} | Select-Object -First 16}
$maps=@()
foreach ($i in 0..4) {
    $log=Get-Content -LiteralPath "$root/build/peer$i.log" -Raw
    if ($log -notmatch 'NET PASS' -or $log -match 'ERROR:|NET FAIL|WARNING:') { throw "See peer$i.log" }
    if ($log -match 'NET MAP (\d+)') { $maps+=$Matches[1] }
}
if ($maps.Count -ne 3 -or ($maps | Select-Object -Unique).Count -ne 1) {throw 'Map mismatch'}
Write-Output 'PASS all five processes'
