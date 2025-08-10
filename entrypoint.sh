#!/bin/bash

# Don't exit on errors during initialization
set +e

# Map prefixed variables to restic environment variables
export AWS_ACCESS_KEY_ID="$JOGORESTIC_AWS_ACCESS_KEY_ID"
export AWS_SECRET_ACCESS_KEY="$JOGORESTIC_AWS_SECRET_ACCESS_KEY"
export RESTIC_REPOSITORY="$JOGORESTIC_RESTIC_REPOSITORY"
export RESTIC_PASSWORD="$JOGORESTIC_RESTIC_PASSWORD"

# Validate required environment variables
if [[ -z "$JOGORESTIC_AWS_ACCESS_KEY_ID" || -z "$JOGORESTIC_AWS_SECRET_ACCESS_KEY" || -z "$JOGORESTIC_RESTIC_REPOSITORY" || -z "$JOGORESTIC_RESTIC_PASSWORD" ]]; then
    echo "Error: Required environment variables are not set."
    echo "Required: JOGORESTIC_AWS_ACCESS_KEY_ID, JOGORESTIC_AWS_SECRET_ACCESS_KEY, JOGORESTIC_RESTIC_REPOSITORY, JOGORESTIC_RESTIC_PASSWORD"
    exit 1
fi

echo "Starting jogorestic backup container..."
echo "Backup directories: $JOGORESTIC_BACKUP_DIRS"
echo "Log directory: $JOGORESTIC_LOG_DIR"
echo "Schedule: $JOGORESTIC_BACKUP_SCHEDULE"
echo "Repository: $JOGORESTIC_RESTIC_REPOSITORY"

# Create log directory if it doesn't exist
mkdir -p "$JOGORESTIC_LOG_DIR"

# Initialize restic repository if it doesn't exist
echo "Checking if restic repository exists..."
if ! restic snapshots > /dev/null 2>&1; then
    echo "Initializing restic repository at $JOGORESTIC_RESTIC_REPOSITORY"
    if ! restic init; then
        echo "Failed to initialize restic repository. Please check your AWS credentials and S3 permissions."
        exit 1
    fi
    echo "Repository initialized successfully."
else
    echo "Repository already exists."
fi

# Start custom scheduler instead of cron
echo "Starting custom scheduler..."
exec /scheduler.sh