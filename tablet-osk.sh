#!/bin/bash

# --- Detect screen dynamically ---
detect_screen() {
    SCREEN=$(xrandr --query | grep " connected" | awk '{print $1}' | head -n1)
    [ -z "$SCREEN" ] && SCREEN="eDP-1"
}

# --- Start Onboard with auto-resize ---
start_onboard() {
    pkill -x onboard 2>/dev/null
    sleep 0.2

    detect_screen

    # Get resolution of the detected screen
    RESOLUTION=$(xrandr | grep "^$SCREEN " | grep -o "[0-9]\+x[0-9]\+" | head -n1)

    if [ -z "$RESOLUTION" ]; then
        WIDTH=1366
        HEIGHT=768
    else
        WIDTH="${RESOLUTION%x*}"
        HEIGHT="${RESOLUTION#*x}"
    fi

    # Keyboard height
    KBD_WIDTH=$WIDTH
    KBD_HEIGHT=280
    [ "$KBD_HEIGHT" -gt "$HEIGHT" ] && KBD_HEIGHT=$((HEIGHT / 3))

    echo "Launching Onboard (${KBD_WIDTH}x${KBD_HEIGHT})"

    onboard --size=${KBD_WIDTH}x${KBD_HEIGHT} --theme=HighContrast &

    # Wait for window to appear
    sleep 0.8
    for i in {1..10}; do
        if wmctrl -l | grep -q "Onboard"; then
            wmctrl -r Onboard -b add,above,sticky
            wmctrl -a Onboard
            break
        fi
        sleep 0.1
    done
}

# --- Stop Onboard ---
stop_onboard() {
    pkill -x onboard 2>/dev/null
}

# --- Main orientation watcher ---
stop_onboard
echo "🛈 Waiting for orientation changes..."

monitor-sensor | while read -r line; do
    case "$line" in
        *"orientation changed: normal"*)
            echo "Normal mode → hiding keyboard"
            stop_onboard
            ;;
        *"orientation changed: bottom-up"*)
            echo "Inverted → showing keyboard"
            start_onboard
            ;;
        *"orientation changed: left-up"*)
            echo "Left rotation → showing keyboard"
            start_onboard
            ;;
        *"orientation changed: right-up"*)
            echo "Right rotation → showing keyboard"
            start_onboard
            ;;
    esac
done
