# 《印度旅行模擬器》v0.11.2 整合紀錄

2026-12-15 香港時間。以雲端 v0.11.1 為基礎，原本 Windows 專案未被修改。呢份係整合預覽。全城零穿模、畫質同效能仍待實景驗收。

## 直接用

解壓 Windows ZIP，EXE 同 PCK 放埋一齊。原有 GEN002 交付仍可用。另有完整 Godot 4.7.2 專案包，解壓到獨立目錄，喺 Godot 開 Godot/project.godot，主場景係 Mumbai.tscn。唔使覆蓋本機角色、建築或舊專案。原有主角同駕駛系統保留。

近距離有快車直衝時，按英文字母 **O** 主動向安全一側閃避。兩側都唔安全會取消。預計擦身時有護胸、吸氣提示，確認掠過後同一次接近只加 25 分。分數只計今局。未按掣而真係接觸，沿用原本受撞、物理骨同恢復流程。開車、坐車、游水時唔觸發地上翻滾。

## 模組接線

```text
Mumbai.tscn / scripts/main.gd
  scripts/street.gd → 原有車流、駕駛、乘客、車損、通緝
  physics/city_contacts.gd → 原有分件凸殼、掃掠、轉角檢查
    city_driver.gd → IndianChaosVehicle.gd
    city_player.gd → Player.gd → actor_controller.gd
  scripts/district_delivery.gd → GEN002 建築同近景 Breeze 接口

獨立 Godot 4.3+ 場景
VehicleBody3D  [IndianChaosVehicle.gd，車頭 +Z]
  Art  [指定 hull_root，若模型前方 -Z 則只轉 Art 180°]
    Blender 分件 -convcol  [匯入形成嘅凸殼由 vehicle_contacts.gd 接管]
  VehicleWheel3D × 實際輪數  [轉向輪 use_as_steering、驅動輪 use_as_traction]
  Horn  [AudioStreamPlayer3D，可省略]
  DriverSeat_Marker  [Marker3D]
CharacterBody3D  [Player.gd，原點喺腳底，角色前方 -Z]
  CollisionShape3D  [自動設定膠囊]
  Art / Skeleton3D
    PhysicalBoneSimulator3D / PhysicalBone3D / CollisionShape3D
  AnimationPlayer  [指向同一骨架，根骨名 Root]
  AnimationTree  [如有，指定 tree]
  SpringArm3D / Camera3D  [指定 camera_arm]
  Gasp  [AudioStreamPlayer3D，可省略]
```

- 保留同層 physics 依賴。原專案已掛好腳本，唔好重複加節點。新車填半車長、半車闊、輪半徑、懸掛、質量、驅動力同實測煞車減速度。車身碰撞要直接屬於車體。可另掛 Path3D。Bikes、Auto-rickshaw 調 kind 同尺寸。未指定喇叭用原遊戲 horn.wav 或合成音。驚呼預設係合成吸氣，gasp_clip 可以換錄音。火花係粒子，實體碎件要提供 Blender 製作嘅 debris_scene，根節點為 RigidBody3D，直屬凸殼名 CollisionShape3D。
- 前方自動生成 5 條 ShapeCast3D，車頭左 60°、左 30°、0°、右 30°、右 60°，起點喺前泵把高 0.62 米，掃描寬度為車闊另加 4 cm，高 0.76 米，最短 26 米，按煞車距離延長。另外一條 12 米迎頭探測、一條最短 3 米倒車探測。響咹範圍 8 米，主角雷達 6 米。碰撞層 1 至 4 為地面、角色、車、布娃娃，實體遮罩 15。120 Hz，剛體 CCD。0.30 米係停車目標間距。速度越高，煞車起點越早。
- 近景 80 米內符合條件嘅 AI 機動車使用新控制，遠景、人力車、玩家車同乘客任務沿用原流程。全場共用 15 至 30 秒抽籤，只揀有駕駛、可見兼移動中嘅候選。無候選會稍後再查。失控最長 2.5 秒，撞車後暈 3 秒。每 10 至 20 秒有 15% 機會掉頭或靠邊。頂死 2 秒先查後方，有空間先倒半秒。四周封死時會停低再試。唔會關閉碰撞或者瞬移解套。
- 舊城車隊保留自訂懸掛同凍結車身掃掠，用單一控制器寫位置。受撞反應由舊車隊質量同衝量計算。獨立場景用 VehicleBody3D 車輪解算。唔可以將舊城凍結剛體嘅 CCD 當成完整剛體翻車驗收。
- 新場景嘅主角指定 skeleton、simulator、animations、capsule、Root 位置軌及四個獨立動作。透過 set_move_velocity 傳速度，或開 drive_from_ui。可指派面部 Mesh 同表情 Shape Key。俯仰同護胸由上身骨骼疊加，原地移動繼續。無原生 Root 軌時，獨立控制器唔會假造位移。舊城暫用現有 dodge、recover、shield 加側移，未有新 GLB 或逐格預覽。兩個 MCP JSON 擺 Models/Delivery/Panic/，程式下次建立主角時會載入，原本 17 關節只用 JSON。配對 GLB 供 Mixamo 角色獨立匯入，勿將未審核嘅 17 骨動作當成正式成片。
- 技術頁第 6 版共 31 個區塊。001 暫緩切片。002 沿用分件輪胎、懸掛、角度同接觸定位。003 繼續用本機 MCP。004 新增近景四秒 Breeze-loop 或 Breeze，僅接受單一 weights 動畫、無 URI、無攝影機或骨架。只喺有對應地段同有效 GEN002 manifest 時載入。舊樓會喺成功換入之前保留。未收到實際衣物或模型。變形時嘅布料碰撞、建築密度同幀率未驗收。

## 核對紀錄

Godot 4.3 及 4.7.2 各 239 項獨立斷言通過，包括相對速度、36 個方向、橫駛車、181 個膠囊取樣、雷達、撞車狀態同 CCD。高度由 1.75 降至 0.60 米時半徑由 0.35 降至 0.29，防止 Godot 自動放大。腳底對齊，復原前查頂部。另用 4.7.2 喺隔離節點核對咗舊城車頭 -Z、車速、雷達、撞車狀態同遮罩。Windows 匯出傳回 0，編輯器嘗試開 TCP 監聽受環境限制，無 GDScript 編譯錯誤。無啟動主遊戲試玩。Python 只做語法編譯，未執行本機 Blender MCP。未確認 GLB、地面間隙、衣物載入、真人觀感或全城零穿模。

## 交接

參閱 HANDOFF-v0.11.2.txt。Windows 上嘅 Blender 要用 MCP。3D 視窗按 N，確認 MCP for Blender 已連線。檔案總管開指定專案，地址欄打 powershell 按 Enter，輸入 codex resume --all，揀返本機 Blender 對話。工程另存副本。工作區之間唔會自動同步。
