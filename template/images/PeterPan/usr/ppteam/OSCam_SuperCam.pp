#!/bin/sh
#### "***********************************************"
#### "*       ..:: Script by MOHAMED_OS ::..        *"
#### "*  Support: https://github.com/MOHAMED19OS    *"
#### "*       E-Mail: mohamed19eng@gmail.com        *"
#### "***********************************************"

NAME="OSCam_SuperCam"

remove_tmp() {
    rm -rf /tmp/*.info* /tmp/*.tmp* /tmp/*share* /tmp/*.pid* /tmp/*sbox* /tmp/oscam* /tmp/.oscam /tmp/cam.kill
}

case "$1" in
start)
    echo "[SCRIPT] $1: $NAME"
    remove_tmp
    sleep 1
    /usr/bin/oscam &
    sleep 1
    pidof oscam >/tmp/$NAME.pid
    ;;
stop)
    echo "[SCRIPT] $1: $NAME"
    sleep 1
    killall -9 oscam 2>/dev/null
    remove_tmp
    ;;
*)
    $0 stop
    exit 1
    ;;
esac

exit 0
