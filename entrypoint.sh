#!/bin/bash

# Don't exit on errors during initialization
set +e

# Validate required environment variables
if [[ -z "$AWS_ACCESS_KEY_ID" || -z "$AWS_SECRET_ACCESS_KEY" || -z "$RESTIC_REPOSITORY" || -z "$RESTIC_PASSWORD" ]]; then
    echo "Error: Required environment variables are not set."
    echo "Required: AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, RESTIC_REPOSITORY, RESTIC_PASSWORD"
    exit 1
fi

echo "Starting jogorestic backup container..."
echo "Backup directories: $BACKUP_DIRS"
echo "Log directory: $LOG_DIR"
echo "Schedule: $BACKUP_SCHEDULE"
echo "Repository: $RESTIC_REPOSITORY"

# Create log directory if it doesn't exist
mkdir -p "$LOG_DIR"

# Initialize restic repository if it doesn't exist
echo "Checking if restic repository exists..."
if ! restic snapshots > /dev/null 2>&1; then
    echo "Initializing restic repository at $RESTIC_REPOSITORY"
    if ! restic init; then
        echo "Failed to initialize restic repository. Please check your AWS credentials and S3 permissions."
        exit 1
    fi
    echo "Repository initialized successfully."
else
    echo "Repository already exists."
fi

# Ensure cron directories exist
mkdir -p /var/spool/cron/crontabs
mkdir -p /var/log

# Setup cron job with proper path
echo "$BACKUP_SCHEDULE /backup.sh >> /var/log/cron.log 2>&1" > /var/spool/cron/crontabs/root
chmod 0600 /var/spool/cron/crontabs/root

echo "Cron job configured: $BACKUP_SCHEDULE"

# Start crond without setpgid and with less verbose logging
echo "Starting cron daemon..."
exec crond -f -l 2