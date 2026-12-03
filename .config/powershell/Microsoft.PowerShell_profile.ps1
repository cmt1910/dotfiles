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

$useFzfTabCompletion = $false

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

    if ((Get-Command fzf -ErrorAction SilentlyContinue) -and (Import-Module PSFzf -PassThru -ErrorAction SilentlyContinue)) {
        if ($env:FZF_DEFAULT_OPTS -notmatch '(^|\s)--ansi(\s|$)') {
            $env:FZF_DEFAULT_OPTS = (@($env:FZF_DEFAULT_OPTS, '--ansi') -join ' ').Trim()
        }
        Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
        Set-PSReadLineKeyHandler -Key Tab -ScriptBlock {
            $global:_fzfUseCachedPrompt = $true
            try {
                Invoke-FzfTabCompletion
            } finally {
                $global:_fzfUseCachedPrompt = $false
            }
        }
        $useFzfTabCompletion = $true
    } else {
        Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    }
}

if (Get-Command carapace -ErrorAction SilentlyContinue) {
    $env:CARAPACE_BRIDGES = 'zsh,fish,bash,inshellisense'
    $carapaceInit = carapace _carapace | Out-String
    if ($useFzfTabCompletion) {
        $carapaceInit = $carapaceInit.Replace(
            '[CompletionResult]::new($_.CompletionText,',
            '[CompletionResult]::new("$($_.CompletionText)".TrimEnd('' ''),'
        )
    }
    $carapaceInit | Invoke-Expression
}

if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    $ompConfig = Join-Path $HOME '.config\oh-my-posh\p10k-classic.omp.json'
    if (Test-Path $ompConfig) {
        oh-my-posh init pwsh --config $ompConfig | Invoke-Expression
    } else {
        oh-my-posh init pwsh | Invoke-Expression
    }
}

if (Get-Command mise -ErrorAction SilentlyContinue) {
    (&mise activate pwsh) | Out-String | Invoke-Expression
}

if ($useFzfTabCompletion -and -not (Test-Path variable:global:__fzf_previous_prompt_function)) {
    $global:_fzfUseCachedPrompt = $false
    $global:_fzfCachedPrompt = $null
    $global:__fzf_previous_prompt_function = $function:prompt
    function global:prompt {
        $previousSucceeded = $?
        if ($global:_fzfUseCachedPrompt -and $null -ne $global:_fzfCachedPrompt) {
            return $global:_fzfCachedPrompt
        }
        if (-not $previousSucceeded) { Write-Error '' -ErrorAction Ignore }
        $rendered = & $global:__fzf_previous_prompt_function
        $global:_fzfCachedPrompt = $rendered
        return $rendered
    }
}
