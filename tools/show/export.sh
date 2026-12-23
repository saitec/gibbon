#!/bin/zsh
# Records every scene and makes the files in docs/show.
# Usage, from the stageshow folder, with its preview running on port 5391:
#   CHROME_PATH="/path/to/Chrome for Testing" zsh ../../gibbon/tools/show/export.sh /path/to/gibbon
set -e
G=${1:?where is the gibbon repo}; O=$G/docs/show; W=$(mktemp -d); cp $G/tools/show/tape.mjs ./tape.mjs
one() { # name, the second that makes the best still, GIF frames a second, width, colours
  node tape.mjs gibbon-$1 $W/$1.mp4
  ffmpeg -v error -y -ss $2 -i $W/$1.mp4 -vf scale=1600:-1:flags=lanczos -frames:v 1 $O/$1.png
  ffmpeg -v error -y -i $W/$1.mp4 -c:v libx264 -preset slow -crf 21 -pix_fmt yuv420p -movflags +faststart $O/$1.mp4
  ffmpeg -v error -y -i $W/$1.mp4 -vf "fps=${3:-12},scale=${4:-800}:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=${5:-160}:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" $O/$1.gif
}
one make 11.6 12 800 255 & one record 3.4 & one quick 2.6 & wait
one chat 9.4 & one share 9.2 & one styles 0.4 10 640 & wait
ls -la $O
