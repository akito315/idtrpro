# 《印度旅行模擬器》本機只做 Blender

交接日期為 2026 年 12 月 15 日（香港時間）。公開專案版本 v0.11.2。後續進度以玩家新指示及專案記錄為準。

## 每次用 Blender 前嘅提醒

所有參考相、影片、動作同模型參考統一放喺 `<IndiaTravelSimulator>\reference_mcp`。本機接手先讀對應資料。孟買中央站用呢層嘅 PROMPT.txt、GUIDE.md、R01.jpg 至 R11.jpg 同 train 子目錄。

**Blender 要用 MCP。** 本機 Codex 只負責 Blender。主專案、規則、待辦清單、程式、Godot 整合同打包由雲端 Codex 負責。本機工作目錄見私人技術頁「專案接手位置」。本機唔需要安裝 Godot 或重新下載成個主專案。

1. 開 Blender，游標放喺 3D 視窗，按 `N`，開 **MCP for Blender**，確認顯示 `Connected on localhost:9876`。
2. 按 `Win + E` 開檔案總管，入玩家指定嘅 Blender 工作資料夾。按 `Ctrl + L`，輸入 `powershell`，按 Enter。
3. 喺 PowerShell 輸入 `codex resume --all`，用方向鍵揀返之前嘅本機 Blender 對話，按 Enter。呢個指令會列出其他工作目錄嘅對話。只想續接目前目錄最近一次對話可用 `codex resume --last`。舊交接包嘅 `Start-Local-Codex.cmd` 會開新對話。
4. 續接後先確認目前工作目錄，再喺本機 Codex 貼下面嘅唯讀指令。唔好直接執行之前嘅工作。

> 本機只做 Blender。請先核對工作目錄，用 Blender MCP 嘅 get_scene_info 列出目前場景同物件，唔好改動、切換或儲存場景。連唔到就回報，等我指示。

完成獲授權嘅 Blender 工作後，喺 Blender 確認檔名，用 `Ctrl + S` 儲存工程。要保留原檔時另存副本。Codex 嘅 `/exit` 只會退出對話。交接匯出檔後，雲端收到檔案先接入 Godot，冇自動同步。

雲端主專案基準見 [v0.11.2 整合紀錄](Docs/Traffic-0.11.2/RECORD-v0.11.2.md)。實際待辦見 [Docs/NEXT.md](Docs/NEXT.md)。私人素材、影片同本機工程請留喺 Windows 本機。
