# Jogorestic - Automated Restic Backups to Amazon S3

A lightweight Docker container based on Alpine Linux that performs automated backups to Amazon S3 using Restic. It includes email notifications with backup summaries and runs on a configurable cron schedule.

## Features

- **Small footprint**: Based on Alpine Linux (~50MB image size)
- **Automated scheduling**: Configurable cron-based backup scheduling
- **S3 integration**: Direct backups to Amazon S3 buckets
- **Email notifications**: Optional SMTP-based email reports after each backup
- **Multiple directories**: Support for backing up multiple source directories
- **Detailed logging**: Verbose logging with timestamped log files
- **Backup statistics**: Reports bytes backed up per directory

## Environment Variables

### Required Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `AWS_ACCESS_KEY_ID` | AWS Access Key ID | `AKIAIOSFODNN7EXAMPLE` |
| `AWS_SECRET_ACCESS_KEY` | AWS Secret Access Key | `wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY` |
| `RESTIC_REPOSITORY` | S3 repository path | `s3:s3.eu-north-1.amazonaws.com/my-backup-bucket/backups` |
| `RESTIC_PASSWORD` | Restic repository password | `my-secure-password` |

### Optional Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `BACKUP_SCHEDULE` | Cron schedule for backups | `0 2 * * *` (daily at 2 AM) |
| `BACKUP_DIRS` | Comma-separated list of directories to backup | `/data` |
| `LOG_DIR` | Directory for storing backup logs | `/logs` |
| `S3_STORAGE_CLASS` | S3 storage class for uploaded data | `INTELLIGENT_TIERING` |
| `SMTP_SERVER` | SMTP server hostname | (empty - no email) |
| `SMTP_PORT` | SMTP server port | `587` |
| `SMTP_USERNAME` | SMTP username | (empty) |
| `SMTP_PASSWORD` | SMTP password | (empty) |
| `EMAIL_FROM` | Sender email address | (empty) |
| `EMAIL_TO` | Recipient email address | (empty) |
| `EMAIL_SUBJECT` | Email subject prefix | `Restic Backup Report` |

## Building the Docker Image

```bash
# Build the image
docker build -t jogorestic .

# Or build with a specific tag
docker build -t jogorestic:latest .
```

## Usage Examples

### Basic Usage with Environment Variables

```bash
docker run -d \
  --name jogorestic \
  -e AWS_ACCESS_KEY_ID="your-access-key" \
  -e AWS_SECRET_ACCESS_KEY="your-secret-key" \
  -e RESTIC_REPOSITORY="s3:s3.us-west-2.amazonaws.com/my-backup-bucket/backups" \
  -e RESTIC_PASSWORD="my-secure-password" \
  -e BACKUP_SCHEDULE="0 3 * * *" \
  -e BACKUP_DIRS="/data,/config" \
  -v /host/data:/data:ro \
  -v /host/config:/config:ro \
  -v /host/logs:/logs \
  jogorestic
```

### With Email Notifications

```bash
docker run -d \
  --name jogorestic \
  -e AWS_ACCESS_KEY_ID="your-access-key" \
  -e AWS_SECRET_ACCESS_KEY="your-secret-key" \
  -e RESTIC_REPOSITORY="s3:s3.us-west-2.amazonaws.com/my-backup-bucket/backups" \
  -e RESTIC_PASSWORD="my-secure-password" \
  -e SMTP_SERVER="smtp.gmail.com" \
  -e SMTP_PORT="587" \
  -e SMTP_USERNAME="your-email@gmail.com" \
  -e SMTP_PASSWORD="your-app-password" \
  -e EMAIL_FROM="backups@yourdomain.com" \
  -e EMAIL_TO="admin@yourdomain.com" \
  -v /host/data:/data:ro \
  -v /host/logs:/logs \
  jogorestic
```

## Docker Compose Example

Create a `docker-compose.yml` file:

```yaml
services:
  jogorestic:
    image: jogojapan/jogorestic:latest
    container_name: jogorestic
    restart: unless-stopped
    environment:
      # Required S3 and Restic settings
      AWS_ACCESS_KEY_ID: "your-access-key"
      AWS_SECRET_ACCESS_KEY: "your-secret-key"
      S3_STORAGE_CLASS: INTELLIGENT_TIERING
      RESTIC_REPOSITORY: "s3:s3.us-west-2.amazonaws.com/my-backup-bucket/backups"
      RESTIC_PASSWORD: "my-secure-password"
      
      # Backup configuration
      BACKUP_SCHEDULE: "0 2 * * *"  # Daily at 2 AM
      BACKUP_DIRS: "/data,/config,/documents"
      LOG_DIR: "/logs"
      
      # Email notifications (optional)
      SMTP_SERVER: "smtp.gmail.com"
      SMTP_PORT: "587"
      SMTP_USERNAME: "your-email@gmail.com"
      SMTP_PASSWORD: "your-app-password"
      EMAIL_FROM: "backups@yourdomain.com"
      EMAIL_TO: "admin@yourdomain.com"
      EMAIL_SUBJECT: "Home Server Backup Report"
    
    volumes:
      # Source directories (read-only)
      - /home/user/important-data:/data:ro
      - /etc/config:/config:ro
      - /home/user/documents:/documents:ro
      
      # Log directory (read-write)
      - ./logs:/logs
```

Run with:

```bash
docker-compose up -d
```

## Cron Schedule Format

The `BACKUP_SCHEDULE` uses standard cron format:

```
┌───────────── minute (0 - 59)
│ ┌───────────── hour (0 - 23)
│ │ ┌───────────── day of month (1 - 31)
│ │ │ ┌───────────── month (1 - 12)
│ │ │ │ ┌───────────── day of week (0 - 6) (Sunday to Saturday)
│ │ │ │ │
│ │ │ │ │
* * * * *
```

**Examples:**
- `0 2 * * *` - Daily at 2:00 AM
- `0 */6 * * *` - Every 6 hours
- `0 3 * * 0` - Weekly on Sunday at 3:00 AM
- `0 1 1 * *` - Monthly on the 1st at 1:00 AM

## Logs and Monitoring

- Backup logs are stored in the `/logs` directory with timestamps
- Each log file is named `backup_YYYY-MM-DD_HH-MM-SS.log`
- Email notifications include backup summaries with bytes transferred per directory
- Container logs show cron execution and backup status

## Security Considerations

- Use AWS IAM roles with minimal required permissions for S3 access
- Store sensitive environment variables in Docker secrets or external secret management
- Consider using AWS STS temporary credentials instead of long-lived access keys
- Regularly rotate the `RESTIC_PASSWORD` and update repository encryption

## Troubleshooting

### Repository Initialization
If the container fails to start, ensure your S3 bucket exists and AWS credentials have proper permissions.

### Email Issues
- For Gmail, use App Passwords instead of your regular password
- Ensure SMTP server allows connections from your Docker host
- Check firewall rules for outbound SMTP connections

### Backup Failures
- Verify source directories are mounted correctly
- Check AWS S3 permissions and bucket policies
- Review container logs: `docker logs jogorestic`

## License

This project is provided as-is under the MIT License.
