$ErrorActionPreference = "Stop"

Set-Location -Path $PSScriptRoot

if (-not (Test-Path -Path "work")) {
    Write-Host "Creating ModelSim 'work' library..."
    & vlib work
    if ($LASTEXITCODE -ne 0) {
        Write-Error "vlib work failed with exit code $LASTEXITCODE"
        exit 1
    }
}

Write-Host "Assembling default ROM image (program.mem)..."
& python "tools/assemble.py" "program.asm" -o "program.mem"
if ($LASTEXITCODE -ne 0) {
    Write-Error "assemble.py failed with exit code $LASTEXITCODE"
    exit 1
}

Write-Host "Compiling RTL and testbenches..."
$compileArgs = @(
    "accumulator_8b.v",
    "alu.v",
    "cpu_8b.v",
    "data_ram.v",
    "finite_state_machine.v",
    "program_counter_5b.v",
    "prog_rom.v",
    "fpga/btn_debounce.v",
    "fpga/pynq_z2_top.v",
    "tb_accumulator_8b.v",
    "tb_pc.v",
    "tb_alu.v",
    "tb_fsm.v",
    "tb_data_ram.v",
    "tb_cpu_8b.v",
    "tb_pynq_z2_top.v"
)
& vlog @compileArgs
if ($LASTEXITCODE -ne 0) {
    Write-Error "vlog compilation failed with exit code $LASTEXITCODE"
    exit 1
}

function Invoke-SimTest {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][string]$TopModule,
        [string[]]$PlusArgs = @()
    )

    $simArgs = @("-c", $TopModule) + $PlusArgs + @("-do", "run -all; quit -f")
    $output = (& vsim @simArgs 2>&1 | Out-String)
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0 -or $output -match '\*\*\s*(Fatal|Error):') {
        Write-Host "[FAIL] $Name" -ForegroundColor Red
        Write-Host $output
        return $false
    }

    $passLine = ($output -split "`r?`n" | Where-Object { $_ -match 'PASS:' } | Select-Object -Last 1)
    if ($passLine) {
        Write-Host "[PASS] $Name -> $($passLine.Trim())" -ForegroundColor Green
    } else {
        Write-Host "[PASS] $Name" -ForegroundColor Green
    }
    return $true
}

$tests = @(
    @{ Name = "Unit: tb_accumulator_8b"; Top = "work.tb_accumulator_8b"; Args = @() },
    @{ Name = "Unit: tb_pc";             Top = "work.tb_pc";             Args = @() },
    @{ Name = "Unit: tb_alu";            Top = "work.tb_alu";            Args = @() },
    @{ Name = "Unit: tb_fsm";            Top = "work.tb_fsm";            Args = @() },
    @{ Name = "Unit: tb_data_ram";       Top = "work.tb_data_ram";       Args = @() },
    @{ Name = "CPU: program.asm (5!)";   Top = "work.tb_cpu_8b";         Args = @("+PROGRAM=program.asm") },
    @{ Name = "CPU: program_demo_alu";   Top = "work.tb_cpu_8b";         Args = @("+PROGRAM=program_demo_alu.asm") },
    @{ Name = "CPU: program_demo_jz";    Top = "work.tb_cpu_8b";         Args = @("+PROGRAM=program_demo_jz.asm") },
    @{ Name = "CPU: test_mem_arith_wrap";Top = "work.tb_cpu_8b";         Args = @("+PROGRAM=tests/test_mem_arith_wrap.asm") },
    @{ Name = "CPU: test_pc_wrap";       Top = "work.tb_cpu_8b";         Args = @("+PROGRAM=tests/test_pc_wrap.asm") },
    @{ Name = "FPGA: tb_pynq_z2_top";    Top = "work.tb_pynq_z2_top";    Args = @() }
)

$passed = 0
$failed = 0

foreach ($t in $tests) {
    if (Invoke-SimTest -Name $t.Name -TopModule $t.Top -PlusArgs $t.Args) {
        $passed++
    } else {
        $failed++
    }
}

Write-Host ""
Write-Host "Regression Summary: $passed passed, $failed failed"
if ($failed -ne 0) {
    exit 1
}
exit 0
