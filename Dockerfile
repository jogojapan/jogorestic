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

ENV JOGORESTIC_AWS_ACCESS_KEY_ID=""
ENV JOGORESTIC_AWS_SECRET_ACCESS_KEY=""
ENV JOGORESTIC_RESTIC_REPOSITORY=""
ENV JOGORESTIC_RESTIC_PASSWORD=""
ENV JOGORESTIC_BACKUP_SCHEDULE="0 2 * * *"
ENV JOGORESTIC_BACKUP_DIRS="/data"
ENV JOGORESTIC_LOG_DIR="/logs"
ENV JOGORESTIC_SMTP_SERVER=""
ENV JOGORESTIC_SMTP_PORT="587"
ENV JOGORESTIC_SMTP_USERNAME=""
ENV JOGORESTIC_SMTP_PASSWORD=""
ENV JOGORESTIC_EMAIL_FROM=""
ENV JOGORESTIC_EMAIL_TO=""
ENV JOGORESTIC_EMAIL_SUBJECT="Restic Backup Report"
ENV JOGORESTIC_S3_STORAGE_CLASS="INTELLIGENT_TIERING"

VOLUME ["/data", "/logs"]

ENTRYPOINT ["/entrypoint.sh"]