# Эмулятор прохождения: бот играет в настоящую игру много раз подряд и собирает статистику.
# Работает в копии проекта (%TEMP%\MushroomerSim) с отдельным сохранением — игру и твои сейвы не трогает.
#
#   .\simulate.ps1                                   # 8 партий сильным и 8 средним, до 15 минут игры
#   .\simulate.ps1 -Games 20 -Minutes 10 -Who medium
#   .\simulate.ps1 -Set 'house_every=30','wave=8'    # «а что если»: поменять параметры только для прогона
#
# Параметры для -Set: wave, growth, wave_max (ночная волна), house_every, house_limit (дома),
# mushroom_damage, first_house_day, first_house_health, lair_day, lair_health, start_day (история),
# difficulty_start, difficulty_step, wanderer_interval (сложность).
# Игроки для -Who: strong, medium, slider (сильный, который бьёт скелетов подкатом),
# monkey («обезьянка»: жмёт всё подряд и ищет баги).
#   .\simulate.ps1 -Who monkey -Games 20 -Minutes 10 # охота на баги
# Правила игры (rules.gd) проверяются всегда, нарушения — в конце отчёта.
# План: full — ломает дома и идёт к Королю, guard — только охраняет лавку.
param(
	[int]$Games = 8,
	[int]$FirstSeed = 1,   # с какого номера партии: новый номер — новые случайности
	[double]$Minutes = 15,
	[string[]]$Who = @('strong', 'medium'),
	[string]$Plan = 'full',
	[string[]]$Set = @(),
	[int]$Parallel = [Math]::Max(1, [int]([Environment]::ProcessorCount / 3)),
	[string]$Godot = "$env:USERPROFILE\OneDrive\Desktop\Godot_v4.8-stable_win64.exe"
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path $Godot)) { throw "Не нашёл Godot: $Godot. Укажи путь: -Godot 'C:\...\Godot.exe'" }
$project = (Resolve-Path "$PSScriptRoot\..\..").Path
$work = "$env:TEMP\MushroomerSim"
$copy = "$work\project"
$out = "$work\results\" + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss')
New-Item -ItemType Directory -Force $copy, $out | Out-Null

# Свежая копия проекта
robocopy $project $copy /MIR /XD "$project\.git" "$project\tools" "$project\.godot\editor" /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "Не удалось скопировать проект (robocopy $LASTEXITCODE)" }
$utf8 = New-Object Text.UTF8Encoding($false)
$settings = [IO.File]::ReadAllText("$copy\project.godot", $utf8)
$settings = [regex]::Replace($settings, 'config/name="[^"]*"', 'config/name="MushroomerSim"')
[IO.File]::WriteAllText("$copy\project.godot", $settings, $utf8)
Copy-Item "$PSScriptRoot\*.gd" $copy -Force
$scene = "[gd_scene load_steps=2 format=3]`n`n[ext_resource type=`"Script`" path=`"res://bot.gd`" id=`"1`"]`n`n[node name=`"Bot`" type=`"Node`"]`nscript = ExtResource(`"1`")`n"
[IO.File]::WriteAllText("$copy\bot.tscn", $scene, $utf8)

# Godot перечитывает проект: без этого копия не знает о новых скриптах с class_name
$import = Start-Process $Godot -ArgumentList "--headless --path `"$copy`" --import" -RedirectStandardOutput "$out\import.log" -RedirectStandardError "$out\import_errors.log" -PassThru -WindowStyle Hidden
if (-not $import.WaitForExit(180000)) { Stop-Process -Id $import.Id; throw "Godot не смог подготовить копию, смотри $out\import_errors.log" }

# Партии: каждая — отдельный процесс без окна
$queue = New-Object Collections.Queue
foreach ($n in $FirstSeed..($FirstSeed + $Games - 1)) { foreach ($w in $Who) { $queue.Enqueue(@($w, $n)) } }
$total = $queue.Count
$live = @{}
$appdata = $env:APPDATA
Write-Host "Партий: $total, одновременно: $Parallel. Результаты: $out"
try {
	while ($queue.Count -or $live.Count) {
		while ($queue.Count -and $live.Count -lt $Parallel) {
			$w, $n = $queue.Dequeue()
			$name = "${w}_$n"
			$env:APPDATA = "$out\save_$name"
			New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
			$list = @('--headless', '--fixed-fps', '60', '--path', "`"$copy`"", 'res://bot.tscn', '--',
				"profile=$w", "plan=$Plan", "seed=$n", "minutes=$($Minutes.ToString([Globalization.CultureInfo]::InvariantCulture))") + $Set
			$proc = Start-Process $Godot -ArgumentList $list -RedirectStandardOutput "$out\$name.txt" -RedirectStandardError "$out\$name.err" -PassThru -WindowStyle Hidden
			try { $proc.PriorityClass = 'BelowNormal' } catch {}
			$live[$name] = $proc
			$env:APPDATA = $appdata
		}
		Start-Sleep -Milliseconds 500
		foreach ($name in @($live.Keys)) {
			if ($live[$name].HasExited) { $live.Remove($name); continue }
			# Бот не запустился — партия не закончится никогда
			$problem = Get-Content "$out\$name.err" -TotalCount 20 -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -match "Parse Error|Failed to load script" }
			if ($problem) { Stop-Process -Id $live[$name].Id; $live.Remove($name) }
		}
		Write-Progress -Activity 'Боты играют' -Status "осталось $($queue.Count + $live.Count) из $total" -PercentComplete (100 * ($total - $queue.Count - $live.Count) / $total)
	}
} finally {
	$env:APPDATA = $appdata
	foreach ($proc in $live.Values) { if (-not $proc.HasExited) { Stop-Process -Id $proc.Id } }
}

# Отчёт
function Get-Median($values) {
	$sorted = @($values | Where-Object { $null -ne $_ } | Sort-Object)
	if ($sorted.Count) { [Math]::Round($sorted[[int][Math]::Floor(($sorted.Count - 1) / 2)], 1) } else { '-' }
}
$games_ = foreach ($file in Get-ChildItem "$out\*.txt") {
	$line = Get-Content $file.FullName -Encoding UTF8 | Where-Object { $_.StartsWith('RESULT ') }
	if ($line) { $line.Substring(7) | ConvertFrom-Json } else { Write-Warning "Нет результата: $($file.BaseName), смотри $($file.BaseName).err" }
}
foreach ($group in $games_ | Group-Object profile) {
	$list = $group.Group
	Write-Host "`n=== $($group.Name): партий $($list.Count) ==="
	$list | Group-Object result | Sort-Object Count -Descending | ForEach-Object {
		[pscustomobject]@{ 'Итог' = $_.Name; 'Партий' = $_.Count; 'Минута (медиана)' = Get-Median ($_.Group | ForEach-Object { $_.time / 60 }) }
	} | Format-Table -AutoSize | Out-String | Write-Host
	$list.nights | Where-Object { $_ } | Group-Object n | Sort-Object { [int]$_.Name } | ForEach-Object {
		$beaten = @($_.Group | Where-Object { $_.cleared })
		[pscustomobject]@{ 'Ночь' = $_.Name; 'Волна' = $_.Group[0].size; 'Начали' = $_.Count; 'Отбили' = $beaten.Count
			'Отбита за, с' = Get-Median $beaten.cleared; 'Максимум в кадре' = Get-Median $_.Group.peak; 'Урон лавке' = Get-Median $_.Group.shop_damage }
	} | Format-Table -AutoSize | Out-String | Write-Host
}
# Нарушенные правила и ошибки скриптов
$found = foreach ($game in $games_) {
	foreach ($rule in $game.broken.PSObject.Properties) {
		[pscustomobject]@{ 'Правило' = $rule.Name; 'Партия' = "$($game.profile)_$($game.seed)"; 'Раз' = $rule.Value.count; 'Секунда' = $rule.Value.at; 'Подробности' = $rule.Value.details; 'Перед этим' = $rule.Value.doing }
	}
}
$errors = foreach ($file in Get-ChildItem "$out\*.err") {
	$lines = @(Get-Content $file.FullName -Encoding UTF8)
	for ($i = 0; $i -lt $lines.Count; $i++) {
		# «resources still in use at exit» — музыка, игравшая в момент выхода: особенность Godot, не баг игры
		if ($lines[$i] -match '^(SCRIPT )?ERROR:' -and $lines[$i] -notmatch 'resources still in use at exit') { [pscustomobject]@{ Text = $lines[$i]; At = "$($lines[$i + 1])".Trim(); Game = $file.BaseName } }
	}
}
Write-Host "`n=== Проверка правил ==="
if (-not $found -and -not $errors) { Write-Host 'Нарушений и ошибок нет.' }
foreach ($group in $found | Group-Object 'Правило' | Sort-Object Count -Descending) {
	$first = $group.Group[0]
	Write-Host "`n[!] $($group.Name): партий $($group.Count), раз $(($group.Group | Measure-Object 'Раз' -Sum).Sum)"
	Write-Host "    например $($first.'Партия'), секунда $($first.'Секунда'): $($first.'Подробности')"
	if ($first.'Перед этим') { Write-Host "    перед этим: $($first.'Перед этим')" }
}
foreach ($group in $errors | Group-Object Text, At | Sort-Object Count -Descending | Select-Object -First 15) {
	Write-Host "`n[X] $($group.Group[0].Text)`n    $($group.Group[0].At), раз $($group.Count), например $($group.Group[0].Game)"
}
