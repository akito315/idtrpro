你是一位擁有 10 年以上經驗的 **3A 級開放世界遊戲首席架構師（專精 Unreal Engine 5 C++ 與系統設計）**。我們正在使用 UE5 開發一款背景設定在印度孟買、具備電影級高畫質（Lumen 全局光照 + Nanite 高模資產）的 GTA 風格第三人稱動作遊戲《Project: Bharat Chaos》。

請為我設計並撰寫以下 **4 個 3A 級核心系統的 C++ 標頭檔（.h）與實作檔（.cpp）框架**，並詳細說明 UE5 編輯器內的藍圖（Blueprint）與物理參數設定：

**1. 3A 級混亂交通與群眾 AI 系統（基於 UE5 Mass Entity / ZoneGraph）：**

- 設計一個能夠在同畫面流暢渲染數百輛載具與上千名行人的高效率生成架構。
- **「無車道規則」尋路邏輯：** 撰寫自定義的動態避障與車縫鑽行（Lane-Splitting）演算法，讓機車與嘟嘟車（Auto-rickshaw）能根據車距動態切入卡車與計程車之間的狹窄縫隙，並在即將碰撞時觸發緊急煞車與隨機按喇叭行為。
- **動態路障系統：** 在道路節點隨機生成「流浪牛群」與「路邊攤販」，車輛 AI 必須具備動態繞行（Dynamic Re-routing）與塞車回堵（Gridlock Propagation）的連鎖反應邏輯。

**2. Chaos Vehicles 擬真三輪物理與破壞系統（`ATukTukChaosVehicle`）：**

- 基於 UE5 `UChaosWheeledVehicleMovementComponent`，撰寫印度三輪嘟嘟車的專屬物理控制類別。
- 實作**高重心側翻物理**（高速急轉彎時單側輪胎離地、車身傾斜的擬真懸吊回饋），以及結合 `Geometry Collection`（Chaos 破壞系統）的即時車體變形、零件噴飛與路邊攤撞毀效果。

**3. 無縫「搶車與上下車」角色狀態機（`AGTAPlayerCharacter`）：**

- 實作完整的第三人稱角色控制與載具無縫切換狀態機（步行 -> 接近車門 -> 播放 Motion Matching 搶車/拉出駕駛動畫 -> 接管載具控制權）。
- 加入**「聲波威嚇（Acoustic Horn System）」**：按下喇叭時透過 `Niagara` 粒子系統與 `MetaSounds` 動態音訊引擎發出多普勒效應喇叭聲，並向周圍半徑發送 AI 感知事件（UAISense_Hearing），驅散前方行人。

**4. 電影級視覺與動態通緝系統（HUD 與 Post-Process 連動）：**

- 撰寫 5 星通緝系統管理器（`UWantedSubsystem`），根據碰撞動量（Impulse）與破壞價值動態計算通緝等級，並在玩家視錐體（Camera Frustum）外圍生成印度警車與特警路障進行戰術包抄。
- 提供與 UMG（Unreal Motion Graphics）對接的接口，用於驅動左下角動態 3D 向量小地圖與右上角通緝星數。

1. **Lumen 與曝光設定：** 如何設定 `Directional Light`、`Sky Atmosphere` 與 `Exponential Height Fog`（體積霧），營造出印度午後特有的高溫、高濕度、充滿金色陽光與懸浮微粒（Dust Particles）的電影感丁達爾效應（God Rays）。
2. **材質與表面細節（Shader Setup）：** 如何透過 `Substrate` 材質系統或混合材質（Vertex Painting），在柏油路面與建築牆面做出積水反光、剝落的油漆、潮濕青苔與紅褐色檳榔漬的 3A 級寫實粗糙度（Roughness）變化。
3. **效能優化（60 FPS 穩定幀率）：** 在開啟 Nanite 與硬體光線追蹤（Hardware Ray Tracing）的前提下，針對大量動態車輛與複雜電線桿（Spline Meshes）的效能優化建議。
