# 印度旅行模擬器　0.5

今版係免費單機原型，用原創 3D 場景同遊戲程式，整合咗「嘟嘟車突圍」。程式可以離線玩，唔使帳號。設計文件同 UE5 原始碼屬開發參考。

## 快速下載

**[開啟 0.5 下載頁](https://github.com/akito315/idtrpro/releases/tag/v0.5.0)**　下載之後可以離線玩，唔使另外安裝遊戲引擎。

| 你想做咩 | 喺 Assets 揀邊一份 |
| --- | --- |
| Windows 11 直接玩 | [Windows x64 遊戲包](https://github.com/akito315/idtrpro/releases/download/v0.5.0/India-Travel-Simulator-Windows-x64.zip)　全部解壓縮，開 `India Travel Simulator.exe` |
| 免安裝，喺 Edge 或 Chrome 玩 | [離線 HTML](https://github.com/akito315/idtrpro/releases/download/v0.5.0/India-Travel-Simulator.html)　下載後雙擊檔案 |
| 改遊戲或模型 | [原始碼及 Blender 模型](https://github.com/akito315/idtrpro/releases/download/v0.5.0/India-Travel-Simulator-Source.zip) |
| 閱讀設計 | [核心企劃書](Docs/Design.pdf) |
| 試用 Unreal 技術框架 | [UE5 C++ 框架及指南](https://github.com/akito315/idtrpro/releases/download/v0.5.0/India-Travel-Simulator-UE5.zip) |

![印度旅行模擬器遊戲畫面](Game/dist/City.png)

## 玩遊戲

- Windows 10 / 11 x64 可用另附嘅 India-Travel-Simulator-Windows-x64.zip。將整個資料夾解壓，再打開 India Travel Simulator.exe。唔好單獨抽出 EXE。呢個測試包未做獨立發行商簽署，系統可能會顯示來源提示。
- 原始碼包內嘅 Game/dist/index.html 已包括主遊戲、挑戰、模型同字體。下載後用支援 WebGL 2 嘅 Chrome 或 Edge 開啟。若硬件加速被停用，遊戲可能無法啟動或運行緩慢。
- 用 WASD 或方向鍵行路，Shift 跑，C 切換步速，Space 跳，拖曳轉鏡頭，滾輪調遠近，F 上落車。主城揸車時 H 響號，Space 手掣。M 地圖，N 日夜，T 喺茶檔買奶茶。V 控制主城音效。Esc 暫停。Windows 版 F11 切換全螢幕。
- 起點嘟嘟車旁邊、主城任意位置按 B 或者暫停選單入挑戰。W 或 ↑ 出發，左右轉向，S 或 ↓ 減速，空白鍵響號。Esc 暫停，完場 R 再玩，B 返原本位置同任務。挑戰期間暫停主城計時。外層主城同挑戰各有自己嘅控制。
- 探索印章、消費、挑戰紀錄同任務關卡用本機儲存。角色數值每次啟動回復初始值。計時賽重開會返起點。每局挑戰完成或按 B 返回時更新紀錄，同主城同步後可於 Esc 查看。各瀏覽器同桌面版存檔分開，私人模式、清除資料或更改檔案路徑可能影響存檔。
- 新版程式名稱同舊版 Mumbai Rush 唔同，無自動搬移舊桌面版存檔。請保留原有資料夾。

## 專案內容

| 路徑 | 用途 |
|---|---|
| Game/src | 主城路網、人物步態、車輛、任務、茶檔、旅遊紀錄、主畫面同模式切換 |
| Traffic/src | 獨立模組，包含避障、碰撞、得分、喇叭、障礙物模型、街景同即時畫面 |
| Game/desktop | Electron 主程式、圖示、啟動說明。停用外部 HTTP 請求 |
| Game/scene | Blender 4.3 城市及茶檔手推車。城市係主城嘅可編輯版本，帶五部相機及 145 幀人物動畫。挑戰專用模型由 Traffic/src/actors.js 生成。修改 Blender 檔唔會自動改動遊戲 |
| Docs | 四頁核心企劃、八頁 UE5 指南、使用者提供嘅技術 Prompt 原文同 PDF 產生工具 |
| Plugins/BharatChaos | UE 5.5.x C++ 技術框架，需自行用 Editor 編譯及接上素材。免費可玩版無依賴 |
| Tests | 遊戲規則、旅遊紀錄、C++ 核心測試同離線影片重播工具 |

## 重新建置

用 Node.js 22 或更新版本。首次 npm ci 會從套件來源取得依賴。先打包 Traffic，Game 會自動讀取前者嘅離線成品。兩個 build.mjs 會連同第三方字體授權及 Three.js MIT 授權嵌入各自嘅 HTML。

~~~sh
cd Traffic
npm ci
npm run build
cd ../Game
npm ci
npm run build
node tests/motion.mjs
node build.mjs --check
python tests/integration.py
cd ..
node Tests/traffic.mjs
node Tests/passport.mjs
g++ -std=c++17 -Wall -Wextra -Werror -IPlugins/BharatChaos/Source/BharatChaos/Public Tests/kernel.cpp -o kernel-test
./kernel-test
~~~

瀏覽器測試工具使用 Python Playwright、Chromium 同本機字體，攔截本機網址直接提供成品。Tests/record.py 需要 FFmpeg，於臨時副本固定隨機種子，模擬輸入逐幀擷取畫面。短片為無聲重播，播放速度唔代表裝置嘅實測 FPS。Docs/render.py 需要 pandoc。

Windows 重建要先由 Electron 官方發行頁取得 electron-v45.7.0-win32-x64.zip，並保留官方授權檔案。打包程式會核對固定 SHA-256。由 Game 目錄執行以下命令，路徑請指向已下載嘅官方壓縮檔。

~~~sh
python tools/windows.py /path/to/electron-v45.7.0-win32-x64.zip ../India-Travel-Simulator-Windows-x64.zip
~~~

## 實測範圍

- 已檢查 Windows 壓縮檔 CRC、PE x64、啟動檔及遊戲內容。從壓縮檔抽出嘅遊戲資源經 Linux Electron 離線測試，未喺原生 Windows 執行。未測試 Steam 或簽署發行版。
- Headless Chromium 驗證主城進入挑戰、響號、暫停、退出同選單重入。主城 17 項回歸檢查包括任務、上下車同兩區移動。規則測試含 36 組固定種子。遊戲畫面為即時 3D 原型，未達商業 3A 水準。
- 單機主城採用簡化行人及交通。挑戰內五星完場。完整動態追逐、列車、游泳、電台、擴充故事同高階物理仍屬企劃或 UE 技術框架。C++17 只測試無引擎依賴嘅 TrafficKernel.h。未安裝 UE，無 Unreal 編譯結果、Cook 成品或 60 FPS 實測。
