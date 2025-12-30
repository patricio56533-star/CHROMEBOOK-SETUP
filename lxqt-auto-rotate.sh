#!/bin/bash

# --- CONFIGURATION ---
DEFAULT_SCREEN="eDP-1"
TS_PATTERN="Elan.*Touchscreen"
TP_PATTERN="Elan.*Touchpad"

# --- DETECT SCREEN ---
SCREEN=$(xrandr --query | grep " connected" | head -n1 | cut -d' ' -f1)
[ -z "$SCREEN" ] && SCREEN="$DEFAULT_SCREEN"

echo "Screen: $SCREEN"

# --- DETECT TOUCHSCREEN & TOUCHPAD ---
TS_INFO=$(xinput list --name-only | grep -i "$TS_PATTERN" | head -n1)
TP_INFO=$(xinput list --name-only | grep -i "$TP_PATTERN" | head -n1)

echo "Touchscreen: $TS_INFO"
echo "Touchpad: $TP_INFO"

if [ -z "$TS_INFO" ]; then
    echo "❌ Touchscreen not found."
fi

if [ -z "$TP_INFO" ]; then
    echo "❌ Touchpad not found."
fi

# --- DETECT WHICH PROPERTY EXISTS (CTM or libinput) ---
detect_prop() {
    local device="$1"
    local prop

    prop=$(xinput list-props "$device" | grep -F "Coordinate Transformation Matrix")
    if [ -n "$prop" ]; then
        echo "Coordinate Transformation Matrix"
        return
    fi

    prop=$(xinput list-props "$device" | grep -F "libinput Calibration Matrix")
    if [ -n "$prop" ]; then
        echo "libinput Calibration Matrix"
        return
    fi

    echo ""
}

TS_PROP=$(detect_prop "$TS_INFO")
TP_PROP=$(detect_prop "$TP_INFO")

echo "Touchscreen property: $TS_PROP"
echo "Touchpad property: $TP_PROP"

# --- APPLY MATRIX ---
apply_matrix() {
    local device="$1"
    local prop="$2"
    local orientation="$3"

    case "$orientation" in
        normal)
            matrix="1 0 0  0 1 0  0 0 1"
            ;;
        left)
            matrix="0 -1 1  1 0 0  0 0 1"
            ;;
        right)
            matrix="0 1 0  -1 0 1  0 0 1"
            ;;
        inverted)
            matrix="-1 0 1  0 -1 1  0 0 1"
            ;;
    esac

    if [ -n "$prop" ]; then
        xinput set-prop "$device" "$prop" $matrix
    fi
}

# --- APPLY ORIENTATION ---
apply_orientation() {
    local orientation="$1"
    echo "Rotating $orientation..."

    # Rotate screen
    xrandr --output "$SCREEN" --rotate "$orientation"

    # Rotate touchscreen
    [ -n "$TS_INFO" ] && apply_matrix "$TS_INFO" "$TS_PROP" "$orientation"

    # Rotate touchpad
    [ -n "$TP_INFO" ] && apply_matrix "$TP_INFO" "$TP_PROP" "$orientation"
}

# --- LISTEN FOR SENSOR EVENTS ---
monitor-sensor | while read -r line; do
    case "$line" in
        *"orientation changed: normal"*) apply_orientation normal ;;
        *"orientation changed: bottom-up"*) apply_orientation inverted ;;
        *"orientation changed: left-up"*) apply_orientation left ;;
        *"orientation changed: right-up"*) apply_orientation right ;;
    esac
done
