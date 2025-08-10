#!/bin/bash

set -e

# Validate required environment variables
if [[ -z "$AWS_ACCESS_KEY_ID" || -z "$AWS_SECRET_ACCESS_KEY" || -z "$RESTIC_REPOSITORY" || -z "$RESTIC_PASSWORD" ]]; then
    echo "Error: Required environment variables are not set."
    echo "Required: AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, RESTIC_REPOSITORY, RESTIC_PASSWORD"
    exit 1
fi

# Create log directory if it doesn't exist
mkdir -p "$LOG_DIR"

# Initialize restic repository if it doesn't exist
echo "Checking if restic repository exists..."
if ! restic snapshots > /dev/null 2>&1; then
    echo "Initializing restic repository at $RESTIC_REPOSITORY"
    restic init
fi

# Setup cron job
echo "$BACKUP_SCHEDULE /backup.sh" > /var/spool/cron/crontabs/root

# Start crond in foreground
echo "Starting cron daemon with schedule: $BACKUP_SCHEDULE"
echo "Backup directories: $BACKUP_DIRS"
echo "Log directory: $LOG_DIR"

exec crond -f -d 8