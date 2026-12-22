#Requires -Version 5.1
<#
.SYNOPSIS
    Checks every PowerShell script with PSScriptAnalyzer.

.DESCRIPTION
    Uses the pinned version from the PowerShell Gallery and installs it for the
    current user when it is missing. The scripts print for people, so
    PSAvoidUsingWriteHost is off.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$version = '1.25.0'

if (-not (Get-Module PSScriptAnalyzer -ListAvailable | Where-Object { $_.Version -eq $version })) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $null = Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force
    Install-Module PSScriptAnalyzer -RequiredVersion $version -Scope CurrentUser -Force
}
Import-Module PSScriptAnalyzer -RequiredVersion $version

$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).ProviderPath
$found = @(Get-ChildItem $root -Recurse -Include *.ps1, *.psm1 |
    Where-Object { $_.FullName -notlike "$root\out\*" } |
    ForEach-Object { Invoke-ScriptAnalyzer -Path $_.FullName -Severity Error, Warning -ExcludeRule PSAvoidUsingWriteHost })
if ($found.Count) {
    $found | ForEach-Object { Write-Host ('{0}:{1} {2}: {3}' -f $_.ScriptPath.Substring($root.Length + 1), $_.Line, $_.RuleName, $_.Message) }
    throw "$($found.Count) finding(s) in the PowerShell scripts."
}
Write-Host 'PASS: PSScriptAnalyzer' -ForegroundColor Green
