# Перерисовывает части героя. ПКМ → "Выполнить с помощью PowerShell"
Add-Type -TypeDefinition ([IO.File]::ReadAllText("$PSScriptRoot\hero_generator.cs")) -ReferencedAssemblies System.Drawing -ErrorAction Stop
[HeroGenerator]::Run([IO.Path]::GetFullPath("$PSScriptRoot\..\..\Assets\Player\HeroNew"))