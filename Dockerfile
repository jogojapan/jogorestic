FROM alpine:3.19

RUN apk add --no-cache \
    restic \
    bash \
    curl \
    msmtp \
    ca-certificates \
    && rm -rf /var/cache/apk/*

COPY entrypoint.sh /entrypoint.sh
COPY backup.sh /backup.sh
COPY scheduler.sh /scheduler.sh

RUN chmod +x /entrypoint.sh /backup.sh /scheduler.sh

ENV AWS_ACCESS_KEY_ID=""
ENV AWS_SECRET_ACCESS_KEY=""
ENV RESTIC_REPOSITORY=""
ENV RESTIC_PASSWORD=""
ENV BACKUP_SCHEDULE="0 2 * * *"
ENV BACKUP_DIRS="/data"
ENV LOG_DIR="/logs"
ENV SMTP_SERVER=""
ENV SMTP_PORT="587"
ENV SMTP_USERNAME=""
ENV SMTP_PASSWORD=""
ENV EMAIL_FROM=""
ENV EMAIL_TO=""
ENV EMAIL_SUBJECT="Restic Backup Report"
ENV S3_STORAGE_CLASS="INTELLIGENT_TIERING"

VOLUME ["/data", "/logs"]

ENTRYPOINT ["/entrypoint.sh"]