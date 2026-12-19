# Перерисовывает части гриба. ПКМ → "Выполнить с помощью PowerShell"
Add-Type -TypeDefinition ([IO.File]::ReadAllText("$PSScriptRoot\mushroom_generator.cs")) -ReferencedAssemblies System.Drawing -ErrorAction Stop
[MushroomGenerator]::Run([IO.Path]::GetFullPath("$PSScriptRoot\..\..\Assets\Enemy\MushroomNew"))