<#
.SYNOPSIS
    Links personal agent skills from this repository into user-level skill directories.

.DESCRIPTION
    Resolves the repository's `skills/` directory relative to this script's location
    (so the repo can be cloned anywhere) and links it into `~/.agents/skills` using
    Windows Directory Junctions (no Administrator privileges or Developer Mode required).

    `~/.agents/skills` is natively discovered by:
      - Antigravity (local App/IDE/CLI and inside T3 Code)
      - VS Code (Copilot / Agent Chat)
      - Codex, GitHub Copilot, OpenCode, and other Agent Skills-compatible tools in T3 Code

.PARAMETER Mode
    Linking mode:
      - per-skill (default): Creates one junction per skill inside `~/.agents/skills/<name>`.
        Safe alongside third-party skills (e.g., `npx skills add ... -g`). Re-run after adding
        or removing skill folders.
      - directory: Links `~/.agents/skills` directly to `<repo>/skills`. New skills appear
        automatically after `git pull`, without re-running this script.

.PARAMETER IncludeClaude
    Also link skills into `~/.claude/skills` (for Claude Code).

.PARAMETER Uninstall
    Remove junctions in target directories that point back into this repository.

.PARAMETER DryRun
    Preview changes without modifying the filesystem.

.EXAMPLE
    .\install.ps1
    Links each skill under `.\skills\` into `~\.agents\skills\`.

.EXAMPLE
    .\install.ps1 -Mode directory -IncludeClaude
    Links `~\.agents\skills` and `~\.claude\skills` directly to `.\skills`.

.EXAMPLE
    .\install.ps1 -Uninstall
    Removes junctions created from this repository.
#>
[CmdletBinding()]
param(
    [ValidateSet('per-skill', 'directory')]
    [string]$Mode = 'per-skill',

    [switch]$IncludeClaude,

    [switch]$Uninstall,

    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Normalize-FullPath {
    param([Parameter(Mandatory = $true)][string]$Path)
    $cleaned = $Path -replace '^(\\\\\?\\|\\\?\?\\)', ''
    return [System.IO.Path]::GetFullPath($cleaned).TrimEnd('\', '/')
}

function Test-IsReparsePoint {
    param([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        return $false
    }
    $item = Get-Item -LiteralPath $Path -Force
    return (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0)
}

function Get-ReparseTarget {
    param([Parameter(Mandatory = $true)][string]$Path)
    $item = Get-Item -LiteralPath $Path -Force
    $rawTarget = @($item.Target | Where-Object { $_ }) | Select-Object -First 1
    if (-not $rawTarget) {
        return $null
    }
    return Normalize-FullPath -Path ([string]$rawTarget)
}

function Remove-JunctionSafe {
    param([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-IsReparsePoint -Path $Path)) {
        throw "Refusing to remove non-link path: $Path"
    }
    if ($DryRun) {
        Write-Host "  [dry-run] remove junction $Path" -ForegroundColor DarkGray
        return
    }
    # Directory::Delete removes only the junction reparse point, never the target contents.
    [System.IO.Directory]::Delete($Path)
}

function Ensure-Junction {
    param(
        [Parameter(Mandatory = $true)][string]$LinkPath,
        [Parameter(Mandatory = $true)][string]$TargetPath
    )

    $normalizedTarget = Normalize-FullPath -Path $TargetPath

    if (Test-Path -LiteralPath $LinkPath) {
        if (Test-IsReparsePoint -Path $LinkPath) {
            $existingTarget = Get-ReparseTarget -Path $LinkPath
            if ($existingTarget -and $existingTarget.Equals($normalizedTarget, [System.StringComparison]::OrdinalIgnoreCase)) {
                Write-Host "  [ok]      $LinkPath -> $normalizedTarget" -ForegroundColor Green
                return
            }

            Write-Host "  [update]  $LinkPath -> $normalizedTarget (was: $existingTarget)" -ForegroundColor Yellow
            Remove-JunctionSafe -Path $LinkPath
        }
        else {
            Write-Warning "Skipping '$LinkPath': a real directory or file already exists there. Move or remove it manually if you want this script to manage it."
            return
        }
    }
    else {
        Write-Host "  [link]    $LinkPath -> $normalizedTarget" -ForegroundColor Cyan
    }

    if (-not $DryRun) {
        $parent = Split-Path -Parent $LinkPath
        if ($parent -and -not (Test-Path -LiteralPath $parent)) {
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
        }
        New-Item -ItemType Junction -Path $LinkPath -Target $normalizedTarget | Out-Null
    }
}

$RepoRoot = Normalize-FullPath -Path $PSScriptRoot
$SkillsSource = Normalize-FullPath -Path (Join-Path $RepoRoot 'skills')
$UserHome = if ($HOME) { $HOME } else { [Environment]::GetFolderPath('UserProfile') }

if (-not (Test-Path -LiteralPath $SkillsSource -PathType Container)) {
    throw "Skills source directory not found: $SkillsSource"
}

$TargetRoots = @((Join-Path (Join-Path $UserHome '.agents') 'skills'))
if ($IncludeClaude) {
    $TargetRoots += (Join-Path (Join-Path $UserHome '.claude') 'skills')
}

$SkillDirs = @(
    Get-ChildItem -LiteralPath $SkillsSource -Directory |
    Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md') -PathType Leaf } |
    Sort-Object Name
)

Write-Host "Repository : $RepoRoot"
Write-Host "Skills dir : $SkillsSource ($($SkillDirs.Count) skill(s) found)"
Write-Host "Action     : $(if ($Uninstall) { 'uninstall' } else { "install ($Mode mode)" })"
if ($DryRun) {
    Write-Host "Dry run    : enabled (no changes will be made)" -ForegroundColor DarkGray
}
Write-Host ""

foreach ($targetRoot in $TargetRoots) {
    Write-Host "Target: $targetRoot" -ForegroundColor White

    if ($Uninstall) {
        if (-not (Test-Path -LiteralPath $targetRoot)) {
            Write-Host "  [skip]    not present" -ForegroundColor DarkGray
            continue
        }

        if (Test-IsReparsePoint -Path $targetRoot) {
            $dest = Get-ReparseTarget -Path $targetRoot
            if ($dest -and $dest.Equals($SkillsSource, [System.StringComparison]::OrdinalIgnoreCase)) {
                Write-Host "  [remove]  $targetRoot" -ForegroundColor Yellow
                Remove-JunctionSafe -Path $targetRoot
            }
            else {
                Write-Host "  [skip]    points elsewhere ($dest)" -ForegroundColor DarkGray
            }
            continue
        }

        $removedAny = $false
        $prefix = $SkillsSource + '\'
        foreach ($entry in @(Get-ChildItem -LiteralPath $targetRoot -Force)) {
            if (Test-IsReparsePoint -Path $entry.FullName) {
                $dest = Get-ReparseTarget -Path $entry.FullName
                if ($dest -and $dest.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) {
                    Write-Host "  [remove]  $($entry.FullName)" -ForegroundColor Yellow
                    Remove-JunctionSafe -Path $entry.FullName
                    $removedAny = $true
                }
            }
        }
        if (-not $removedAny) {
            Write-Host "  [skip]    no links pointing into this repo" -ForegroundColor DarkGray
        }
        continue
    }

    if ($Mode -eq 'directory') {
        Ensure-Junction -LinkPath $targetRoot -TargetPath $SkillsSource
        continue
    }

    # per-skill mode
    if (Test-IsReparsePoint -Path $targetRoot) {
        $existingRootTarget = Get-ReparseTarget -Path $targetRoot
        if ($existingRootTarget -and $existingRootTarget.Equals($SkillsSource, [System.StringComparison]::OrdinalIgnoreCase)) {
            Write-Host "  [switch]  replacing directory junction at $targetRoot with per-skill junctions" -ForegroundColor Yellow
            Remove-JunctionSafe -Path $targetRoot
        }
        else {
            Write-Warning "Skipping '$targetRoot': it is a link pointing elsewhere ($existingRootTarget)."
            continue
        }
    }

    if (-not (Test-Path -LiteralPath $targetRoot)) {
        if ($DryRun) {
            Write-Host "  [dry-run] create directory $targetRoot" -ForegroundColor DarkGray
        }
        else {
            New-Item -ItemType Directory -Path $targetRoot -Force | Out-Null
        }
    }

    $activeSkillNames = @{}
    foreach ($skill in $SkillDirs) {
        $activeSkillNames[$skill.Name.ToLowerInvariant()] = $true
        $linkPath = Join-Path $targetRoot $skill.Name
        Ensure-Junction -LinkPath $linkPath -TargetPath $skill.FullName
    }

    # Prune stale junctions inside $targetRoot that point into this repo's skills directory
    if (Test-Path -LiteralPath $targetRoot) {
        $prefix = $SkillsSource + '\'
        foreach ($entry in @(Get-ChildItem -LiteralPath $targetRoot -Force)) {
            if (Test-IsReparsePoint -Path $entry.FullName) {
                $dest = Get-ReparseTarget -Path $entry.FullName
                if ($dest -and $dest.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) {
                    if (-not $activeSkillNames.ContainsKey($entry.Name.ToLowerInvariant()) -or -not (Test-Path -LiteralPath $dest)) {
                        Write-Host "  [prune]   $($entry.FullName) (removed from repo)" -ForegroundColor Yellow
                        Remove-JunctionSafe -Path $entry.FullName
                    }
                }
            }
        }
    }
}

Write-Host ""
Write-Host "Done." -ForegroundColor Green
