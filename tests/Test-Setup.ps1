#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Installs, upgrades and removes the layout with the setup program, the way
    winget runs it.

.DESCRIPTION
    Changes the computer it runs on, so use a test machine or CI. The layout
    must not be installed yet.

      1. A setup that cannot do its work must fail and leave nothing behind.
         An AllSigned execution policy, which overrides -ExecutionPolicy
         Bypass, blocks Install.ps1.
      2. A silent installation registers the layout, adds it to the input
         methods, installs working DLLs (Test-Layout.ps1 -Mode Installed) and
         adds one entry to the list of installed apps.
      3. A second installation replaces the DLLs, also one that is loaded, and
         keeps the same layout identifier.
      4. An uninstallation that cannot do its work must fail and stay in the
         list of installed apps.
      5. A silent uninstallation removes all of it. A DLL that is loaded gets
         another name and is deleted at the next restart.
#>
[CmdletBinding()]
param([string]$Setup, [string]$Package)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

if (-not $Setup) {
    $found = @(Get-ChildItem (Join-Path $PSScriptRoot '..\out\*-setup.exe'))
    if ($found.Count -ne 1) { throw "Expected one out\*-setup.exe, found $($found.Count). Run build.ps1 -Clean -Installer." }
    $Setup = $found[0].FullName
}
if (-not $Package) { $Package = Join-Path $PSScriptRoot '..\out\package' }
Import-Module (Join-Path $PSScriptRoot '..\tools\Msvc.psm1') -Force   # Get-HostArch
$LayoutFile = 'kbdrumph.dll'
$AppName = 'Russian - QWERTY (Mac) keyboard layout'
$Silent = '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-'
$Log = Join-Path ([IO.Path]::GetTempPath()) 'kbdrumph-setup-test.log'

function Get-Klid {
    @(Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Keyboard Layouts' |
        Where-Object { $_.GetValue('Layout File') -ieq $LayoutFile } | ForEach-Object { $_.PSChildName })
}

function Get-AppEntry {
    @(foreach ($root in 'HKLM:\SOFTWARE', 'HKLM:\SOFTWARE\WOW6432Node') {
        $path = "$root\Microsoft\Windows\CurrentVersion\Uninstall"
        if (Test-Path $path) { Get-ChildItem $path | Where-Object { $_.GetValue('DisplayName') -eq $AppName } }
    })
}

function Get-InputTip([string]$Klid) {
    @(foreach ($lang in Get-WinUserLanguageList) { $lang.InputMethodTips | Where-Object { $_ -like "*:$Klid" } })
}

function Get-LayoutDll {
    @('System32', 'SysWOW64' | ForEach-Object { Join-Path $env:windir "$_\$LayoutFile" } | Where-Object { Test-Path -LiteralPath $_ })
}

function Get-DllSource {
    # Where each installed DLL comes from.
    $arch = Get-HostArch
    $source = @{ (Join-Path $env:windir "System32\$LayoutFile") = Join-Path $Package "$arch\$LayoutFile" }
    if ($arch -ne 'x86') { $source[(Join-Path $env:windir "SysWOW64\$LayoutFile")] = Join-Path $Package "wow64\$LayoutFile" }
    $source
}

function Get-PendingDelete {
    # Layout DLLs that Windows deletes at the next restart.
    $pending = (Get-Item 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager').GetValue('PendingFileRenameOperations')
    @($pending | Where-Object { $_ -like "*\$LayoutFile*" })
}

Add-Type -Namespace KbdSetupTest -Name Native -MemberDefinition @'
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] public static extern IntPtr LoadLibraryEx(string file, IntPtr reserved, uint flags);
[DllImport("kernel32.dll", SetLastError = true)] public static extern bool FreeLibrary(IntPtr module);
'@
function Open-LayoutDll {
    # Keeps the DLL loaded, as a running application does.
    $module = [KbdSetupTest.Native]::LoadLibraryEx((Join-Path $env:windir "System32\$LayoutFile"), [IntPtr]::Zero, 1) # DONT_RESOLVE_DLL_REFERENCES
    if ($module -eq [IntPtr]::Zero) { throw 'The installed layout DLL could not be loaded.' }
    $module
}

function Assert([bool]$Condition, [string]$Message) {
    if (-not $Condition) {
        if (Test-Path -LiteralPath $Log) { Get-Content -LiteralPath $Log | Write-Host }
        throw "FAIL: $Message"
    }
    Write-Host "ok    $Message"
}

function Invoke-Setup {
    (Start-Process -FilePath $Setup -ArgumentList ($Silent + "/LOG=`"$Log`"") -Wait -PassThru).ExitCode
}

function Invoke-Uninstaller {
    (Start-Process -FilePath $uninstaller -ArgumentList ($Silent + "/LOG=`"$Log`"") -Wait -PassThru).ExitCode
}

function Invoke-Blocked([scriptblock]$Action) {
    $policy = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell'
    if (Test-Path $policy) { throw "$policy exists; the test would overwrite this computer's PowerShell policy." }
    $null = New-Item -Path $policy -Force
    try {
        Set-ItemProperty -Path $policy -Name EnableScripts -Value 1 -Type DWord
        Set-ItemProperty -Path $policy -Name ExecutionPolicy -Value 'AllSigned' -Type String
        & $Action
    } finally {
        Remove-Item -Path $policy -Recurse -Force
    }
}

Assert (@(Get-Klid).Count -eq 0) 'the layout is not installed before the test'

# 1. A blocked installation. An earlier uninstallation can leave a DLL that is in
# use until the next restart, so compare with what was there before.
$dllsBefore = @(Get-LayoutDll) -join ','
$code = Invoke-Blocked { Invoke-Setup }
Assert ($code -eq 7) "a blocked setup returns 7 (got $code)"
Assert (@(Get-Klid).Count -eq 0) 'a blocked setup registers no layout'
Assert (@(Get-AppEntry).Count -eq 0) 'a blocked setup adds no installed app'
Assert ((@(Get-LayoutDll) -join ',') -eq $dllsBefore) 'a blocked setup copies no DLL'

# 2. Installation
$code = Invoke-Setup
Assert ($code -eq 0) "setup returns 0 (got $code)"
$klid = @(Get-Klid)
Assert ($klid.Count -eq 1) "one layout is registered ($klid)"
Assert (@(Get-InputTip $klid[0]).Count -eq 1) 'the layout is in the input methods'
$dlls = Get-DllSource
foreach ($dll in $dlls.Keys) { Assert ((Get-FileHash $dll).Hash -eq (Get-FileHash $dlls[$dll]).Hash) "$dll is the one from the package" }
$app = @(Get-AppEntry)
Assert ($app.Count -eq 1) 'one installed app is listed'
$version = [Diagnostics.FileVersionInfo]::GetVersionInfo($Setup).FileVersion.Trim()
Assert ($version -like "$($app[0].GetValue('DisplayVersion'))*") "the listed version $($app[0].GetValue('DisplayVersion')) is the version of the setup program ($version)"
& (Join-Path $PSScriptRoot 'Test-Layout.ps1') -Mode Installed

# 3. Upgrade in place, over other DLLs, one of them loaded
foreach ($dll in $dlls.Keys) {
    $bytes = [IO.File]::ReadAllBytes($dll)
    Move-Item -LiteralPath $dll -Destination "$dll.test"
    [IO.File]::WriteAllBytes($dll, $bytes + [byte]0)
}
$module = Open-LayoutDll
$pending = @(Get-PendingDelete).Count
$code = Invoke-Setup
$null = [KbdSetupTest.Native]::FreeLibrary($module)
Assert ($code -eq 0) "a second setup returns 0 (got $code)"
foreach ($dll in $dlls.Keys) { Assert ((Get-FileHash $dll).Hash -eq (Get-FileHash $dlls[$dll]).Hash) "$dll is replaced" }
Assert (@(Get-PendingDelete).Count -gt $pending) 'the DLL that was loaded is deleted at the next restart'
Assert ((@(Get-Klid) -join ',') -eq $klid[0]) 'the layout keeps its identifier'
Assert (@(Get-InputTip $klid[0]).Count -eq 1) 'the layout is in the input methods once'
# Setup creates the entry again, so the one read before the upgrade is gone.
$app = @(Get-AppEntry)
Assert ($app.Count -eq 1) 'still one installed app is listed'

# 4. A blocked uninstallation
$uninstaller = $app[0].GetValue('UninstallString').Trim('"')
$code = Invoke-Blocked { Invoke-Uninstaller }
Assert ($code -ne 0) "a blocked uninstaller does not return 0 (got $code)"
Assert (@(Get-AppEntry).Count -eq 1) 'a blocked uninstaller stays in the list of installed apps'

# 5. Uninstallation with the DLL loaded. The uninstaller continues from a copy
# in the temp folder, so wait for the last thing it removes: its own file.
$module = Open-LayoutDll
$pending = @(Get-PendingDelete).Count
$code = Invoke-Uninstaller
$deadline = [DateTime]::UtcNow.AddSeconds(60)
while ((Test-Path -LiteralPath $uninstaller) -and [DateTime]::UtcNow -lt $deadline) { Start-Sleep -Milliseconds 250 }
Assert ($code -eq 0) "the uninstaller returns 0 (got $code)"
Assert (-not (Test-Path -LiteralPath $uninstaller)) 'the program folder is cleaned'
Assert (@(Get-Klid).Count -eq 0) 'the layout is unregistered'
Assert (@(Get-InputTip $klid[0]).Count -eq 0) 'the layout is out of the input methods'
Assert (@(Get-AppEntry).Count -eq 0) 'the installed app is gone'
Assert (@(Get-LayoutDll).Count -eq 0) 'no layout DLL is left under its own name'
Assert (@(Get-PendingDelete).Count -gt $pending) 'the DLL that was loaded is deleted at the next restart'
Assert (-not (Get-PendingDelete | Where-Object { $_ -like "*\$LayoutFile" })) 'a layout that is installed again before the restart keeps its DLL'
$null = [KbdSetupTest.Native]::FreeLibrary($module)
foreach ($dll in $dlls.Keys) { Remove-Item -LiteralPath "$dll.test" -ErrorAction SilentlyContinue }

Write-Host 'PASS: setup program' -ForegroundColor Green
