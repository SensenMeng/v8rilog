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

function Invoke-XsimTool {
    param([string]$Name, [string[]]$Arguments)

    $directory = Split-Path -Parent $vivado
    foreach ($extension in @('.bat', '.exe')) {
        $tool = Join-Path $directory ($Name + $extension)
        if (Test-Path -LiteralPath $tool -PathType Leaf) {
            & $tool @Arguments
            if ($LASTEXITCODE -ne 0) {
                throw "$Name failed with exit code $LASTEXITCODE."
            }
            return
        }
    }
    throw "$Name was not found in $directory."
}

$workDir = Join-Path $root 'sim_work'
New-Item -ItemType Directory -Force -Path $workDir | Out-Null

Push-Location -LiteralPath $workDir
try {
    $sources = @('rtl/ps2_host.sv', 'rtl/ps2_mouse.sv', 'rtl/game8r.sv',
                 'rtl/top_8r.sv', 'tb/tb_game8r.sv') | ForEach-Object { Join-Path $root $_ }
    Invoke-XsimTool -Name xvlog -Arguments (@('-sv') + $sources)
    # Disable xelab optimization to keep the timed device model quick to elaborate in 2018.3.
    Invoke-XsimTool -Name xelab -Arguments @('--O0', 'tb_game8r', '-s', 'tb_game8r_sim')
    $simLog = Join-Path $workDir 'xsim.log'
    if (Test-Path -LiteralPath $simLog) {
        Remove-Item -LiteralPath $simLog
    }
    Invoke-XsimTool -Name xsim -Arguments @('tb_game8r_sim', '-runall', '-log', 'xsim.log')
    if (-not (Select-String -LiteralPath $simLog -Pattern '^ALL TESTS PASSED\s*$' -Quiet)) {
        throw "Simulation did not report ALL TESTS PASSED. See $simLog."
    }
} finally {
    Pop-Location
}
