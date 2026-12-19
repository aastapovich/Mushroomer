# Перерисовывает монету, кристалл и сердечки. ПКМ → "Выполнить с помощью PowerShell"
Add-Type -TypeDefinition ([IO.File]::ReadAllText("$PSScriptRoot\collect_generator.cs")) -ReferencedAssemblies System.Drawing -ErrorAction Stop
[CollectGenerator]::Run([IO.Path]::GetFullPath("$PSScriptRoot\..\..\Assets\World\CollectNew"))