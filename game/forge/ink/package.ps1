# Build the art demo from a clean resource set. Do not edit the game's
# project settings or overwrite the campaign PCK.
param([string]$Godot = 'C:\Godot\Godot.exe')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$work = Join-Path $root 'build\benchmark'
$stage = Join-Path $work 'standalone'
$bin = Join-Path $work 'ArtBenchmark'
$utf8 = [System.Text.UTF8Encoding]::new($false)
$null = New-Item -ItemType Directory -Force -Path "$stage\benchmark","$stage\models",$bin
function Invoke-DemoGodot([string]$Arguments,[string]$LogName) {
    $log = Join-Path $work $LogName
    $argsText = "--headless --path . --log-file `"$log`" $Arguments"
    $proc = Start-Process -FilePath $Godot -ArgumentList $argsText -WorkingDirectory $stage -WindowStyle Hidden -Wait -PassThru
    if ($proc.ExitCode -ne 0 -or (Select-String -LiteralPath $log -Pattern 'ERROR:' -Quiet)) {
        throw "Godot failed. See $log"
    }
}

$project = [IO.File]::ReadAllText("$root\project.godot")
$project = $project -replace 'config/name=.*','config/name="ArtBenchmark"'
$project = $project.Replace('res://main.tscn','res://benchmark/ArtBenchmark.tscn')
$project = $project.Replace('window_width_override=1280','window_width_override=1600')
$project = $project.Replace('window_height_override=720','window_height_override=900')
[IO.File]::WriteAllText("$stage\project.godot",$project,$utf8)
Copy-Item -LiteralPath "$root\export_presets.cfg" -Destination $stage
Get-ChildItem -LiteralPath "$root\benchmark" -File | Where-Object { $_.Extension -in '.gd','.gdshader','.glb','.png','.tscn','.uid','.import' } |
    Copy-Item -Destination "$stage\benchmark"
foreach ($id in 'Reaver','Flayed','Hierophant','Kiln') {
    $texture = switch ($id) {
        'Hierophant' { '_Vellum.png' }
        'Kiln'       { '_Gouache.png' }
        default      { '_Harness.png' }
    }
    foreach ($suffix in '.glb','.glb.import',$texture,"$texture.import") {
        Copy-Item -LiteralPath "$root\models\$id$suffix" -Destination "$stage\models"
    }
}
Invoke-DemoGodot '--import' 'standalone-import.log'
Invoke-DemoGodot '--export-pack "Windows Desktop" "../ArtBenchmark/ArtBenchmark.pck"' 'standalone-pack.log'
Copy-Item -LiteralPath $Godot -Destination "$bin\ArtBenchmark.exe"
Copy-Item -LiteralPath "$root\build\Godot-LICENSE.txt" -Destination $bin
Copy-Item -LiteralPath "$PSScriptRoot\ArtBenchmark.txt" -Destination "$bin\README.txt"
$archive = Join-Path $work 'ArtBenchmark-Windows.zip'
Compress-Archive -LiteralPath $bin -DestinationPath $archive -Force
Get-Item -LiteralPath $archive | Format-List FullName,Length