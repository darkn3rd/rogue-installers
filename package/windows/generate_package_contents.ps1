# Copyright IBM Corp. 2012, 2025
# SPDX-License-Identifier: MIT

<#
.SYNOPSIS
Installs the Vagrant RubyGem into a provided substrate. After
installation is complete, the embedded gems are compressed
into an artifact at the given destination.

.DESCRIPTION
Create artifact of install Vagrant RubyGem and dependencies

.PARAMETER Substrate
Path to the substrate artifact file

.PARAMETER VagrantGem
Path to the Vagrant Ruby Gem file

.PARAMETER Destination
Destination zip file
#>
param(
    [Parameter(Mandatory=$True)]
    [string]$Substrate,
    [Parameter(Mandatory=$True)]
    [string]$VagrantGem,
    [Parameter(Mandatory=$True)]
    [string]$Destination
)

# Make sure 7zip and WiX are available on the Path
$env:Path = "${env:Path};C:\Program Files\7-Zip"

# Helper to create a temporary directory
function New-TemporaryDirectory {
    $t = New-TemporaryFile
    Remove-Item -Path $t -Force | Out-Null
    New-Item -ItemType Directory -Path $t.FullName | Out-Null
    Get-Item -Path $t.FullName
}

# NOTE: Powershell has an archive module that can (de)compress
#       zip files. However, it is _extremely_ slow. These functions
#       use 7zip for handling compression/decompression of zip
#       artifacts resulting in a speedup gain of multiple orders
#       of magnitude
#
# Helper to compress zip file using 7zip
function Compress-Zipfile {
    param(
        [Parameter(Mandatory=$True)]
        [string]$SourceDirectory,
        [Parameter(Mandatory=$True)]
        [string]$Destination
    )
    $zipcmd = Get-Command 7z | Select-Object -ExpandProperty Definition
    $zipproc = Start-Process `
      -FilePath $zipcmd `
      -ArgumentList "a",$Destination,"." `
      -WorkingDirectory $SourceDirectory `
      -NoNewWindow `
      -PassThru
    $h = $zipproc.Handle
    $zipproc.WaitForExit()
    if ( $zipproc.ExitCode -ne 0 ) {
        Write-Error "Failed to zip directory (${SourceDirectory})"
    }
}

# Helper to decompress zip file using 7zip
function Expand-Zipfile {
    param(
        [Parameter(Mandatory=$True)]
        [string]$Path,
        [Parameter(Mandatory=$True)]
        [string]$Destination
    )
    $zipcmd = Get-Command 7z | Select-Object -ExpandProperty Definition
    $err = New-TemporaryFile
    $zipproc = Start-Process `
      -FilePath $zipcmd `
      -ArgumentList "x","-o${Destination}","${Path}" `
      -NoNewWindow `
      -PassThru
    $h = $zipproc.Handle
    $zipproc.WaitForExit()
    if ( $zipproc.ExitCode -ne 0 ) {
        $errContent | Write-Warning
        Write-Error "Failed to unzip file (${Path})"
    }
}

# Exit if there are any exceptions
$ErrorActionPreference = "Stop"

# Directory of this script
$ScriptDirectory = $PSScriptRoot
# Package directory
$PackageDirectory = Split-Path -Parent -Path $ScriptDirectory
$PackagePath = $PackageDirectory.FullName
# Project directory
$ProjectDirectory = Split-Path -Parent -Path $PackageDirectory
$ProjectPath = $ProjectDirectory.FullName

# Get the full path to the substrate and gem. If the paths
# are invalid, this will error
$Substrate = Resolve-Path $Substrate
$VagrantGem = Resolve-Path $VagrantGem

# Check if the destination exists, and create if it does not
if ( ! ($Destination | Test-Path) ) {
    New-Item -ItemType Directory -Path $Destination | Out-Null
}
$Destination = Resolve-Path $Destination

# Create a directory to work within
$WorkDirectory = New-TemporaryDirectory
$WorkPath = $WorkDirectory.FullName
Push-Location $WorkDirectory

# Create a directory to create our package structure within
$BuildDirectory = New-TemporaryDirectory
$BuildPath = $BuildDirectory.FullName

# Output start with defined variables
Write-Output "Starting Vagrant install artifact build"
Write-Output "  Using Vagrant substrate: ${Substrate}"
Write-Output "  Using Vagrant gem: ${VagrantGem}"
Write-Output "  Build directory: ${BuildDirectory}"
Write-Output "  Work directory: ${WorkDirectory}"
Write-Output ""
Write-Output "-> Artifact destination: ${Destination}"
Write-Output ""

# Unpack the substrate into the work directory
Write-Output "Unpacking Vagrant substrate..."
Expand-Zipfile -Path $Substrate -Destination $BuildPath

if ( ! ( Test-Path -Path "${BuildPath}\embedded\ucrt64" ) ) {
    Write-Error "Could not find UCRT64 in unpacked substrate"
}

# Define some paths to make a little things cleaner
$RubyCmdPath = "${BuildPath}\embedded\ucrt64\bin\ruby.exe"

Write-Output "Starting Vagrant gem installation process..."

# Path to embedded directory
$EmbeddedDirectory = "${BuildPath}\embedded"
$GemsDirectory = "${EmbeddedDirectory}\gems"

# Set rubygems environment variables required for install
$env:GEM_PATH = "${GemsDirectory}"
$env:GEM_HOME = $env:GEM_PATH
$env:GEMRC = "${EmbeddedDirectory}\etc\gemrc"

# Update the local Path to include executables from the substrate
$env:Path = "${EmbeddedDirectory}\ucrt64\bin;${EmbeddedDirectory}\usr\bin;${env:Path}"

# Set build flags, for gems that do not support C23, the default since gcc 15. The
# paths do not need to be set, as gcc finds its own headers and libraries.
$env:CFLAGS = "-O2 -std=gnu17"
$env:PKG_CONFIG_PATH = "/ucrt64/lib/pkgconfig"
$env:TMPDIR = $env:TEMP
$env:TMP = $env:TEMP

# Set the path to the SSL certificate bundle for rubygems to use
$env:SSL_CERT_FILE = "${EmbeddedDirectory}\cacert.pem"

# Install the pkg-config gem, and fiddle: Vagrant and net-ssh need it on Windows, but
# Ruby 4.0 no longer has it as a default gem, and rogue does not depend on it yet
$PkgCfgProc = Start-Process `
  -File $RubyCmdPath `
  -ArgumentList "-S","gem","install","pkg-config","fiddle" `
  -NoNewWindow `
  -PassThru
$junkhandle = $PkgCfgProc.Handle
$PkgCfgProc.WaitForExit()

if ( $PkgCfgProc.ExitCode -ne 0 ) {
    Write-Error "Failed to install the pkg-config and fiddle gems"
}

# Start the install process
$GemProc = Start-Process `
  -File $RubyCmdPath `
  -ArgumentList "-S","gem","install","--platform","ruby",$VagrantGem `
  -NoNewWindow `
  -PassThru
# Cache the process handle. It doesn't ever get used
# but this results in the ExitCode actually getting
# populated correctly.
$handle = $GemProc.Handle

# Wait for the process to complete
$GemProc.WaitForExit()

# If the install failed force an error
if ( $GemProc.ExitCode -ne 0 ) {
    Write-Error "Failed to install the Vagrant gem"
}

# Remove the fsevent_watch binary
Remove-Item -Path "${GemsDirectory}\gems\rb-fsevent-*\bin\fsevent_watch"

Write-Output "Creating installed artifact..."

# Create the artifact
Compress-Zipfile -SourceDirectory "${GemsDirectory}" -Destination "${WorkPath}\installed.zip"

$OutputPath = "${Destination}\installed_windows_x86_64.zip"

# Place the artifact in the destination
Move-Item -Force -Path "${WorkPath}\installed.zip" -Destination $OutputPath

Write-Output "Process complete, artifact located at: ${OutputPath}"
