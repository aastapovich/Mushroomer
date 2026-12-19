# Создаёт пробные звуки в папке trial рядом. В игру они пока не попадают.
$ErrorActionPreference = 'Stop'
$out = Join-Path $PSScriptRoot 'trial'
New-Item -ItemType Directory -Force $out | Out-Null
Add-Type -TypeDefinition ([IO.File]::ReadAllText("$PSScriptRoot\sound_generator.cs", [Text.Encoding]::UTF8))
[SoundGenerator]::Generate($out)
