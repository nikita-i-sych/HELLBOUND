param([string]$Godot='C:\Godot\Godot.exe')
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$pin=[guid]::NewGuid().ToString("N").Substring(0,16)
foreach($role in @('server','client','restart')){
 $proc=Start-Process -FilePath $Godot -WindowStyle Hidden -WorkingDirectory $root -ArgumentList "--headless --log-file build/recover-$role.log --script forge/reconnect.gd -- fixture photo recoverfixture $role pin=$pin" -PassThru
 if ($role -eq 'server') { $authority=$proc; Start-Sleep -Milliseconds 900 }
 elseif (!$proc.WaitForExit(26000)){ throw "Timeout $role" }
}
if (!$authority.WaitForExit(26000)){ throw "Timeout host" }
foreach($role in @('server','client','restart')){
 $log=Get-Content -Raw -LiteralPath "$root/build/recover-$role.log"
 Write-Output $log
 if ($log -notmatch 'RECOVER PASS' -or $log -match 'ERROR:'){throw "Reconnect $role"}
}
