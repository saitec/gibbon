#!/bin/zsh
# Records every scene and makes the files in docs/show.
# Usage, from the stageshow folder, with its preview running on port 5391:
#   CHROME_PATH="/path/to/Chrome for Testing" zsh ../../gibbon/tools/show/export.sh /path/to/gibbon [scene ...]
set -e
G=${1:?where is the gibbon repo}; O=$G/docs/show; W=$(mktemp -d); shift; cp $G/tools/show/tape.mjs ./tape.mjs
files() { # film, name, the second that makes the best still, GIF frames a second, width, colours, stop after
  local cut=(); [[ -n $7 ]] && cut=(-t $7)
  ffmpeg -v error -y -ss $3 -i $1 -vf scale=1600:-1:flags=lanczos -frames:v 1 $O/$2.png
  ffmpeg -v error -y -i $1 $cut -c:v libx264 -preset slow -crf 21 -pix_fmt yuv420p -movflags +faststart $O/$2.mp4
  ffmpeg -v error -y -i $1 $cut -vf "fps=${4:-12},scale=${5:-800}:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=${6:-160}:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" $O/$2.gif
}
one() { node tape.mjs gibbon-$1 $W/$1.mp4 && files $W/$1.mp4 "$@" }
flow() { # the whole trip, its first part on its own, and one picture for every step on the flow page
  [[ -f $FLOW ]] || { FLOW=$W/flow.mp4; node tape.mjs gibbon-flow $FLOW }
  files $FLOW flow 12.03 10 720 128; files $FLOW record 4 12 720 128 8.6
  local i=1 t; for t in 2.6 4 6.69 8.5 12.03 14 17 19; do
    ffmpeg -v error -y -ss $t -i $FLOW -vf scale=1200:-1:flags=lanczos -frames:v 1 -c:v libwebp -quality 86 $O/flow-$((i++)).webp; done
}
scene() { case $1 in
  flow) flow ;; make) one make 11.6 12 800 255 ;; quick) one quick 2.6 ;;
  chat) one chat 9.4 ;; share) one share 9.2 ;; styles) one styles 0.4 10 640 ;; *) echo "no scene called $1"; return 1 ;; esac }
for s in ${@:-flow make quick chat share styles}; do scene $s; done
ls -la $O
