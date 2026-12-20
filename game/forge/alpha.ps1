param([string]$Godot = 'C:\Godot\Godot.exe')
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$bin=Join-Path $root 'build/HELLBOUND-Alpha1'
New-Item -ItemType Directory -Force $bin | Out-Null
function Invoke-AlphaGodot([string]$name, [string]$flags) {
    $log="build/$name.log"
    $process=Start-Process -FilePath $Godot -WindowStyle Hidden -PassThru -Wait -WorkingDirectory $root -ArgumentList "--headless --path . --log-file $log $flags"
    $text=Get-Content -LiteralPath "$root/$log" -Raw
    if ($process.ExitCode -ne 0 -or $text -match 'ERROR:') {throw "See $log, exit $($process.ExitCode)"}
}
Invoke-AlphaGodot 'release-import' '--import'
Invoke-AlphaGodot 'release-export' '--export-release "Windows Desktop" build/HELLBOUND-Alpha1/HELLBOUND.exe'
Copy-Item -LiteralPath "$root/PLAY_RU.txt","$root/build/Godot-LICENSE.txt" -Destination $bin
$archive=Join-Path $root 'build/HELLBOUND-Alpha1-Windows-x64.zip'
Compress-Archive -LiteralPath "$bin/HELLBOUND.exe","$bin/HELLBOUND.pck","$bin/PLAY_RU.txt","$bin/Godot-LICENSE.txt" -DestinationPath $archive -Force
Get-Item -LiteralPath $archive | Select-Object FullName,Length
Get-FileHash -LiteralPath $archive -Algorithm SHA256
