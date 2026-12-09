param(
    [string]$SourceRoot = (Resolve-Path (Join-Path $PSScriptRoot 'src')).Path
)
$ErrorActionPreference = 'Stop'
function Invoke-LoggedNative {
    param(
        [string]$Executable,
        [string[]]$NativeArguments,
        [string]$LogPath
    )
    # Read native stderr as text: Windows PowerShell 5.1 otherwise turns
    # java -version output into NativeCommandError with Stop enabled.
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.FileName = (Get-Command $Executable -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
    $startInfo.Arguments = ($NativeArguments | ForEach-Object {
        '"' + $_.Replace('"', '\"') + '"'
    }) -join ' '
    $startInfo.WorkingDirectory = (Get-Location).Path
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $startInfo
    try {
        [void]$process.Start()
        $stdoutTask = $process.StandardOutput.ReadToEndAsync()
        $stderrTask = $process.StandardError.ReadToEndAsync()
        $process.WaitForExit()
        $resultText = $stdoutTask.Result + $stderrTask.Result
        Set-Content -LiteralPath $LogPath -Value $resultText -Encoding UTF8
        if ($resultText.Length -gt 0) { Write-Output $resultText.TrimEnd() }
        if ($process.ExitCode -ne 0) {
            throw "$Executable terminou com codigo $($process.ExitCode). Consulte $LogPath."
        }
    } finally {
        $process.Dispose()
    }
}
$classes = Join-Path $PSScriptRoot 'classes'
$runDir = Join-Path $PSScriptRoot ('execucao-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Path $classes -Force | Out-Null
New-Item -ItemType Directory -Path $runDir -Force | Out-Null
$relativeSources = @(
    'SilberSchatz\ch3\message\Channel.java',
    'SilberSchatz\ch3\message\MessageQueue.java',
    'SilberSchatz\ch3\message\Test.java',
    'SilberSchatz\ch11\Disk.java',
    'SilberSchatz\ch11\SuperBlock.java',
    'SilberSchatz\ch11\Inode.java',
    'SilberSchatz\ch11\InodeBlock.java',
    'SilberSchatz\ch11\IndirectBlock.java',
    'SilberSchatz\ch11\FileSystem.java',
    'SilberSchatz\ch11\JavaFileSystem.java',
    'SilberSchatz\ch11\FileTable.java',
    'SilberSchatz\ch11\FileDescriptor.java'
)
$sources = @($relativeSources | ForEach-Object {
    $sourceFile = Join-Path $SourceRoot $_
    if (-not (Test-Path -LiteralPath $sourceFile -PathType Leaf)) {
        throw "Fonte necessario nao encontrado: $sourceFile. SourceRoot deve apontar para src."
    }
    $sourceFile
})
$sources += Join-Path $PSScriptRoot 'VerificacaoSilberschatz.java'
Invoke-LoggedNative -Executable javac -NativeArguments (@('-encoding', 'windows-1252', '-d', $classes) + $sources) -LogPath (Join-Path $runDir 'compilacao.log')
Push-Location $runDir
try {
    Invoke-LoggedNative -Executable java -NativeArguments @('-version') -LogPath 'ambiente.log'
    Invoke-LoggedNative -Executable javac -NativeArguments @('-version') -LogPath 'compilador.log'
    Invoke-LoggedNative -Executable java -NativeArguments @('-cp', $classes, 'SilberSchatz.ch3.message.Test') -LogPath 'test-fornecido.log'
    Invoke-LoggedNative -Executable java -NativeArguments @('-cp', $classes, 'VerificacaoSilberschatz') -LogPath 'verificacao.log'
    Get-Item -LiteralPath 'DISK' | Select-Object Name,Length
} finally {
    Pop-Location
}
Write-Output "Resultados preservados em: $runDir"

