#!/bin/zsh
# make.sh <work folder> [numbers…]: draws the films' frames, then writes exercise-<number>.mp4 and its .jpg poster
# into Resources/Films. Frames already drawn are kept; delete <work>/frames/<number> to draw a film again.
# ENCODE_ONLY=1 writes the files from the frames without opening Blender.
set -u
here=${0:A:h}; work=$1; shift
out=$here/../../Resources/Films; mkdir -p $out
blender=${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}
films=($@); (( $#films )) || films=($(sed -n 's/^@film("\([0-9]*\)").*/\1/p' $here/films.py))

film() {
  n=$1; log=$work/frames/$n.log
  mkdir -p $work/frames
  [[ ${ENCODE_ONLY:-} ]] || $blender -b --factory-startup --python-exit-code 1 --python $here/render.py -- $work $n --size 1280 --samples ${SAMPLES:-18} > $log 2>&1 || { echo "$n failed, see $log"; return 1 }
  # The paper is one flat colour: the last trace of far shadows is lifted into it.
  lift="format=rgb24,lutrgb=r='if(gte(val,225),231,if(gte(val,215),215+(val-215)*1.6,val))':g='if(gte(val,228),234,if(gte(val,218),218+(val-218)*1.6,val))':b='if(gte(val,224),230,if(gte(val,214),214+(val-214)*1.6,val))'"
  ffmpeg -y -loglevel error -framerate 30 -i $work/frames/$n/%04d.png -vf "$lift,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p,hqdn3d=1.5:1.5:2:2" -c:v libx264 -preset slow -crf 24 \
    -color_primaries bt709 -color_trc bt709 -colorspace bt709 -movflags +faststart -an $out/exercise-$n.mp4 || return 1
  ffmpeg -y -loglevel error -i $work/frames/$n/0000.png -vf "$lift" -q:v 3 $out/exercise-$n.jpg || return 1
  echo "$n $(ls $work/frames/$n | wc -l | tr -d ' ') frames, $(( $(stat -f %z $out/exercise-$n.mp4) / 1024 )) KB"
}
if [[ ${ONE:-} ]]; then film $films[1]; exit; fi
# xargs keeps the number of Blenders fixed; each one fills the graphics chip, so two is plenty.
print -l $films | ONE=1 xargs -n 1 -P ${WORKERS:-2} $here/make.sh $work
