
#!/bin/sh

while :; do

    # NETWORK (NetworkManager)

    WIFI_STATE=$(nmcli -g GENERAL.STATE device show wlan0 2>/dev/null | cut -d' ' -f1)
    ETH_STATE=$(nmcli -g GENERAL.STATE device show eno0 2>/dev/null | cut -d' ' -f1)

    if [ "$WIFI_STATE" = "100" ]; then
        WIFI="WIFI UP"
    else
        WIFI="WIFI DOWN"
    fi

    if [ "$ETH_STATE" = "100" ]; then
        ETH="ETH UP"
    else
        ETH="ETH DOWN"
    fi

    # BATTERY

    BAT="BAT N/A"
    for battery in /sys/class/power_supply/BAT*; do
        [ -d "$battery" ] || continue
        if [ -r "$battery/capacity" ]; then
            BAT="BAT $(cat "$battery/capacity")%"
            break
        fi
    done

    # DISK

    DISK=$(df -h / | awk 'NR==2 {print $4}')
    [ -n "$DISK" ] || DISK="N/A"

    # CPU LOAD

    LOAD=$(awk '{print $1}' /proc/loadavg)

    # CPU TEMPERATURE

    TEMP="N/A"

    for hwmon in /sys/class/hwmon/hwmon*; do
        [ -r "$hwmon/name" ] || continue

        if [ "$(cat "$hwmon/name")" = "coretemp" ]; then
            for input in "$hwmon"/temp*_input; do
                [ -r "$input" ] || continue

                LABEL="${input%_input}_label"

                if [ -r "$LABEL" ] &&
                   [ "$(cat "$LABEL")" = "Package id 0" ]; then
                    RAW=$(cat "$input")
                    TEMP="$((RAW / 1000))°C"
                    break 2
                fi
            done
        fi
    done

    # FAN SPEED

    FAN="N/A"

    for hwmon in /sys/class/hwmon/hwmon*; do
        [ -r "$hwmon/name" ] || continue

        if [ "$(cat "$hwmon/name")" = "thinkpad" ] &&
           [ -r "$hwmon/fan1_input" ]; then
            FAN="$(cat "$hwmon/fan1_input") RPM"
            break
        fi
    done

    # MEMORY

    RAM=$(awk '/MemAvailable:/ {
        printf "%.1fG", $2 / 1048576
    }' /proc/meminfo)
    [ -n "$RAM" ] || RAM="N/A"

    # VOLUME

    VOL=$(pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null |
        grep -o '[0-9]*%' | head -n 1)

    MUTE=$(pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null)

    if [ "$MUTE" = "Mute: yes" ]; then
        VOL="MUTED"
    elif [ -z "$VOL" ]; then
        VOL="N/A"
    fi

    # MICROPHONE

    MIC_MUTE=$(pactl get-source-mute @DEFAULT_SOURCE@ 2>/dev/null)

    if [ "$MIC_MUTE" = "Mute: yes" ]; then
        MIC="MIC MUTED"
    elif [ "$MIC_MUTE" = "Mute: no" ]; then
        MIC="MIC ON"
    else
        MIC="MIC N/A"
    fi

    # CAMERA
    # Checks whether a camera device is currently in use.

    CAM="CAM OFF"

    for device in /dev/video*; do
        [ -e "$device" ] || continue

        if fuser "$device" >/dev/null 2>&1; then
            CAM="CAM ON"
            break
        fi
    done

    # DATE & CLOCK

    DATE=$(date '+%d/%m/%Y')
    CLOCK=$(date '+%H:%M')

    # OUTPUT

    printf '%s | %s | %s | DISK %s | LOAD %s | TEMP %s | FAN %s | RAM %s | VOL %s | %s | %s | %s %s\n' \
        "$WIFI" "$ETH" "$BAT" "$DISK" "$LOAD" "$TEMP" "$FAN" "$RAM" "$VOL" "$MIC" "$CAM" "$DATE" "$CLOCK"

    sleep 5
done
