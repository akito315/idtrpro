# 印度旅行模擬器　0.9.0

[**Windows 11 x64 下載**](https://github.com/akito315/idtrpro/releases/download/v0.9.0/India-Travel-Simulator-v0.9.0-Windows-x64.zip)　·　[SHA-256](Docs/SHA256SUMS-v0.9.0.txt)　·　[發行頁](https://github.com/akito315/idtrpro/releases/tag/v0.9.0)　·　[驗收清單](Docs/CHECKLIST.md)　·　[遊戲企劃](Docs/Design.pdf)

將 ZIP 全部解壓，保留 `IndiaTravelSimulator.exe` 同 `IndiaTravelSimulator.pck` 喺同一個資料夾，雙擊 EXE。免費單機原型，遊玩毋須安裝引擎。使用 Godot 4.7.2 嘅 OpenGL 兼容渲染器。程式未作 Windows 數碼簽署。

## v0.9.0 街坊與工場預覽版

你扮演一名未命名嘅美國觀光客，由達拉維行入市集，坐的士去 BKC，或者去 Sion 站搭夜車到瓦拉納西。地圖以真實地名為靈感，路程、人物同污染等遊戲設定均屬虛構。

- **街坊委託**　行近路人按 I 接單，跟金線買嘢再返去交收。有人受傷可以安排急救，遇到司機落車追你亦可以賠償和解。
- **12 間工場**　探索後地圖會顯示青色方框。步行入去按 I 飲茶休息，駕車喺門外停低按 I 維修。翻車按 Backspace 扶正。
- **自由探索**　行落米提河或恒河游水，Shift 加速。探索後地圖藍點係船位，行近按 F 上落船。
- **街頭交通**　K 截有空位嘅的士、嘟嘟車或人力車，行近上車，再按 K 要求停車。F 可以自己駕駛，C 轉車內視角。雨天煞車距離增加。
- **互動**　司機可能落車追逐，Z 格擋，2 還擊。上車後按 U 改裝。通緝上限三碟咖哩飯。
- **任務**　按 J 揀行程。咖哩外送到市集時按 Y 趕路，或者 X 加保溫袋。的士接客及送達前要停低。乘客會要求繞路買茶，急煞、碰撞同側傾會影響舒適度。地圖、小遊戲成績同收藏保存在本機。
- **製作進度**　已完成 Windows 匯出，未試玩。角色、載具物理同城市仍然係開發中版本。細節見[本輪記錄與限制](Docs/CHECKLIST.md)及[待整清單](Docs/NEXT.md)。

## 開始玩

| 按鍵 | 功能 |
| --- | --- |
| WASD / 方向鍵、Shift、空白鍵 | 行、跑、跳，車上按空白鍵響號 |
| 按住滑鼠右鍵拖動 | 轉鏡頭 |
| J / Esc | 行程、召車、設定、離開遊戲 |
| M | 地圖，點任務圖示導航，去到按 E |
| E / F | 互動、搭車、診站補給 / 上落載具 |
| I / Delete | 路人互動、工場服務 / 放棄路人委託 |
| Backspace / Y / X | 扶正翻側車輛 / 的士任務繞路買茶 / 直接去車站 |
| 1 至 6 | 揮手、對練、吸煙、鞠躬、電話、外賣小食 |
| Ctrl / Z / 7、8、9、0 | 蹲低、格擋、慶祝、伸展、指出方向、跳舞 |
| L / C / K | 季候雨、車內視角、截車 |
| T / U / Y | 茶檔買奶茶 / 改車 / 停低後處理通緝 |
| R / V / N / G / P / F11 | 電台、靜音、日夜、鳥瞰、顯示介面、全螢幕 |
| B / Q | 直接玩嘟嘟車突圍 / 離開小遊戲 |

**作者測試**　按 J → 設定 → TEST MODE。開啟後兩區大小地圖即時除霧，提供 12 個快速到達點、日夜、通緝及四項身體狀態測試。離開測試時會還原護照、探索迷霧同位置。交通同已撞散嘅攤檔屬於當次遊戲世界，重新開啟遊戲先會重建。測試預設關閉，任何下載者都可以手動打開。

## 模型與程式

[可編輯角色](Models/Travellers.blend)　·　[載具及建築零件](Models/Mobility.blend)　·　[建模流程](Pipeline/README.md)

用 Godot 4.7.2 匯入 [Godot/project.godot](Godot/project.godot)。已包括遊戲資產。Windows Desktop 匯出需要對應版本嘅匯出範本。正式護照保存在 `%APPDATA%\India Travel Simulator Godot\passport.json`。

[0.7.1 舊版畫面及說明](https://github.com/akito315/idtrpro/blob/v0.7.1/README.md)　·　[0.6 舊版說明](Docs/README-0.6.md)
