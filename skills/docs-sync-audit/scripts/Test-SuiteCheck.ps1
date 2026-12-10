<#
.SYNOPSIS
  Self-test for Test-DocsLinks.ps1 -CheckSuite. Builds a throw-away cookbook in the temp folder and
  checks each finding kind. Exit code 0 = all pass, 1 = a case failed.
.EXAMPLE
  pwsh -NoProfile -File .\Test-SuiteCheck.ps1
#>
$ErrorActionPreference = 'Stop'
$script = Join-Path $PSScriptRoot 'Test-DocsLinks.ps1'
$root = Join-Path ([System.IO.Path]::GetTempPath()) ("suite-check-" + [guid]::NewGuid())
$fails = 0

function New-Skill([string]$Name, [string]$Stage, [string]$Requires = '', [string]$Compat = '', [string]$Body = 'body') {
    $dir = Join-Path $root "skills/$Name"
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $lines = @('---', "name: $Name", 'description: test skill')
    if ($Compat) { $lines += "compatibility: $Compat" }
    $lines += 'metadata:', '  suite: ai-sdlc'
    if ($Stage) { $lines += "  sdlc-stage: $Stage" }
    if ($Requires) { $lines += "  requires-skills: $Requires" }
    $lines += '---', '', $Body
    Set-Content -LiteralPath (Join-Path $dir 'SKILL.md') -Value $lines
}
function Set-Manifest([string[]]$Names) {
    Set-Content -LiteralPath (Join-Path $root 'tau-shell.yaml') -Value (@('version: 1', 'skills:') + ($Names | ForEach-Object { "  - $_" }) + @('presets: []'))
}
function Expect([string]$Label, [string]$Pattern, [bool]$Present) {
    $out = & pwsh -NoProfile -File $script -Root $root -CheckSuite 2>&1 | Out-String
    $hit = $out -match $Pattern
    if ($hit -eq $Present) { Write-Output "PASS  $Label" } else { $script:fails++; Write-Output "FAIL  $Label"; Write-Output $out }
}

try {
    New-Skill 'plan-x' 'plan'
    New-Skill 'pr-y' 'ship' -Requires 'plan-x' -Compat 'Requires git and GitHub (gh CLI).' -Body 'Run gh pr create.'
    Set-Manifest @('plan-x', 'pr-y')
    Expect 'a clean suite has no findings' '0 findings' $true

    Set-Manifest @('pr-y', 'plan-x')
    Expect 'stage order is checked' 'suite-order' $true

    Set-Manifest @('plan-x')
    Expect 'an unlisted skill is found' "Skill 'pr-y' is not listed" $true

    Set-Manifest @('plan-x', 'pr-y', 'gone')
    Expect 'a listed skill with no folder is found' "Listed skill 'gone'" $true

    Set-Manifest @('plan-x', 'pr-y')
    New-Skill 'pr-y' 'ship' -Requires 'plan-x, missing-one' -Compat 'Requires git and GitHub (gh CLI).' -Body 'Run gh pr create.'
    Expect 'a missing required skill is found' "Required skill 'missing-one'" $true

    New-Skill 'pr-y' 'ship' -Requires 'plan-x' -Compat 'Requires git.' -Body 'Run gh pr create.'
    Expect 'gh use without GitHub compatibility is found' 'suite-compatibility' $true

    New-Skill 'pr-y' 'ship' -Requires 'plan-x' -Compat 'Requires git and GitHub (gh CLI).' -Body 'Run gh pr create.'
    New-Skill 'plan-x' 'plan' -Body 'No GitHub calls here.'
    Expect 'a skill without gh calls needs no GitHub line' 'suite-compatibility' $false

    New-Skill 'pr-y' 'shipping' -Requires 'plan-x' -Compat 'Requires git and GitHub (gh CLI).' -Body 'Run gh pr create.'
    Expect 'an unknown stage is found' 'sdlc-stage must be one of' $true
} finally {
    Remove-Item -Recurse -Force -LiteralPath $root -ErrorAction SilentlyContinue
}
if ($fails) { Write-Output "-- $fails failed"; exit 1 }
Write-Output '-- all passed'
exit 0
