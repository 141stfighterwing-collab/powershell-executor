# PowerShell Executor - Secure Script Execution Engine
# Based on official Microsoft PowerShell image

FROM mcr.microsoft.com/powershell:lts-ubuntu-22.04

LABEL maintainer="PowerShell Executor"
LABEL description="Secure, resilient PowerShell execution environment with logging and error handling"
LABEL version="1.0.0"

# Set environment variables
ENV POWERSHELL_EXECUTOR_VERSION="1.0.0" \
    LOG_LEVEL="INFO" \
    MAX_RETRIES="3" \
    RETRY_DELAY_SECONDS="5" \
    STRICT_MODE="true" \
    ERROR_ACTION="Stop" \
    TZ="UTC"

# Create operational directories
RUN mkdir -p /scripts /logs /config /output /modules /app

# Set working directory
WORKDIR /app

# Install dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    ca-certificates \
    tzdata \
    && rm -rf /var/lib/apt/lists/* \
    && apt-get clean

# Copy PowerShell modules
COPY modules/ /modules/

# Copy application scripts
COPY app/ /app/

# Set permissions
RUN chmod -R 755 /app /modules

# Create non-root user for security (optional - can run as root for admin tasks)
RUN useradd -m -s /bin/bash pwshuser || true

# Health check script
RUN echo '#!/usr/bin/env pwsh\n\
$health = @{\n\
    status = "healthy"\n\
    timestamp = (Get-Date -Format "o")\n\
    version = $env:POWERSHELL_EXECUTOR_VERSION\n\
}\n\
Write-Output ($health | ConvertTo-Json -Compress)\n\
exit 0\n\
' > /app/healthcheck.ps1 && chmod +x /app/healthcheck.ps1

# Expose health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD pwsh -NoProfile -Command "& /app/healthcheck.ps1" || exit 1

# Set default entry point
ENTRYPOINT ["pwsh", "-NoLogo", "-NoProfile", "-File", "/app/entrypoint.ps1"]

# Default command
CMD ["--help"]
