# 大張小水獺的 AI 動畫片段

這裡的三段影片是 App 裡大張小水獺的動畫來源：

| 檔案 | 用在 | 起始畫面 |
|---|---|---|
| `idle.mp4` | 平常（錯題本是空的時候） | `key-idle.png`：平常的表情 |
| `joy.mp4` | 開心（完成一課、分級結果） | `key-joy.png`：開心的表情，縮成 80%，上方留跳躍的空間 |
| `sad.mp4` | 難過（離開課程的確認、還沒設定 AI 的對話頁） | `key-sad.png`：難過的表情 |

## 做法

1. `python3 hf_keys.py` 把 3D 算圖放在單色背景（RGB 156, 195, 208）上，做出起始畫面（`out/hf/key-*.png`）。
2. 在 Higgsfield 用 MAGI-2 模型做 4 秒影片：1080p、1:1、不要聲音、不加強提示詞。起始畫面和結束畫面都放同一張圖，所以動畫會回到原來的姿勢，可以無縫循環。
3. `python3 hf_sprites.py` 把影片去背，轉成 App 用的會動 WebP（`../../art/live/otter-*.webp`）。

一開始的開心片段是用沒縮小的圖做的，跳起來時頭頂超出畫面，所以改用縮小、上方留空間的起始畫面重做。

## 提示詞

平常（idle）：

> A cute 3D animated cartoon sea otter mascot stands upright on a plain pale blue studio floor, hugging a red book to its chest. Gentle idle animation: it breathes softly, blinks once, tilts its head a little to one side with a friendly smile, its whiskers twitch and its tail sways slightly, then it settles back into the exact starting pose. Smooth, subtle, Pixar-style character animation. Locked-off static camera, no zoom, no pan, plain solid backdrop, no other objects, no text.

開心（joy）：

> A cute 3D animated cartoon sea otter mascot stands upright on a plain pale blue studio floor, hugging a red book to its chest, eyes squeezed shut in a big happy open-mouthed smile. Joyful celebration animation: it does two small happy hops in place, hugs the book tighter, wiggles its head from side to side and wags its tail quickly, keeping the same happy closed-eye smile the whole time, then it lands and settles back into the exact starting pose. The otter stays fully in frame with empty space above its head. Bouncy, cheerful, Pixar-style character animation. Locked-off static camera, no zoom, no pan, plain solid backdrop, no other objects, no text.

難過（sad）：

> A cute 3D animated cartoon sea otter mascot stands upright on a plain pale blue studio floor, holding a red book to its chest, with a worried, sad face. Gentle sad animation: it lets out a small sigh, its shoulders drop and its head droops down a little, it blinks slowly, then it slowly lifts its head back up and settles into the exact starting pose, keeping the same sad expression. Slow, subtle, Pixar-style character animation. Locked-off static camera, no zoom, no pan, plain solid backdrop, no other objects, no text.

## 換一段新的

AI 每次做出來的動作都不一樣。重做時用同樣的起始畫面和設定，把新影片換成同名檔案，再跑一次 `hf_sprites.py`。去背靠的是單色背景，所以影片的背景要保持乾淨單色、鏡頭不能動。
