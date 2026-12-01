# dotfiles

## OS

- [x] macOS
- [x] Windows

## Requirements

### macOS

- [Homebrew](https://brew.sh/)
- [jdx/mise](https://github.com/jdx/mise)

### Windows

- [winget](https://learn.microsoft.com/windows/package-manager/winget/)
- [jdx/mise](https://github.com/jdx/mise)
- [PowerShell 7](https://github.com/PowerShell/PowerShell)
- 開発者モードの有効化

## Usage

```bash
# bootstrap
$ mise bootstrap --from https://github.com/cmt1910/dotfiles.git --from-dir ~/dotfiles --config-dir .config/mise

# apply dotfiles only
$ mise dot apply
```
