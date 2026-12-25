# 3D 美術原始檔

App 裡的小水獺、小島和頁首插圖，都是用這個資料夾裡的程式算出來的 3D 圖：用 GLSL 寫的光線步進（SDF raymarching）著色器，在無頭 Chromium 裡用 WebGL2 一塊一塊算圖。沒有用圖庫或 AI 繪圖。

## 檔案

- `run.js`：算圖程式。`node run.js <著色器,…> <輸出.png> <寬> <高> <反鋸齒> '<uniform JSON>'`，會自動把 `common.glsl` 加在最前面，輸出有透明度的 PNG。
- `common.glsl`：共用的形狀、旋轉和色調函式。
- `otter_sdf.glsl`：小水獺的形狀和顏色。`uMood`：0 平常、1 答對了、2 再想想。
- `sprite.glsl`：小水獺的去背圖（含地上的影子）。
- `island.glsl`：小島場景。`uN` 是學會的單字數，決定出現哪些東西（15 海星和貝殼、30 第二棵椰子樹、60 小木屋、90 營火、120 帆船、150 燈塔）；`uNight` 為 1 是夜晚。
- `props.glsl`：頁首插圖。`uProp`：0 書、1 筆記本、2 對話框、3 獎盃。
- `render.sh`：重算全部的圖（結果在 `out/`），再用 `webp.py` 轉成 App 用的 `../art/*.webp`。
- `promo.js`：用算好的圖做網站的主畫面圖示（`icon-*.png`）和分享預覽圖（`og.png`）。

## 重算

需要 Node.js 和 Playwright（含 Chromium），以及 Python 和 Pillow。在這個專案的最上層執行：

    bash art-src/render.sh    # 大約 10 分鐘
    node art-src/promo.js

`art/` 換了之後，放在 Claude 裡的那一份 App 也要換上同樣的 `art/` 檔案。

## 注意

- 小島的天空顏色對齊 App 頁首的顏色（白天 `#0b6f7a`、夜晚 `#0a3c44`）。改了頁首顏色，`island.glsl` 裡的天空也要一起改。
- 小島圖是 2640×606，App 會依螢幕寬度裁切，手機大約只看得到中間 44%。新加的東西要放在 x 介於 -6 和 6 之間。
- 軟陰影要跳過包圍體（材質 0）的距離，不然沙灘和小水獺身上會出現大理石般的花紋。
