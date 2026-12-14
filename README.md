# 印度旅行模擬器　0.7.1

[**Windows 11 x64 下載**](https://github.com/akito315/idtrpro/releases/download/v0.7.1/India-Travel-Simulator-v0.7.1-Windows-x64.zip)　·　[SHA-256](Docs/SHA256SUMS-v0.7.1.txt)　·　[發行頁](https://github.com/akito315/idtrpro/releases/tag/v0.7.1)　·　[驗收清單](Docs/CHECKLIST.md)　·　[遊戲企劃](Docs/Design.pdf)

將 ZIP 全部解壓，保留 `IndiaTravelSimulator.exe` 同 `IndiaTravelSimulator.pck` 喺同一個資料夾，雙擊 EXE。免費單機原型，遊玩毋須安裝引擎。使用 Godot 4.7.2 嘅 OpenGL 兼容渲染器。程式未作 Windows 數碼簽署。

![達拉維街道實機畫面](Docs/Godot/City.jpg)

你係美國遊客 Alex，由達拉維出發，穿過米提河前往 BKC，再去 Sion 站搭夜車去瓦拉納西恒河河壇。遊戲將真實地名放入縮小嘅虛構地圖。河岸、污染、追捕、罰款同挑戰係遊戲設定。

## 0.7.1 角色試玩版

![BKC 宴會實機畫面](Docs/Godot/BKCguests.jpg)

[同一鏡位嘅夜景](Docs/Godot/Reception.jpg)　·　[Dev 正面](Docs/Godot/Guest6.jpg)　·　[Dev 側面](Docs/Godot/Side6.jpg)　·　[Meera 正面](Docs/Godot/Guest7.jpg)　·　[Meera 側面](Docs/Godot/Side7.jpg)　·　[行走](Docs/Godot/SilkWalk.jpg)　·　[停步](Docs/Godot/SilkRest.jpg)　·　[Kala 對練](Docs/Godot/Kala.jpg)

用 J → 設定 → TEST MODE → BKC 宴會睇 Dev 同 Meera。按 N 切換日夜。去 Kala 廣場睇雙人對練。上面嘅圖由 Godot 引擎用檢查鏡位擷取。

## 開始玩

| 按鍵 | 功能 |
| --- | --- |
| WASD / 方向鍵、Shift、空白鍵 | 行、跑、跳，車上按空白鍵響號 |
| 按住滑鼠右鍵拖動 | 轉鏡頭 |
| J / Esc | 行程、召車、設定、離開遊戲 |
| M | 地圖，點任務圖示導航，去到按 E |
| E / F | 互動、搭車、診站補給 / 上落載具 |
| 1 至 6 | 揮手、對練、吸煙、鞠躬、電話、外賣小食 |
| T / U / Y | 茶檔買奶茶 / 改車 / 停低後處理通緝 |
| R / V / N / G / P / F11 | 電台、靜音、日夜、鳥瞰、顯示介面、全螢幕 |
| B / Q | 直接玩嘟嘟車突圍 / 離開小遊戲 |

**作者測試**　按 J → 設定 → TEST MODE。開啟後兩區大小地圖即時除霧，提供 12 個快速到達點、日夜、通緝及四項身體狀態測試。離開測試時會還原護照、探索迷霧同位置。交通同已撞散嘅攤檔屬於當次遊戲世界，重新開啟遊戲先會重建。測試預設關閉，任何下載者都可以手動打開。

[測試設定](Docs/Godot/Settings.jpg)　·　[一般地圖](Docs/Godot/Map.jpg)　·　[除霧地圖](Docs/Godot/Full.jpg)　·　[熱舞 Battle](Docs/Godot/Game4.jpg)　·　[恒河河壇](Docs/Godot/River.jpg)

## 角色同開發

[Alex 實機近鏡](Docs/Godot/Alex.jpg)　·　[BKC 宴會 NPC](Docs/Godot/BKCguests.jpg)　·　[Sion 診站](Docs/Godot/Clinic.jpg)　·　[Blender 可編輯角色](Models/Travellers.blend)　·　[服裝參考圖](Models/Wardrobe.png)　·　[骨架預演 MP4](https://github.com/akito315/idtrpro/releases/download/v0.7.1/Motion-Study.mp4)

只有 Alex 由玩家控制。27 款 NPC 按地點同場合分配。白底服裝圖及雙角度預演用作美術參考。遊戲圖由 Godot 實際渲染，模型同動作仍屬開發中。

- 用 Godot 4.7.2 匯入 [Godot/project.godot](Godot/project.godot)，等首次匯入完成後按 F5。已包含遊戲資產。
- 在 Godot 目錄執行 `godot --headless -- --test` 做邏輯測試。安裝對應版本匯出範本後可用 Windows Desktop 預設匯出。
- 本機護照在 `%APPDATA%\India Travel Simulator Godot\passport.json`。舊版相容 JSON 可拖入遊戲合併收藏同成績，迷霧由新版本開始記錄。
- [建模流程](Pipeline/README.md)　·　[0.6 舊版說明](Docs/README-0.6.md)　·　[0.6 HTML 同 Electron](https://github.com/akito315/idtrpro/releases/tag/v0.6.0)　·　[早期 UE5 技術指南](Docs/UE5.pdf)
