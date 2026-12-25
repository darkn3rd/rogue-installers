$ErrorActionPreference = 'Stop'

# The installer refuses too, but Chocolatey would only show its exit code
if (Get-UninstallRegistryKey -SoftwareName 'Vagrant' | Where-Object { $_.Publisher -like '*HashiCorp*' }) {
    throw "HashiCorp's Vagrant is installed. Please remove it first, for example with: choco uninstall vagrant"
}

$packageArgs = @{
    packageName    = $env:ChocolateyPackageName
    softwareName   = 'Vagrant (rogue)'
    fileType       = 'msi'
    url64bit       = 'https://github.com/darkn3rd/rogue/releases/download/v2.4.9-ng2.1/vagrant-rogue_2.4.9.ng2.1_windows_amd64.msi'
    checksum64     = 'ae4b2931e6b0d6600221b9f932ec5f0e8dc70ff00ab5a951546cc2bdbf163dc3'
    checksumType64 = 'sha256'
    silentArgs     = "/qn /norestart /l*v `"$($env:TEMP)\$($env:ChocolateyPackageName).$($env:ChocolateyPackageVersion).log`""
    validExitCodes = @(0, 1641, 3010)
}
Install-ChocolateyPackage @packageArgs
