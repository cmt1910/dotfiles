$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
[Console]::InputEncoding = $utf8NoBom
[Console]::OutputEncoding = $utf8NoBom
$OutputEncoding = $utf8NoBom

$pubCacheBin = if ($env:PUB_CACHE) {
    Join-Path $env:PUB_CACHE 'bin'
} elseif ($env:LOCALAPPDATA) {
    Join-Path $env:LOCALAPPDATA 'Pub\Cache\bin'
}
if ($pubCacheBin -and (Test-Path $pubCacheBin) -and -not ($env:PATH -split [System.IO.Path]::PathSeparator -contains $pubCacheBin)) {
    $env:PATH = "$env:PATH$([System.IO.Path]::PathSeparator)$pubCacheBin"
}

if (Get-Command mise -ErrorAction SilentlyContinue) {
    mise activate pwsh | Out-String | Invoke-Expression
}

if (Get-Command carapace -ErrorAction SilentlyContinue) {
    $env:CARAPACE_BRIDGES = 'zsh,fish,bash,inshellisense'
    carapace _carapace powershell | Out-String | Invoke-Expression
}

if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    $ompConfig = Join-Path $HOME '.config\oh-my-posh\p10k-classic.omp.json'
    if (Test-Path $ompConfig) {
        oh-my-posh init pwsh --config $ompConfig | Invoke-Expression
    } else {
        oh-my-posh init pwsh | Invoke-Expression
    }
}

if (Get-Module PSReadLine) {
    # EditMode変更でキーハンドラがリセットされるため最初に設定する
    Set-PSReadLineOption `
        -EditMode Emacs `
        -BellStyle None `
        -MaximumHistoryCount 10000 `
        -HistoryNoDuplicates `
        -HistorySaveStyle SaveIncrementally `
        -PredictionSource HistoryAndPlugin `
        -PredictionViewStyle InlineView `
        -Colors @{ Selection = "`e[7m" } `
        -AddToHistoryHandler {
            param([string]$line)
            return -not [string]::IsNullOrWhiteSpace($line)
        }

    $profileDir = Split-Path -Parent ((Get-Item -LiteralPath $PSCommandPath).ResolvedTarget ?? $PSCommandPath)
    $autoPairScript = Join-Path $profileDir 'AutoPair.ps1'
    if (Test-Path $autoPairScript) {
        . $autoPairScript
    }

    if ((Get-Command fzf -ErrorAction SilentlyContinue) -and (Get-Module -ListAvailable -Name PSFzf)) {
        if ($env:FZF_DEFAULT_OPTS -notmatch '(^|\s)--ansi(\s|$)') {
            $env:FZF_DEFAULT_OPTS = (@($env:FZF_DEFAULT_OPTS, '--ansi') -join ' ').Trim()
        }
        Import-Module PSFzf
        Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
        Set-PSReadLineKeyHandler -Key Tab -ScriptBlock { Invoke-FzfTabCompletion }
    } else {
        Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    }
}
