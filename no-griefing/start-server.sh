#!/bin/bash
RUN_DIR="$1"
cd "$RUN_DIR" || exit 1
FIFO=/home/user/mcserver/stdin.fifo
rm -f "$FIFO"
mkfifo "$FIFO"
tail -f /dev/null > "$FIFO" &
TAILPID=$!
trap 'kill $TAILPID 2>/dev/null' EXIT
echo "SERVER_STDIN_READY fifo=$FIFO run_dir=$PWD"
/home/user/jdk25/bin/java -Xms512M -Xmx2G -jar fabric-server-launch.jar nogui < "$FIFO" 2>&1 | tee -a /home/user/mcserver/server_stdout.log
