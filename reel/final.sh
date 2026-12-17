#!/bin/zsh
# preparar tomas → montar → mezclar efectos de sonido
set -e
cd "${0:h}"
ffmpeg -v error -y -i salida/reel_fighters_base.mp4 -i audio/efectos.wav -filter_complex "[1:a]aformat=channel_layouts=stereo[e];[0:a][e]amix=inputs=2:duration=first:normalize=0,loudnorm=I=-14:TP=-1.5:LRA=11[a]" -map 0:v -map "[a]" -c:v libx264 -preset slow -b:v 2200k -maxrate 3200k -bufsize 5000k -pix_fmt yuv420p -c:a aac -b:a 160k -ar 48000 -movflags +faststart salida/reel_fighters_v1.mp4
