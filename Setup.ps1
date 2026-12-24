[CmdletBinding()]
param(
    [ValidateSet('Install', 'Uninstall')]
    [string]$Action,
    [string]$GameDir
)

$ErrorActionPreference = 'Stop'
$payload = $PSScriptRoot
$fileNames = @('ShellCountHUD.gd', 'ShellCountGuest.gd', 'language.txt')
$utf8 = [Text.UTF8Encoding]::new($false, $true)
$chinese = $false

function Get-Message([string]$English, [string]$ChineseText) {
    if ($chinese) { return $ChineseText }
    return $English
}

function Find-GameFolder([string]$Folder) {
    if ([string]::IsNullOrWhiteSpace($Folder)) { return }
    $Folder = $Folder.Trim().Trim('"')
    if ([IO.Path]::GetFileName($Folder) -eq 'Buckshot Roulette.exe') {
        $Folder = Split-Path -LiteralPath $Folder
    }
    foreach ($path in @($Folder, (Join-Path $Folder 'Buckshot Roulette_windows'))) {
        if (Test-Path -LiteralPath (Join-Path $path 'Buckshot Roulette.exe') -PathType Leaf) {
            return (Get-Item -LiteralPath $path).FullName
        }
    }
}

function Find-SteamGame {
    $steamPaths = @(
        (Get-ItemProperty -LiteralPath 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
        (Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' -ErrorAction SilentlyContinue).InstallPath
        (Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Valve\Steam' -ErrorAction SilentlyContinue).InstallPath
        (Join-Path ${env:ProgramFiles(x86)} 'Steam')
    )
    foreach ($steam in ($steamPaths | Where-Object { $_ } | Select-Object -Unique)) {
        $libraries = @($steam)
        $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
        if ([IO.File]::Exists($vdf)) {
            foreach ($line in [IO.File]::ReadLines($vdf)) {
                if ($line -match '^\s*"path"\s+"([^"]+)"') {
                    $libraries += $Matches[1].Replace('\\', '\')
                }
            }
        }
        foreach ($library in $libraries) {
            $apps = Join-Path $library 'steamapps'
            $manifest = Join-Path $apps 'appmanifest_2835570.acf'
            if (-not [IO.File]::Exists($manifest)) { continue }
            if ([IO.File]::ReadAllText($manifest) -match '"installdir"\s+"([^"]+)"') {
                $folder = Find-GameFolder (Join-Path $apps ('common\' + $Matches[1]))
                if ($folder) { return $folder }
            }
        }
    }
}

function Edit-Autoload([string]$Text, [string]$ScriptPath) {
    $newline = [Environment]::NewLine
    if ($Text.Contains("`n") -and -not $Text.Contains("`r`n")) { $newline = "`n" }
    $entry = 'ShellCountHUD="*' + $ScriptPath.Replace('\', '/') + '"'
    $section = [regex]'(?im)^[ \t]*\[autoload\][ \t]*(?:[;#][^\r\n]*)?(?:\r?\n|\z)'
    $key = [regex]'(?im)^[ \t]*ShellCountHUD[ \t]*=[^\r\n]*(?:\r?\n|\z)'
    $matchesFound = $key.Matches($Text)
    if ($matchesFound.Count -gt 1 -or $section.Matches($Text).Count -gt 1) {
        throw (Get-Message 'Duplicate autoload settings in override.cfg.' 'override.cfg 中有重复的自动加载配置。')
    }
    if ($matchesFound.Count -eq 1) {
        $line = $matchesFound[0]
        $prefix = $Text.Substring(0, $line.Index)
        $sections = [regex]::Matches($prefix, '(?m)^[ \t]*\[([^\]]+)\]')
        if (-not $sections.Count -or $sections[$sections.Count - 1].Groups[1].Value -ne 'autoload' -or
            $line.Value -notmatch '=[ \t]*"\*?[^"]*[/\\]ShellCount[/\\]ShellCountHUD\.gd"') {
            throw (Get-Message 'The existing ShellCountHUD setting belongs to another script.' '已有的 ShellCountHUD 配置指向其他脚本。')
        }
        $suffix = $Text.Substring($line.Index + $line.Length)
        if ($Action -eq 'Install') {
            if ($line.Value.EndsWith("`n")) { $entry += $newline }
            return $prefix + $entry + $suffix
        }
        $result = $prefix + $suffix
        if ($result.Trim() -eq '[autoload]') { return '' }
        return $result
    }
    if ($Action -eq 'Uninstall') { return $Text }
    $header = $section.Match($Text)
    if (-not $header.Success) {
        if ($Text -and -not $Text.EndsWith("`n")) { $Text += $newline }
        return $Text + '[autoload]' + $newline + $entry + $newline
    }
    $insert = $header.Index + $header.Length
    if (-not $header.Value.EndsWith("`n")) { $entry = $newline + $entry }
    return $Text.Insert($insert, $entry + $newline)
}

function Set-ModFile([string]$Path, [byte[]]$Bytes) {
    if ($null -eq $Bytes) {
        [IO.File]::Delete($Path)
        return
    }
    $temporary = $Path + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'
    try {
        [IO.File]::WriteAllBytes($temporary, $Bytes)
        if ([IO.File]::Exists($Path)) {
            $backup = $temporary + '.bak'
            [IO.File]::Replace($temporary, $Path, $backup)
            try { [IO.File]::Delete($backup) } catch { Write-Warning $_.Exception.Message }
        } else {
            [IO.File]::Move($temporary, $Path)
        }
    } finally {
        if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) }
    }
}

function Update-ShellCount([string]$Folder) {
    $target = Join-Path $Folder 'ShellCount'
    $cfg = Join-Path $Folder 'override.cfg'
    if ($target -eq $payload) {
        throw (Get-Message 'Extract the ZIP outside the game folder first.' '请先将压缩包解压到游戏目录以外的位置。')
    }
    $exePath = Join-Path $Folder 'Buckshot Roulette.exe'
    if (Get-Process -Name 'Buckshot Roulette' -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exePath }) {
        throw (Get-Message 'Close Buckshot Roulette and try again.' '请先退出《恶魔轮盘》，再重试。')
    }
    $original = @{}
    $changes = [ordered]@{}
    foreach ($path in @($target, $cfg) + @($fileNames | ForEach-Object { Join-Path $target $_ })) {
        if (Test-Path -LiteralPath $path) {
            $item = Get-Item -LiteralPath $path -Force
            if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item.PSIsContainer -ne ($path -eq $target)) {
                throw (Get-Message "Unexpected file or link at $path" "遇到非预期的文件或链接 $path")
            }
            if (-not $item.PSIsContainer) { $original[$path] = [IO.File]::ReadAllBytes($path) }
        }
    }
    foreach ($name in $fileNames) {
        $path = Join-Path $target $name
        if ($Action -eq 'Install') {
            $changes[$path] = [IO.File]::ReadAllBytes((Join-Path $payload $name))
        } elseif ($original.ContainsKey($path)) {
            $changes[$path] = $null
        }
    }
    $text = ''
    if ($original.ContainsKey($cfg)) { $text = $utf8.GetString($original[$cfg]) }
    $bom = ''
    if ($text.StartsWith([string][char]0xFEFF, [StringComparison]::Ordinal)) {
        $bom = [string][char]0xFEFF
        $text = $text.Substring(1)
    }
    $updated = Edit-Autoload $text (Join-Path $target 'ShellCountHUD.gd')
    if ($updated -cne $text) {
        $changes[$cfg] = $null
        if ($updated) { $changes[$cfg] = $utf8.GetBytes($bom + $updated) }
    }
    $created = -not [IO.Directory]::Exists($target)
    $completed = [Collections.Generic.Stack[string]]::new()
    try {
        if ($Action -eq 'Install' -and $created) { [void][IO.Directory]::CreateDirectory($target) }
        foreach ($path in $changes.Keys) {
            Set-ModFile $path $changes[$path]
            $completed.Push($path)
        }
    } catch {
        $failure = $_
        foreach ($path in $completed) {
            try { Set-ModFile $path $original[$path] } catch { Write-Warning $_.Exception.Message }
        }
        throw $failure
    } finally {
        if (($created -or $Action -eq 'Uninstall') -and [IO.Directory]::Exists($target) -and
            [IO.Directory]::GetFileSystemEntries($target).Length -eq 0) {
            [IO.Directory]::Delete($target)
        }
    }
}

try {
    $language = [IO.File]::ReadAllText((Join-Path $payload 'language.txt')).Trim()
    if ($language -notin @('en', 'zh-CN')) { throw 'Check language.txt (en / zh-CN).' }
    $chinese = $language -eq 'zh-CN'
    Write-Host (Get-Message 'Buckshot Roulette | Shell Count' '恶魔轮盘 | 弹药计数')
    $interactive = -not $Action
    if ($interactive) {
        Write-Host (Get-Message '1  Install or update     2  Uninstall' '1  安装或更新     2  卸载')
        $choice = Read-Host (Get-Message 'Choose 1 or 2, or press Enter to cancel' '输入 1 或 2，直接回车取消')
        if ($choice -eq '1') { $Action = 'Install' }
        elseif ($choice -eq '2') { $Action = 'Uninstall' }
        else { exit 0 }
    }
    if (-not $GameDir) { $GameDir = Find-SteamGame }
    if ($interactive) {
        if ($GameDir) { Write-Host $GameDir }
        $prompt = Get-Message 'Paste the game folder path, or press Enter to use the path above' '粘贴游戏目录路径，或直接回车使用上面的目录'
        if (-not $GameDir) { $prompt = Get-Message 'Paste the folder containing Buckshot Roulette.exe' '请粘贴 Buckshot Roulette.exe 所在目录的路径' }
        $manual = Read-Host $prompt
        if ($manual) { $GameDir = $manual }
    }
    $game = Find-GameFolder $GameDir
    if (-not $game) { throw (Get-Message 'Could not find Buckshot Roulette.exe. Check the game folder.' '找不到 Buckshot Roulette.exe，请检查游戏目录。') }
    Update-ShellCount $game
    if ($Action -eq 'Install') {
        Write-Host (Get-Message 'Installed. Start the game through Steam.' '安装完成，请从 Steam 启动游戏。')
    } else {
        Write-Host (Get-Message 'Shell Count removed.' '已卸载弹药计数。')
    }
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
