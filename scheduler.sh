#!/bin/bash

# Simple cron scheduler replacement
# Parses cron format and sleeps until next execution time

parse_cron() {
    local cron_expr="$1"
    local minute hour day_month month day_week
    
    read -r minute hour day_month month day_week <<< "$cron_expr"
    
    echo "$minute $hour $day_month $month $day_week"
}

get_next_run_time() {
    local minute="$1" hour="$2" day_month="$3" month="$4" day_week="$5"
    local current_time=$(date +%s)
    local current_minute=$(date +%M | sed 's/^0//')
    local current_hour=$(date +%H | sed 's/^0//')
    local current_day=$(date +%d | sed 's/^0//')
    local current_month=$(date +%m | sed 's/^0//')
    local current_dow=$(date +%w)
    
    # Handle empty values
    current_minute=${current_minute:-0}
    current_hour=${current_hour:-0}
    current_day=${current_day:-1}
    current_month=${current_month:-1}
    
    local next_minute next_hour next_day next_month next_year
    next_year=$(date +%Y)
    
    # Simple logic for */N patterns
    if [[ "$minute" == */* ]]; then
        local interval=${minute#*/}
        next_minute=$(( (current_minute / interval + 1) * interval ))
        if [ $next_minute -ge 60 ]; then
            next_minute=0
            current_hour=$((current_hour + 1))
        fi
    else
        next_minute=${minute}
    fi
    
    if [[ "$hour" == */* ]]; then
        local interval=${hour#*/}
        if [ "$minute" != "*" ] && [ $next_minute -le $current_minute ]; then
            current_hour=$((current_hour + 1))
        fi
        next_hour=$(( (current_hour / interval + 1) * interval ))
        if [ $next_hour -ge 24 ]; then
            next_hour=0
            current_day=$((current_day + 1))
        fi
    elif [ "$hour" = "*" ]; then
        if [ "$minute" != "*" ] && [ $next_minute -le $current_minute ]; then
            next_hour=$((current_hour + 1))
        else
            next_hour=$current_hour
        fi
    else
        next_hour=${hour}
        if [ $next_hour -lt $current_hour ] || ([ $next_hour -eq $current_hour ] && [ $next_minute -le $current_minute ]); then
            current_day=$((current_day + 1))
        fi
    fi
    
    # For simplicity, assume day, month are * or specific values
    if [ "$day_month" = "*" ]; then
        next_day=$current_day
    else
        next_day=${day_month}
    fi
    
    if [ "$month" = "*" ]; then
        next_month=$current_month
    else
        next_month=${month}
    fi
    
    # Create next run timestamp
    local next_time_str="${next_year}-$(printf %02d $next_month)-$(printf %02d $next_day) $(printf %02d $next_hour):$(printf %02d $next_minute):00"
    local next_timestamp=$(date -d "$next_time_str" +%s 2>/dev/null)
    
    # If date parsing fails or time is in the past, add a day
    if [ -z "$next_timestamp" ] || [ $next_timestamp -le $current_time ]; then
        next_timestamp=$(date -d "tomorrow $(printf %02d $next_hour):$(printf %02d $next_minute):00" +%s)
    fi
    
    echo $next_timestamp
}

sleep_until() {
    local target_time="$1"
    local current_time=$(date +%s)
    local sleep_seconds=$((target_time - current_time))
    
    if [ $sleep_seconds -gt 0 ]; then
        echo "Next backup scheduled for: $(date -d @$target_time)"
        echo "Sleeping for $sleep_seconds seconds..."
        sleep $sleep_seconds
    fi
}

# Main scheduler loop
echo "Starting custom scheduler for: $JOGORESTIC_BACKUP_SCHEDULE"

# Parse the cron expression
read -r minute hour day_month month day_week <<< "$(parse_cron "$JOGORESTIC_BACKUP_SCHEDULE")"

while true; do
    # Calculate next run time
    next_run=$(get_next_run_time "$minute" "$hour" "$day_month" "$month" "$day_week")
    
    # Sleep until next run time
    sleep_until $next_run
    
    # Execute backup
    echo "$(date): Executing scheduled backup..."
    /backup.sh
    
    echo "$(date): Backup completed, calculating next run time..."
done