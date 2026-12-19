# Перерисовывает лес в Assets/World/Forest. ПКМ → "Выполнить с помощью PowerShell"
Add-Type -TypeDefinition ([IO.File]::ReadAllText("$PSScriptRoot\forest_generator.cs")) -ReferencedAssemblies System.Drawing -ErrorAction Stop
[ForestGenerator]::Run([IO.Path]::GetFullPath("$PSScriptRoot\..\..\Assets\World\Forest"))