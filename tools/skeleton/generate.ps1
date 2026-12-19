# Перерисовывает части скелета и Короля. ПКМ → "Выполнить с помощью PowerShell"
Add-Type -TypeDefinition ([IO.File]::ReadAllText("$PSScriptRoot\skeleton_generator.cs")) -ReferencedAssemblies System.Drawing -ErrorAction Stop
[SkeletonGenerator]::Run([IO.Path]::GetFullPath("$PSScriptRoot\..\..\Assets\Enemy\SkeletonNew"))