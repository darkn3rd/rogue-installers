<#
.SYNOPSIS
Builds the Chocolatey package and installs it. For a machine that can be thrown away, such as a
GitHub runner.

.PARAMETER OlderMsi
An MSI of version 2.4.9.20, to test upgrading from. A package made from it is installed first.

.PARAMETER HashiCorp
Only test that the package refuses to install next to HashiCorp's
#>
param(
    [string]$OlderMsi,
    [switch]$HashiCorp
)
$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $False
$Install = "C:\Program Files\Vagrant"
$Vagrant = "${Install}\bin\vagrant.exe"
$Temp = $env:RUNNER_TEMP ?? $env:TEMP
$Packages = "${Temp}\packages"
$Older = "${Temp}\older"
$script:Failures = 0

function Test-That([string]$Name, [scriptblock]$Check) {
    $global:LASTEXITCODE = 0
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $output = [Collections.Generic.List[string]]::new()
    try { & $Check 2>&1 | ForEach-Object { $output.Add("$_") }; $ok = $True }
    catch { $output.Add("$_"); $ok = $False }
    $seconds = [int]$clock.Elapsed.TotalSeconds
    if ($ok) { Write-Host "ok   ${Name} (${seconds}s)"; return }
    Write-Host "FAIL ${Name} (${seconds}s)"
    $output | Select-Object -Last 40 | ForEach-Object { Write-Host "       $_" }
    $script:Failures++
}
# Runs Chocolatey, and fails unless it ends as expected and prints the text
function Invoke-Choco([string[]]$Arguments, [string]$Text = "", [switch]$Fails, [switch]$AllowReboot) {
    $output = @(choco @Arguments --no-progress 2>&1 | ForEach-Object { "$_" })
    $code = $LASTEXITCODE
    $output
    if ($AllowReboot -and $code -eq 3010) { $code = 0 }
    if (($code -ne 0) -ne [bool]$Fails) { throw "choco $($Arguments -join ' ') ended with ${code}" }
    if (-not ($output -join "`n").Contains($Text)) { throw "Expected '${Text}'" }
}
function Assert-Vagrant([string]$Expected) {
    $output = "$(& $Vagrant --version 2>&1)"; $output
    if ($LASTEXITCODE -ne 0 -or -not $output.Contains($Expected)) { throw "Expected '${Expected}'" }
}
function Assert-Installed([string[]]$Expected) {
    $found = @(Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*" |
        Where-Object { $_.PSObject.Properties["DisplayName"] -and $_.DisplayName -like "Vagrant*" } |
        ForEach-Object { "$($_.DisplayName) $($_.DisplayVersion)" })
    if (($found -join "; ") -ne ($Expected -join "; ")) { throw "Installed: '$($found -join '; ')'" }
}
function Get-MachinePath { [Environment]::GetEnvironmentVariable("PATH", "Machine").TrimEnd(";") }

Write-Host "=== $((Get-CimInstance Win32_OperatingSystem).Caption), Chocolatey $(choco --version)"
New-Item -ItemType Directory -Force $Packages | Out-Null
Test-That "packs" { Invoke-Choco pack, "${PSScriptRoot}\vagrant-rogue.nuspec", --outputdirectory, $Packages "Successfully created package" }
$InstallArguments = "vagrant-rogue", "--source", $Packages, "-y"

if ($HashiCorp) {
    Test-That "HashiCorp's Vagrant installs" { Invoke-Choco install, vagrant, --version, 2.4.9, -y -AllowReboot }
    Test-That "refuses to install next to it, and says why" { Invoke-Choco (@("install") + $InstallArguments) "HashiCorp's Vagrant is installed. Please remove it first" -Fails }
    Test-That "leaves HashiCorp's working" { Assert-Vagrant "Vagrant 2.4.9" }
    Write-Host "${script:Failures} failure(s)"
    exit $script:Failures
}

$PathBefore = Get-MachinePath
if ($OlderMsi) {
    Test-That "the earlier version installs" {
        $msi = Get-Item $OlderMsi
        Copy-Item -Recurse $PSScriptRoot $Older
        $script = "${Older}\tools\chocolateyInstall.ps1"
        (Get-Content $script) -replace "'https://.*\.msi'", "'$(([Uri]$msi.FullName).AbsoluteUri)'" -replace "(checksum64 +=) '.*'", "`$1 '$((Get-FileHash $msi).Hash)'" | Set-Content $script
        (Get-Content "${Older}\vagrant-rogue.nuspec") -replace "<version>.*</version>", "<version>2.4.9.20</version>" | Set-Content "${Older}\vagrant-rogue.nuspec"
        Invoke-Choco pack, "${Older}\vagrant-rogue.nuspec", --outputdirectory, $Packages
        Invoke-Choco (@("install") + $InstallArguments + "--version", "2.4.9.20")
        Assert-Installed "Vagrant (rogue) 2.4.9.20"
    }
    Test-That "choco outdated lists it" { Invoke-Choco outdated, --source, $Packages, -r, --ignore-unfound "vagrant-rogue|2.4.9.20|2.4.9.21" }
    Test-That "upgrades" { Invoke-Choco (@("upgrade") + $InstallArguments) }
} else {
    Test-That "installs" { Invoke-Choco (@("install") + $InstallArguments) }
}
Test-That "is the only one installed" { Assert-Installed "Vagrant (rogue) 2.4.9.21" }
Test-That "choco list shows it" { Invoke-Choco list, -r "vagrant-rogue|2.4.9.21" }
Test-That "vagrant runs" { Assert-Vagrant "Vagrant 2.4.9.ng2.1" }
Test-That "a new shell finds it" {
    if ((Get-MachinePath).Split(";").TrimEnd("\") -notcontains "${Install}\bin") { throw (Get-MachinePath) }
}
Test-That "uninstalls" { Invoke-Choco uninstall, vagrant-rogue, -y }
Test-That "leaves nothing" {
    Assert-Installed @()
    if (Test-Path $Install) { throw "${Install} is still there" }
    if ((Get-MachinePath) -ne $PathBefore) { throw "PATH is now $(Get-MachinePath)" }
}
Write-Host "${script:Failures} failure(s)"
exit $script:Failures
