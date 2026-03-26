# PowerShell Executor

**Secure, Resilient PowerShell Script Execution Environment**

A Docker-based PowerShell execution and repair app that provides a secure, resilient environment for running PowerShell scripts with built-in logging, validation, and error handling.

## Features

- 🔒 **Secure Execution** - Isolated container environment with least-privilege defaults
- 📝 **Comprehensive Logging** - Structured logs with timestamps, severity levels, and export options
- ✅ **Pre-flight Validation** - Validates script paths, syntax, modules, and permissions before execution
- 🔄 **Retry Logic** - Automatic retry with exponential backoff for transient failures
- 🏥 **Health Checks** - Built-in HTTP health endpoint for container orchestration
- ⏰ **Scheduling Support** - Run scripts on schedules with cron expressions
- 🐳 **Docker Native** - Optimized for containerized deployment

## Quick Start

### Basic Usage

```bash
# Clone the repository
git clone https://github.com/YOUR_REPO/powershell-executor.git
cd powershell-executor

# Place your script in the scripts directory
cp my-script.ps1 scripts/main.ps1

# Run with Docker Compose
docker-compose up
```

### With Docker Run

```bash
# Build the image
docker build -t powershell-executor .

# Run a single script
docker run --rm \
  -v $(pwd)/scripts:/scripts:ro \
  -v $(pwd)/logs:/logs \
  -v $(pwd)/output:/output \
  -e SCRIPT_PATH=/scripts/task.ps1 \
  powershell-executor
```

## Directory Structure

```
powershell-executor/
├── Dockerfile                 # Container definition
├── docker-compose.yml         # Docker Compose configuration
├── modules/                   # PowerShell modules
│   ├── LoggingEngine/         # Structured logging
│   ├── SafeExecutor/          # Safe script execution with retry
│   ├── ConfigManager/         # Configuration management
│   └── HealthCheck/           # Health check endpoints
├── app/
│   └── entrypoint.ps1         # Main entrypoint script
├── scripts/                   # Your PowerShell scripts (mount here)
├── logs/                      # Execution logs (mount here)
├── config/                    # Configuration files (mount here)
└── output/                    # Script output (mount here)
```

## Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `EXECUTOR_MODE` | `single` | Execution mode: `single`, `scheduled`, `daemon` |
| `SCRIPT_PATH` | `/scripts/main.ps1` | Path to script to execute |
| `LOG_LEVEL` | `INFO` | Log level: `DEBUG`, `INFO`, `WARNING`, `ERROR` |
| `LOG_FORMAT` | `text` | Output format: `text`, `json`, `csv` |
| `MAX_RETRIES` | `3` | Maximum retry attempts |
| `RETRY_DELAY` | `5` | Initial delay between retries (seconds) |
| `DEFAULT_TIMEOUT` | `3600` | Script timeout (seconds) |
| `HEALTH_CHECK_ENABLED` | `true` | Enable HTTP health endpoint |
| `HEALTH_CHECK_PORT` | `8080` | Health endpoint port |

### Configuration File

Create `/config/executor.json`:

```json
{
  "EXECUTOR_MODE": "single",
  "LOG_LEVEL": "DEBUG",
  "MAX_RETRIES": 5,
  "RETRY_DELAY": 10,
  "OUTPUT_FORMAT": "json"
}
```

## Execution Modes

### Single Mode (Default)

Executes a script once and exits with appropriate status code.

```bash
docker-compose up executor
```

### Scheduled Mode

Runs scripts on a schedule using cron expressions.

```bash
# Enable scheduled profile
docker-compose --profile scheduled up scheduler
```

### Daemon Mode

Runs continuously with health check endpoint.

```bash
# Enable daemon profile
docker-compose --profile daemon up daemon
```

## Writing Scripts for the Executor

### Safe Script Template

```powershell
#Requires -Version 7.0
<#
.SYNOPSIS
    Safe script template for PowerShell Executor
.DESCRIPTION
    Use this template for scripts that will run in the executor
#>

# Import executor modules (available in container)
# Import-Module -Name '/modules/LoggingEngine'

param(
    [string]$InputPath = '/input',
    [string]$OutputPath = '/output'
)

# Use strict mode for better error catching
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Log start
Write-Host "[INFO] Starting script execution at $(Get-Date)" -ForegroundColor Cyan

try {
    # Your script logic here
    
    Write-Host "[SUCCESS] Script completed successfully" -ForegroundColor Green
    exit 0
}
catch {
    Write-Host "[ERROR] Script failed: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host $_.ScriptStackTrace -ForegroundColor DarkGray
    exit 1
}
```

### Using the Safe Executor in Scripts

```powershell
# Import the safe executor module
Import-Module -Name '/modules/SafeExecutor'

# Invoke a script block safely
$result = Invoke-Safely -StepName "Process Data" -Action {
    # Your code here
    Get-Content -Path '/input/data.json' | ConvertFrom-Json
} -RetryCount 3 -RetryDelaySeconds 5

if ($result.Success) {
    Write-Host "Output: $($result.Output)"
}
else {
    Write-Error "Failed: $($result.Error)"
}
```

## Health Checks

The executor provides HTTP health endpoints:

```bash
# Check health
curl http://localhost:8080/health

# Response
{
  "status": "healthy",
  "timestamp": "2026-03-26T12:00:00.000Z",
  "uptime": "01:23:45",
  "checks": {
    "filesystem": { "status": "healthy" },
    "memory": { "status": "healthy" },
    "configuration": { "status": "healthy" }
  }
}
```

## Logging

### Log Levels

| Level | Description |
|-------|-------------|
| `DEBUG` | Detailed diagnostic information |
| `INFO` | General operational messages |
| `SUCCESS` | Successful operation completions |
| `WARNING` | Potential issues |
| `ERROR` | Error conditions |
| `CRITICAL` | Critical failures |

### Log Output

Logs are written to `/logs/executor.log` by default.

### Using Logging in Scripts

```powershell
Import-Module -Name '/modules/LoggingEngine'

# Start a logging session
Start-LoggingSession -SessionName "MyScript" -LogLevel "DEBUG"

# Write logs
Write-Log -Message "Processing started" -Level "INFO" -Source "Main"
Write-LogInfo "Information message"
Write-LogWarning "Warning message"
Write-LogError "Error message"
Write-LogSuccess "Success message"

# Export logs
Export-LogReport -Path '/output' -Format 'json'

# Stop logging
Stop-LoggingSession
```

## Retry Logic

The executor automatically retries on transient failures:

```powershell
Import-Module -Name '/modules/SafeExecutor'

# Execute with custom retry settings
$result = Invoke-ScriptWithRetry `
    -ScriptPath '/scripts/task.ps1' `
    -MaxRetries 5 `
    -RetryDelay 10 `
    -Timeout 600
```

### Transient Error Detection

The executor automatically detects and retries these error types:
- Network timeouts
- Connection failures
- Service unavailable
- Rate limiting
- Socket errors

## Docker Compose Examples

### Basic Execution

```yaml
services:
  executor:
    build: .
    volumes:
      - ./scripts:/scripts:ro
      - ./logs:/logs
    environment:
      - SCRIPT_PATH=/scripts/task.ps1
```

### Scheduled Execution

```yaml
services:
  scheduler:
    build: .
    volumes:
      - ./scripts:/scripts:ro
      - ./logs:/logs
    environment:
      - EXECUTOR_MODE=scheduled
      - SCRIPT_PATH=/scripts/cleanup.ps1
      - SCHEDULE_CRON=0 2 * * *
```

### With Health Endpoint

```yaml
services:
  executor:
    build: .
    ports:
      - "8080:8080"
    environment:
      - HEALTH_CHECK_ENABLED=true
      - HEALTH_CHECK_PORT=8080
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8080/health"]
      interval: 30s
      timeout: 10s
      retries: 3
```

## API Reference

### Invoke-Safely

```powershell
Invoke-Safely -StepName "Name" -Action {
    # Script block
} [-RetryCount <int>] [-RetryDelaySeconds <int>] [-TimeoutSeconds <int>]
```

### Write-Log

```powershell
Write-Log -Message "Message" -Level "INFO" -Source "Source" [-Metadata @{ key = value }]
```

### Invoke-HealthCheck

```powershell
$health = Invoke-HealthCheck
# Returns health status object
```

## Best Practices

1. **Always use strict mode** - `Set-StrictMode -Version Latest`
2. **Set error action** - `$ErrorActionPreference = 'Stop'`
3. **Use try/catch/finally** - Wrap code in error handlers
4. **Log important events** - Use the logging module
5. **Validate inputs** - Check paths and parameters before use
6. **Return proper exit codes** - 0 for success, non-zero for failure

## Troubleshooting

### Script Not Found

```
Error: Script file not found: /scripts/task.ps1
```

**Solution:** Ensure the script is mounted correctly:
```bash
-v $(pwd)/scripts:/scripts:ro
```

### Permission Denied

```
Error: Script file is not readable
```

**Solution:** Check file permissions on the host:
```bash
chmod 644 scripts/task.ps1
```

### Health Check Failing

```
Health: unhealthy
```

**Solution:** Check the health check logs:
```bash
docker logs powershell-executor 2>&1 | grep -i health
```

## License

MIT License

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## Support

For issues and feature requests, please open an issue on GitHub.
