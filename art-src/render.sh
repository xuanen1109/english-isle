#!/bin/bash
# Renders every 3D picture of the app into out/, then writes the WebP files the app loads into ../art/.
# Needs Node with Playwright (and its Chromium) and Python with Pillow. Takes about 10 minutes.
cd "$(dirname "$0")" || exit 1
mkdir -p out/final out/sprites out/props
R() { node run.js "$@" 2>&1 | grep -v "GPU stall\|UtilityScript" | tail -1; }

# the island at each growth stage (0, 15, 30, 60, 90, 120 and 150 words learned), day and night
U='"uCam":[0.0,2.21,11.0],"uV":0.567,"uShift":-0.0815'
NS=(0 15 30 60 90 120 150)
for s in 0 1 2 3 4 5 6; do
  R otter_sdf.glsl,island.glsl out/final/isl-$s-d.png 2640 606 3 "{$U,\"uN\":${NS[$s]},\"uNight\":0}"
  R otter_sdf.glsl,island.glsl out/final/isl-$s-n.png 2640 606 3 "{$U,\"uN\":${NS[$s]},\"uNight\":1}"
done

# the otter (uMood 0 happy, 1 joyful, 2 sad): whole body and face close-up
for m in 0 1 2; do
  R otter_sdf.glsl,sprite.glsl out/sprites/otter-$m.png 420 420 3 "{\"uCam\":[0.9,1.45,7.0],\"uTgt\":[0.15,0.83,0.0],\"uFov\":17.5,\"uMood\":$m}"
  R otter_sdf.glsl,sprite.glsl out/sprites/face-$m.png 240 240 3 "{\"uCam\":[0.32,1.40,4.0],\"uTgt\":[0.02,1.22,0.0],\"uFov\":21,\"uMood\":$m}"
done

# page-header props (uProp 0 open book, 1 notebook and pencil, 2 speech bubbles, 3 trophy)
R props.glsl out/props/p-0.png 330 276 3 '{"uProp":0,"uCam":[1.0,1.9,6.6],"uTgt":[0.0,0.47,0.0],"uFov":17.5}'
for k in 1 2 3; do
  R props.glsl out/props/p-$k.png 330 276 3 "{\"uProp\":$k,\"uCam\":[1.3,1.6,6.6],\"uTgt\":[0.0,0.50,0.0],\"uFov\":14.5}"
done

# for the website's icons and share image (promo.js)
R otter_sdf.glsl,sprite.glsl out/sprites/bust-0.png 512 512 3 '{"uCam":[0.42,1.30,5.4],"uTgt":[0.05,1.06,0.0],"uFov":19.5,"uMood":0}'
R otter_sdf.glsl,island.glsl out/og-bg.png 1200 630 3 '{"uCam":[0.0,2.21,11.0],"uV":0.90,"uShift":0.08,"uN":200,"uNight":0}'

python3 webp.py
