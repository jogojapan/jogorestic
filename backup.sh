#!/bin/bash

set -e

# Get current timestamp
TIMESTAMP=$(date '+%Y-%m-%d_%H-%M-%S')
LOG_FILE="${JOGORESTIC_LOG_DIR}/backup_${TIMESTAMP}.log"

# Function to send email notification
send_email() {
    local subject="$1"
    local body="$2"
    
    if [[ -n "$JOGORESTIC_SMTP_SERVER" && -n "$JOGORESTIC_EMAIL_FROM" && -n "$JOGORESTIC_EMAIL_TO" ]]; then
        # Configure msmtp
        cat > /tmp/msmtprc << EOF
defaults
auth on
tls on
tls_trust_file /etc/ssl/certs/ca-certificates.crt

account default
host $JOGORESTIC_SMTP_SERVER
port $JOGORESTIC_SMTP_PORT
from $JOGORESTIC_EMAIL_FROM
user $JOGORESTIC_SMTP_USERNAME
password $JOGORESTIC_SMTP_PASSWORD
EOF
        chmod 600 /tmp/msmtprc
        
        # Send email
        echo -e "To: $JOGORESTIC_EMAIL_TO\nFrom: $JOGORESTIC_EMAIL_FROM\nSubject: $subject\n\n$body" | msmtp --file=/tmp/msmtprc -t
        rm -f /tmp/msmtprc
    fi
}

# Function to format bytes
format_bytes() {
    local bytes=$1
    if [ $bytes -lt 1024 ]; then
        echo "${bytes}B"
    elif [ $bytes -lt 1048576 ]; then
        echo "$((bytes/1024))KB"
    elif [ $bytes -lt 1073741824 ]; then
        echo "$((bytes/1048576))MB"
    else
        echo "$((bytes/1073741824))GB"
    fi
}

# Function to parse size with units and convert to bytes
parse_size_to_bytes() {
    local size_str="$1"
    local number=$(echo "$size_str" | grep -oE '[0-9]+\.?[0-9]*')
    local unit=$(echo "$size_str" | grep -oE '[KMGT]?i?B')
    
    if [ -z "$number" ]; then
        echo "0"
        return
    fi
    
    # Convert to integer (remove decimal)
    number=$(echo "$number" | cut -d'.' -f1)
    
    case "$unit" in
        "B")
            echo "$number"
            ;;
        "KiB")
            echo $((number * 1024))
            ;;
        "MiB")
            echo $((number * 1048576))
            ;;
        "GiB") 
            echo $((number * 1073741824))
            ;;
        "TiB")
            echo $((number * 1099511627776))
            ;;
        *)
            echo "$number"
            ;;
    esac
}

echo "Starting backup at $(date)" | tee "$LOG_FILE"

# Split backup directories by comma
IFS=',' read -ra DIRS <<< "$JOGORESTIC_BACKUP_DIRS"

TOTAL_BYTES=0
BACKUP_SUMMARY=""
BACKUP_SUCCESS=true

for dir in "${DIRS[@]}"; do
    dir=$(echo "$dir" | xargs)  # Trim whitespace
    
    if [ ! -d "$dir" ]; then
        echo "Warning: Directory $dir does not exist, skipping..." | tee -a "$LOG_FILE"
        continue
    fi
    
    echo "Backing up directory: $dir" | tee -a "$LOG_FILE"
    
    # Run restic backup with verbose output and capture stats
    if restic backup "$dir" --verbose --option s3.storage-class="$JOGORESTIC_S3_STORAGE_CLASS" 2>&1 | tee -a "$LOG_FILE"; then
        # Extract size from "Added to the repository" line
        SIZE_STR=$(tail -20 "$LOG_FILE" | grep -E "Added to the repository:" | grep -oE '[0-9]+\.?[0-9]*\s*[KMGT]?i?B' | head -1)
        if [ -n "$SIZE_STR" ]; then
            BYTES_ADDED=$(parse_size_to_bytes "$SIZE_STR")
        else
            BYTES_ADDED=0
        fi
        
        TOTAL_BYTES=$((TOTAL_BYTES + BYTES_ADDED))
        BACKUP_SUMMARY="${BACKUP_SUMMARY}✓ ${dir}: $(format_bytes $BYTES_ADDED)\n"
        echo "Successfully backed up $dir ($(format_bytes $BYTES_ADDED))" | tee -a "$LOG_FILE"
    else
        echo "Failed to backup $dir" | tee -a "$LOG_FILE"
        BACKUP_SUMMARY="${BACKUP_SUMMARY}✗ ${dir}: FAILED\n"
        BACKUP_SUCCESS=false
    fi
    
    echo "" | tee -a "$LOG_FILE"
done

echo "Backup completed at $(date)" | tee -a "$LOG_FILE"
echo "Total data backed up: $(format_bytes $TOTAL_BYTES)" | tee -a "$LOG_FILE"

# Prepare email content
if [ "$BACKUP_SUCCESS" = true ]; then
    EMAIL_SUBJECT="✓ $JOGORESTIC_EMAIL_SUBJECT - SUCCESS"
    EMAIL_STATUS="SUCCESS"
else
    EMAIL_SUBJECT="✗ $JOGORESTIC_EMAIL_SUBJECT - FAILED"
    EMAIL_STATUS="FAILED"
fi

EMAIL_BODY="Backup Status: $EMAIL_STATUS
Backup Date: $(date)
Total Data Backed Up: $(format_bytes $TOTAL_BYTES)

Backup Summary:
$(echo -e "$BACKUP_SUMMARY")

Repository: $JOGORESTIC_RESTIC_REPOSITORY
Log File: $LOG_FILE

---
This is an automated backup report from jogorestic."

# Send email notification
send_email "$EMAIL_SUBJECT" "$EMAIL_BODY"

echo "Email notification sent (if configured)" | tee -a "$LOG_FILE"

if [ "$BACKUP_SUCCESS" = false ]; then
    exit 1
fi