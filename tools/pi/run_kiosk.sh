#!/bin/sh
# Started by genetics-lab.service inside a bare X session (xinit). NOT YET TESTED ON A PI.
# Turns off screen blanking, hides the mouse pointer, then runs the app full screen.
# If the app exits or crashes, it is started again after 2 seconds.

APP_DIR=/opt/genetics-lab

xset s off
xset -dpms
xset s noblank
unclutter -idle 0.5 -root &

while true; do
	"$APP_DIR/godot" --main-pack "$APP_DIR/genetics-lab.pck" --fullscreen --video-driver GLES2 -- "$@"
	sleep 2
done
