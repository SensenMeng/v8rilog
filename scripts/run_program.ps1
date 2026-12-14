Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Find-Vivado2018 {
    foreach ($directory in @('C:\Xilinx\Vivado\2018.3\bin', 'D:\Xilinx\Vivado\2018.3\bin')) {
        foreach ($name in @('vivado.bat', 'vivado.exe')) {
            $candidate = Join-Path $directory $name
            if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                return $candidate
            }
        }
    }

    $commands = Get-Command vivado.bat, vivado.exe -CommandType Application -All -ErrorAction SilentlyContinue
    foreach ($command in $commands) {
        $version = & $command.Source -version
        if ($LASTEXITCODE -eq 0 -and ($version -match '^Vivado v2018\.3(?:\s|$|\.)')) {
            return $command.Source
        }
    }

    throw 'Vivado 2018.3 was not found. Add its bin directory to PATH.'
}

$vivado = Find-Vivado2018
$root = Split-Path -Parent $PSScriptRoot

$workDir = Join-Path $root 'build'
New-Item -ItemType Directory -Force -Path $workDir | Out-Null

Push-Location -LiteralPath $workDir
try {
    $script = Join-Path $PSScriptRoot 'program.tcl'
    & $vivado -mode batch -source $script -log 'program.log' -journal 'program.jou'
    if ($LASTEXITCODE -ne 0) {
        throw "Vivado program failed with exit code $LASTEXITCODE. See $workDir\program.log."
    }
} finally {
    Pop-Location
}
