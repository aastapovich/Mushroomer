# Перерисовывает лавку в Assets/World/Shop. ПКМ → "Выполнить с помощью PowerShell"
Add-Type -TypeDefinition ([IO.File]::ReadAllText("$PSScriptRoot\shop_generator.cs")) -ReferencedAssemblies System.Drawing -ErrorAction Stop
[ShopGenerator]::Run([IO.Path]::GetFullPath("$PSScriptRoot\..\..\Assets\World\Shop"))