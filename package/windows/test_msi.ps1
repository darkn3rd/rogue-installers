<#
.SYNOPSIS
Installs the MSI and uses it. For a machine that can be thrown away, such as a GitHub runner.

.PARAMETER Msi
The package to test

.PARAMETER OlderMsi
A package of an earlier version, to test upgrading from. It is installed first.

.PARAMETER HashiCorp
Only test that the package refuses to install next to HashiCorp's, installed with Chocolatey
#>
param(
    [Parameter(Mandatory=$True)]
    [string]$Msi,
    [string]$OlderMsi,
    [switch]$HashiCorp
)
$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $False
$Install = "C:\Program Files\Vagrant"
$Embedded = "${Install}\embedded"
$script:Failures = 0

function Test-That([string]$Name, [scriptblock]$Check) {
    $output = @()
    $ok = $False
    $time = Measure-Command {
        try { $script:output = @(& $Check 2>&1 | ForEach-Object { "$_" }); $script:ok = ($LASTEXITCODE -eq 0) }
        catch { $script:output = @("$_"); $script:ok = $False }
    }
    $seconds = [int]$time.TotalSeconds
    if ($script:ok) { Write-Host "ok   ${Name} (${seconds}s)" }
    else {
        Write-Host "FAIL ${Name} (${seconds}s)"
        $script:output | Select-Object -Last 40 | ForEach-Object { Write-Host "       $_" }
        $script:Failures++
    }
}
# Fails unless a command's output has the text
function Assert-Output([string]$Text) {
    begin { $all = @() }
    process { $all += "$_"; "$_" }
    end {
        if (-not (($all -join "`n").Contains($Text))) { throw "Expected '${Text}' in:`n$($all -join "`n")" }
    }
}
function Invoke-Msi([string]$Action, [string]$Path, [int]$Expected = 0) {
    $log = "${env:TEMP}\msi.log"
    $process = Start-Process msiexec -ArgumentList $Action, "`"${Path}`"", "/qn", "/norestart", "/l*v", $log -Wait -PassThru
    if ($process.ExitCode -ne $Expected) {
        Get-Content $log | Select-String "error|return value 3" | Select-Object -Last 15
        throw "msiexec ended with $($process.ExitCode), not ${Expected}"
    }
    $global:LASTEXITCODE = 0
}
function Get-InstalledVersion {
    Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*" |
        Where-Object { $_.PSObject.Properties["DisplayName"] -and $_.DisplayName -like "Vagrant*" } |
        ForEach-Object { "$($_.DisplayName) $($_.DisplayVersion) $($_.Publisher)" }
}
function Get-MachinePath { [Environment]::GetEnvironmentVariable("PATH", "Machine") }

$Msi = (Resolve-Path $Msi).Path
Write-Host "=== $((Get-CimInstance Win32_OperatingSystem).Caption), $(Split-Path -Leaf $Msi)"

if ($HashiCorp) {
    choco install vagrant --version 2.4.9 -y --no-progress | Select-Object -Last 3
    Test-That "HashiCorp's Vagrant is installed" { Get-InstalledVersion | Assert-Output "HashiCorp"; $global:LASTEXITCODE = 0 }
    Test-That "refuses to install next to it" { Invoke-Msi "/i" $Msi -Expected 1603 }
    Test-That "says why" { Get-Content "${env:TEMP}\msi.log" | Assert-Output "HashiCorp's Vagrant is installed. Please remove it first" | Out-Null; $global:LASTEXITCODE = 0 }
    Test-That "leaves HashiCorp's working" { & "${Install}\bin\vagrant.exe" --version | Assert-Output "Vagrant 2.4.9" }
    Write-Host "${script:Failures} failure(s)"
    exit $script:Failures
}

# Nothing but Windows itself, so that Vagrant has to use what it comes with
$env:Path = "C:\Windows\System32;C:\Windows;C:\Windows\System32\WindowsPowerShell\v1.0"
$env:VAGRANT_HOME = "C:\vagrant-home"
$PathBefore = Get-MachinePath

if ($OlderMsi) {
    $OlderMsi = (Resolve-Path $OlderMsi).Path
    Test-That "the earlier version installs" { Invoke-Msi "/i" $OlderMsi; Get-InstalledVersion | Assert-Output "2.4.9.20" }
    Test-That "installs over it" { Invoke-Msi "/i" $Msi }
} else {
    Test-That "installs" { Invoke-Msi "/i" $Msi }
}
Test-That "is the only one installed" {
    $installed = @(Get-InstalledVersion); $installed
    if ($installed.Count -ne 1) { throw "Installed: $($installed -join ', ')" }
    $installed | Assert-Output "Vagrant (rogue) 2.4.9.21 darkn3rd"
}
Test-That "is in PATH once" {
    $entries = @((Get-MachinePath).Split(";") | Where-Object { $_ -eq "${Install}\bin" -or $_ -eq "${Install}\bin\" })
    if ($entries.Count -ne 1) { throw (Get-MachinePath) }
}
$env:Path += ";${Install}\bin"

New-Item -ItemType Directory -Force "C:\project" | Out-Null
Set-Location "C:\project"
Test-That "vagrant --version" { vagrant --version | Assert-Output "Vagrant 2.4.9.ng2.1" }
Set-Content Vagrantfile 'puts "RB=#{RUBY_VERSION} #{RUBY_PLATFORM} #{RbConfig.ruby}"', 'require "openssl"; puts OpenSSL::OPENSSL_LIBRARY_VERSION', 'Vagrant.configure("2") { |c| c.vm.box = "roboxes/alpine318" }'
Test-That "vagrant runs the embedded Ruby" { vagrant validate | Assert-Output "RB=4.0.10 x64-mingw-ucrt C:/Program Files/Vagrant/embedded/ucrt64/bin/ruby.exe" }
Remove-Item Vagrantfile
Test-That "every native gem loads" {
    $env:GEM_HOME = $env:GEM_PATH = "${Embedded}\gems"
    $old = $env:Path; $env:Path = "${Embedded}\ucrt64\bin;${env:Path}"
    Set-Content native.rb 'f = Dir[File.join(ENV["GEM_HOME"].tr("\\", "/"), "extensions/*/*/*/**/*.so")]; abort "only #{f.size}" if f.size < 3; f.each { |x| require x; puts x }; require "wdm"; require "psych"; require "zlib"; require "fiddle"'
    try { & "${Embedded}\ucrt64\bin\ruby.exe" native.rb }
    finally { $env:Path = $old; Remove-Item Env:GEM_HOME, Env:GEM_PATH }
}
foreach ($tool in "ucrt64\bin\curl.exe", "ucrt64\bin\bsdtar.exe", "ucrt64\bin\gcc.exe", "usr\bin\rsync.exe", "usr\bin\bash.exe") {
    Test-That "$(Split-Path -Leaf $tool) runs" {
        $old = $env:Path; $env:Path = "${Embedded}\ucrt64\bin;${Embedded}\usr\bin;${env:Path}"
        try { & "${Embedded}\${tool}" --version } finally { $env:Path = $old }
    }
}
Test-That "ssh runs" { & "${Embedded}\usr\bin\ssh.exe" -V }
Test-That "vagrant init" { vagrant init -m generic/alpine318 | Assert-Output "has been placed" }
Test-That "vagrant box add over HTTPS" { vagrant box add --provider docker --no-tty roboxes/alpine318 }
Test-That "vagrant box list" { vagrant box list | Assert-Output "roboxes/alpine318" }
Test-That "vagrant plugin install" { vagrant plugin install vagrant-env }
Set-Content native-plugin.gemspec @'
Gem::Specification.new do |s|
  s.name = "vagrant-native-test"; s.version = "0.0.1"; s.summary = "test"; s.authors = ["test"]
  s.files = ["lib/vagrant-native-test.rb", "ext/extconf.rb", "ext/native_test.c"]
  s.extensions = ["ext/extconf.rb"]
end
'@
New-Item -ItemType Directory -Force lib, ext | Out-Null
Set-Content lib\vagrant-native-test.rb 'require "native_test"', 'puts "native plugin says #{NativeTest.zlib}"'
Set-Content ext\extconf.rb 'require "mkmf"', 'have_library("z") && have_header("zlib.h") or abort "no zlib"', 'create_makefile("native_test")'
Set-Content ext\native_test.c '#include <ruby.h>', '#include <zlib.h>', 'static VALUE v(VALUE s) { return rb_str_new_cstr(zlibVersion()); }', 'void Init_native_test(void) { rb_define_singleton_method(rb_define_module("NativeTest"), "zlib", v, 0); }'
Test-That "a plugin with C code compiles and runs" {
    $old = $env:Path; $env:Path = "${Embedded}\ucrt64\bin;${env:Path}"
    try { & "${Embedded}\ucrt64\bin\ruby.exe" -S gem build native-plugin.gemspec } finally { $env:Path = $old }
    vagrant plugin install .\vagrant-native-test-0.0.1.gem
    if ($LASTEXITCODE -ne 0) { throw "install failed" }
    # vagrant plugin list does not load plugins, but this does
    vagrant validate | Assert-Output "native plugin says"
}
Test-That "vagrant plugin list" { vagrant plugin list | Assert-Output "vagrant-env" }

Set-Location "C:\"
Test-That "uninstalls" { Invoke-Msi "/x" $Msi }
Test-That "leaves nothing" {
    if (Test-Path $Install) { throw ((Get-ChildItem -Recurse $Install | Select-Object -First 20).FullName -join "`n") }
    if (@(Get-InstalledVersion).Count) { throw "$(Get-InstalledVersion)" }
    if ((Get-MachinePath).TrimEnd(";") -ne $PathBefore.TrimEnd(";")) { throw "PATH is now $(Get-MachinePath)" }
}
Write-Host "${script:Failures} failure(s)"
exit $script:Failures
