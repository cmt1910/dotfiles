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
        -AddToHistoryHandler {
            param([string]$line)
            return -not [string]::IsNullOrWhiteSpace($line)
        }

    Set-PSReadLineKeyHandler -Key '(', '[', '{' -BriefDescription 'AutoPairOpen' -ScriptBlock {
        param($key, $arg)
        $closeChar = switch ($key.KeyChar) {
            '(' { ')' }
            '[' { ']' }
            '{' { '}' }
        }
        $selectionStart = $null
        $selectionLength = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetSelectionState([ref]$selectionStart, [ref]$selectionLength)
        $line = $null
        $cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

        if ($selectionStart -ne -1) {
            $selected = $line.Substring($selectionStart, $selectionLength)
            [Microsoft.PowerShell.PSConsoleReadLine]::Replace($selectionStart, $selectionLength, "$($key.KeyChar)$selected$closeChar")
            [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($selectionStart + $selectionLength + 2)
        } else {
            [Microsoft.PowerShell.PSConsoleReadLine]::Insert("$($key.KeyChar)$closeChar")
            [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($cursor + 1)
        }
    }

    Set-PSReadLineKeyHandler -Key ')', ']', '}' -BriefDescription 'AutoPairClose' -ScriptBlock {
        param($key, $arg)
        $line = $null
        $cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

        if ($cursor -lt $line.Length -and $line[$cursor] -eq $key.KeyChar) {
            [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($cursor + 1)
        } else {
            [Microsoft.PowerShell.PSConsoleReadLine]::Insert("$($key.KeyChar)")
        }
    }

    Set-PSReadLineKeyHandler -Key '"', "'" -BriefDescription 'AutoPairQuote' -ScriptBlock {
        param($key, $arg)
        $quote = $key.KeyChar
        $selectionStart = $null
        $selectionLength = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetSelectionState([ref]$selectionStart, [ref]$selectionLength)
        $line = $null
        $cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

        if ($selectionStart -ne -1) {
            $selected = $line.Substring($selectionStart, $selectionLength)
            [Microsoft.PowerShell.PSConsoleReadLine]::Replace($selectionStart, $selectionLength, "$quote$selected$quote")
            [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($selectionStart + $selectionLength + 2)
            return
        }

        if ($cursor -lt $line.Length -and $line[$cursor] -eq $quote) {
            [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($cursor + 1)
            return
        }

        if ($cursor -gt 0 -and ($line[$cursor - 1] -match '[\w`\\]')) {
            [Microsoft.PowerShell.PSConsoleReadLine]::Insert("$quote")
            return
        }

        [Microsoft.PowerShell.PSConsoleReadLine]::Insert("$quote$quote")
        [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($cursor + 1)
    }

    Set-PSReadLineKeyHandler -Key Backspace -BriefDescription 'AutoPairBackspace' -ScriptBlock {
        param($key, $arg)
        $line = $null
        $cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)

        if ($cursor -gt 0 -and $cursor -lt $line.Length) {
            $pair = "$($line[$cursor - 1])$($line[$cursor])"
            if ($pair -in '()', '[]', '{}', '""', "''") {
                [Microsoft.PowerShell.PSConsoleReadLine]::Delete($cursor - 1, 2)
                return
            }
        }
        [Microsoft.PowerShell.PSConsoleReadLine]::BackwardDeleteChar($key, $arg)
    }

    if ((Get-Command fzf -ErrorAction SilentlyContinue) -and (Get-Module -ListAvailable -Name PSFzf)) {
        Import-Module PSFzf
        Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
        Set-PSReadLineKeyHandler -Key Tab -ScriptBlock { Invoke-FzfTabCompletion }
    } else {
        Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    }
}
