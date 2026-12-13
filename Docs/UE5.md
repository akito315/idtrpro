# Project · Bharat Chaos

**UE 5.5.x C++ 接駁指南**　此技術分支供日後評估。現有 Windows 版可以獨立運作。工作區沒有 Unreal Editor，以下反射類別、外掛 API 及物理參數尚待在目標版本編譯和實機調校。獨立避障及熱度運算已用 C++17 實測。

## 點解而家用免費方案

| 選擇 | 適用情況 | 成本與限制 |
|---|---|---|
| Three.js + Electron + Blender | 沿用已有街景、材質、人物動作及任務。可離線玩 | 函式庫及執行環境無引擎分成。保留隨附授權。即時畫質依賴 WebGL 2 |
| Godot 4 + Blender | 日後想要完整關卡編輯、骨架動畫、原生桌面匯出 | MIT 授權，沒有引擎版稅。轉用後要重做控制、渲染與任務接駁 |
| UE5 + Blender | 想研究 Lumen、Nanite、Chaos、Motion Matching | 可免費開始，商業發行可能涉及版稅或其他條款。須另查發行時嘅 Epic 授權 |

免費工具並不涵蓋第三方資產、商店上架或 Windows 程式碼簽署嘅費用。授權入口見 [Godot](https://godotengine.org/license/)、[Three.js](https://github.com/mrdoob/three.js/blob/dev/LICENSE)、[Electron](https://github.com/electron/electron/blob/main/LICENSE)、[Blender](https://www.blender.org/about/license/) 同 [Epic](https://www.unrealengine.com/license)。

## 在專案副本啟用

1. 用 UE 5.5.x 建 Blank C++ Games 專案，啟用 Desktop、DX12、SM6。先關閉 Editor，將整個 `Plugins/BharatChaos` 放入專案根目錄嘅 Plugins。重新產生 Visual Studio 專案檔，編譯 Development Editor / Win64。
2. 核對外掛描述檔列出嘅 MassEntity、MassGameplay、ZoneGraph、ChaosVehiclesPlugin、Niagara、Metasound、PoseSearch、MotionWarping。用 Enhanced Input 時另啟用對應外掛。新版引擎要核對 Mass 查詢簽名、Geometry Collection 場類型同 Chaos 輪胎 API。
3. 建 `L_MarketTest`，地面長 250 m，包含分岔、合流、狹窄通道及行人路。單位使用 cm、kg、s，車頭 +X，右方 +Y，向上 +Z。初期只放 8 輛車、12 個行人、一架玩家車同兩個出勤點。
4. 外掛提供程式框架，未包含 .uasset、關卡、引擎或市售素材。將 Blender 模型分開匯出，車輪及角色另作骨架。以 Skeletal Mesh、Physics Asset、Animation Blueprint、聲音、特效同 Widget 完成下面接線。

> 驗收次序係先驗證交通路線，再測單架三輪車、上下車、響號、通緝，最後開啟高階渲染。相同鏡頭同重播路線可以定位每一次成本增長。

---

# 01　交通與人群

**程式入口**　BharatTraffic.h / .cpp、TrafficKernel.h。ZoneGraph 提供路面標籤同節點吸附。Mass 負責批量更新，輕量有向圖負責沿路揀出口。框架使用區域選路及直線路段插值。

## 喺編輯器搭路網

1. Project Settings → ZoneGraph 設 `Road` 同 `Walk` 標籤。畫獨立 Shape，馬路用寬度約 780 cm 嘅單向走廊，步道 250 cm。彎位增加控制點。執行 Build ZoneGraph，開 Debug Draw 檢查連接方向。
2. 關卡只放一個 `ABharatRoadNetwork`。VehicleFilter 同 PedestrianFilter 分別限制到兩種標籤。編輯 Nodes 嘅 Local 相對座標、Exits 索引、HalfWidth、Footpath。直路約每 8–12 m 一點，急彎約 3–5 m 一點。保持閉環，每個可封閉點之前要有另一出口。
3. BeginPlay 呼叫 SnapNodes，以 420 × 420 × 250 cm 半尺寸搜尋最近車道。未吸附會記錄警告並使用手填座標。串流關卡載入後再呼叫一次。檢查每段方向與 Lane 一致，避免穿樓或跨河連線。
4. 建五個 Mass Entity Config，加入 Bharat street traffic Trait、Mass Representation / Visualization 同所需 LOD Trait。Kind 逐一指定 Bike、Auto、Taxi、Lorry、Walker。Cruise 可由 1250、950、1080、620、145 cm/s 起試。使用 Mass Spawner 嘅 ZoneGraph 點位生成器或自訂 Transform 生成器，按路線過濾同分批生成。行人分開生成。避免另一個移動處理器同時寫 Transform。
5. 建 BP_Cows 同 BP_Stall，放入 Closures，僅喺可繞過嘅路口開 AllowClosure。攤檔加 Actor Tag `Vendor`。阻塞物最好自帶碰撞，使用不重疊生成。13–23 秒嘗試一次，存留 8–17 秒。消失後路段壓力會漸退。

## 車縫判斷及回堵

每次先建立 11 m 方格快照，再對前方鄰車計算相對速度、車長、車闊及預測橫移。窄車測試 17 個側移候選，闊車 5 個，步距 40 cm。側面已被佔用時放棄該方向。剩餘空隙不足 35 cm 或預計碰撞時間短過 0.64 秒時煞車。每輛車有獨立 2–6 秒響號冷卻。

每半秒將本節點排隊量同下游最低壓力混合，封路設成 1。另一條可行支路仍暢通時，回堵減弱。上游比較長度、回頭成本、壓力及小量擾動。關閉唯一出口時先停車。大型路網可用反向 Dijkstra 建目的地成本表，再用區域判斷揀最後一段路。

**限制**　鄰車以簡化長闊近似，急彎、迎面交匯同路口優先權要另外測試。現有處理器依靠遊戲執行緒，壓力測試前先量度每格實體數量同掃描時間。

---

# 02　三輪車物理與破壞

**程式入口**　TukTukChaosVehicle.h / .cpp。建立 BP_TukTuk，父類用 ATukTukChaosVehicle。車身質量起點 455 kg。先用平地確認三輪接地、煞車同方向，之後先調側翻。

## 骨架與 Vehicle Movement

| 項目 | 前輪 | 後輪一對 |
|---|---|---|
| 輪骨，根骨為 chassis | wheel_f | wheel_rl、wheel_rr |
| 建議軸心座標，車底地面作原點 | X +104，Y 0，Z 24 | X −78，Y ±57，Z 24 |
| 半徑、寬度、重量 | 24 cm、11 cm、9 kg | 24 cm、12 cm、10 kg |
| 上壓、下垂、阻尼比 | 8 cm、12 cm、0.55 | 8 cm、13 cm、0.56 |
| SpringRate、FrictionForceMultiplier | 205、1.85 | 230、1.92 |
| 轉向、動力 | 最大 33°，無驅動 | 後驅，手掣，RollbarScaling 0.12 |

1. Mesh 啟用 Simulate Physics，Physics Asset 車架用 2–4 個凸包。檢查車輪碰撞體唔會托住底盤，輪胎接地交畀懸吊查詢。Animation Blueprint 父類用 VehicleAnimationInstance，AnimGraph 加 Wheel Controller for WheeledVehicle。
2. EngineSetup 峰值扭力 38 Nm、上限 6200 RPM。建立 TorqueCurve，橫軸轉速 0、1200、3000、4800、6200，縱軸正規化扭力 0.45、0.72、1、0.88、0.54。Automatic，Final Ratio 4.2，前進檔 3.1 / 1.9 / 1.3 / 0.94。轉向曲線高速下降。先檢視目標分支 TorqueCurve 嘅單位同正規化行為。
3. RaiseCOM 喺 BeginPlay 以上移 19 cm 作起點，避免再啟用另一組重心覆寫。顯示質心，測 20、35、50 km/h 定半徑繞圈，記錄 RollDegrees、RearLift 同後輪壓縮。直路離地時先對齊輪骨同碰撞體。太易側翻就逐次降低 2 cm，依序微調防傾同胎抓，不加人工翻車脈衝。

## 車身變形與攤檔

Blender 做 `Dent` Morph Target，匯入時勾 Import Morph Targets。受撞後按法向衝量逐次疊加凹陷。可脫落件用 Movable Static Mesh，加簡單碰撞及 Component Tag `LoosePanel`。額外保險桿同攤檔用預破碎 Geometry Collection，試 12–28 塊，固定底部，先以 3000 / 6500 兩層閾值測試。

超過 255000 kg·cm/s 先套半徑 130 cm 嘅 External Cluster Strain。由 OnCrash 觸發碎屑、聲音及回收倒數。先用未破碎狀態校準，避免預設已模擬嘅零件自行脫離。Morph 係預製形變，局部破裂來自預切割碎塊。

---

# 03　人物、上落車與喇叭

**程式入口**　GTAPlayerCharacter.h / .cpp、TukTukChaosVehicle.cpp。此處沿用指定類名，人物同動作素材由專案自行製作。

## Blueprint 與動畫時序

1. 建 BP_Traveller 繼承 AGTAPlayerCharacter，GameMode 設為 Default Pawn。加 Spring Arm、Camera，距離 330 cm，肩偏 42 cm，開 Collision Test 同輕量 Camera Lag。車輛亦加跟車鏡頭。PlayerController 用 OnPossessedPawnChanged 切換 IMC_Walk 與 IMC_Drive，過渡可用 SetViewTargetWithBlend 約 0.25 秒。
2. IA_Move 用 Axis2D，Triggered → Walk。IA_Look → AddControllerYawInput、PitchInput。IA_Jump → Jump / StopJumping。F 嘅 Started 做近距離 Sphere Trace，Cast 至 BP_TukTuk 後呼叫 RequestEntry。駕駛時 F 改呼叫 Leave。IA_Drive 每次更新暫存油門、轉向、煞車再呼叫 Drive，Completed / Canceled 將相應值歸零。
3. 車身加 `door`、`seat`、`exit_l`、`exit_r`、`horn` Socket。door 放門外 65 cm，朝向車內。seat 要按乘坐時角色根節點對準。左右出口放離車中心約 155 cm。進入前鎖定車門使用權，距門 52 cm 內進入對位，5 秒未到就取消。
4. Pose Search Schema 加 Trajectory、Pose，收錄起步、走、跑、停、轉身及近車門動作。Trajectory 在 −0.2、0、0.25、0.55 秒取樣。AnimBP 更新速度與軌跡，Motion Matching 接 Inertialization，再接 DefaultSlot。ABP 用 RideState 區分行走、對位同坐姿。Motion Matching 負責連續移動及近門過渡，雙人同步用成對 Montage。
5. 設 Root Motion from Montages Only。PullClip、EnterClip、ExitClip 嘅 Motion Warping Notify State 分別對準 Door、Seat、Exit。喺交接幀加 AnimNotify，呼叫 AnimationGate 並傳 PullDriver、Enter 或 Exit。PlayPartnerMotion 同步 NPC Montage。未接通知會喺片段完結後兜底。無片段時 0.25 秒跳轉，只適合測試狀態機。
6. 驗收空車、有司機、行近中取消、左右出口被堵、車輛刪除。離車速度須低於或等於 80 cm/s，落地前以射線同膠囊檢查。現有框架預設本機單人，需多人時將控制權、座位保留同碰撞交易搬到伺服器權威流程。

## 聲波、MetaSound 同 AI

空白鍵 Started → Honk。HornFX 指向 Niagara 一次性環形發射器，沿 +X 用 0.7 秒擴至 19 m，透明度由 0.8 降到 0。HornSound 指向啟用空間化嘅 MetaSound Source，兩個短音經 ADSR 包絡混合。Float Input `DopplerRatio` 預設 1，乘振盪器頻率或換算成 12 × log₂(ratio) 半音。車上聽者同速時接近 1。

NPC Controller 加 AI Perception Hearing，半徑 1900 cm，開 Detect Neutrals。OnTargetPerceptionUpdated 過濾 Horn 同前方扇區，將安全側移點投射到 NavMesh。Mass 代理另收 Pulse，短暫側移 1.1 秒，唔需要每個實體一個 Controller。牛群同攤檔不接聽。

---

# 04　通緝、小地圖與畫面

**程式入口**　WantedSubsystem.h / .cpp，單人世界建立 UWantedSubsystem。喺角色同車輛之間切換時，UI 由 PlayerController 持有，避免換 Pawn 之後整套介面重建。

## 熱度規則

撞擊輸入為法向衝量 J，單位 kg·cm/s。先扣除 110000，再除以 17500，夾至 0–32。另一部分為破壞值乘 0.025，夾至 0–28。兩者加至 0–100 嘅熱度。0 無通緝，1–35、36–70、71–100 依次亮起一至三碟咖哩飯，熱度有小數時向上取整。例子為 J 等於 285000，破壞值 600，得 10 + 15 = 25，即一碟。

- 同架車 0.32 秒內嘅連續碰撞只計一次，近乎水平地面嘅接觸會被忽略。要精確計價可改為每個受撞物一個冷卻戳，並接 Geometry Collection Break Event。
- 換走 NPC 司機加 36 熱度。任務亦可呼叫 ChangeHeat。最後一次正增量後等 12 秒，每秒退 1.6。UI 最多每秒發送約十次更新，通緝改變時優先發布。
- 關卡放 ABharatDispatchPoint，Unit 指定可生成嘅虛構巡邏車或路障藍圖。車輛用自己的巡邏控制器或路線資產。Roadblock 僅第三碟亮起時可用。BoundsRadius 要包住整個單位，預設 600 cm。相機投影資料缺失、位置被佔用或出現範圍與視錐相交就跳過。全部候選無效時延遲再試。
- 生成預算為亮起嘅碟數加一，存活時間上限 55 秒。框架揀選不同方向嘅出勤點，前後場角色由藍圖定義。尚需模型、事件行為同關卡節點，並未隨附完整警隊 AI。

## WBP_TravelHUD

1. Controller BeginPlay → Create Widget → Add to Viewport。Construct 取得 Wanted World Subsystem，讀 Plates 初始化，綁定 OnWantedChanged。Destruct 解除綁定。右上角三碟咖哩飯圖示按索引切換，Heat01 驅動亮度。
2. 每 0.1 秒 ReadBlips(9000)，得到以玩家為中心嘅三維座標。X 向右、Y 向下、Z 表示相對高度。用 Widget 中心加 XY 乘圓盤半徑定位，Yaw 旋轉箭嘴。高度差超過 300 cm 加上下符號。OnPaint 畫路網時把相鄰節點世界座標送入 MapSpace 再裁切到圓形遮罩。
3. 建 Unbound Post Process Volume，Material Domain 選 Post Process。以畫面邊緣遮罩乘 Heat01，加入低強度琥珀色暗角，中央保留原色。BeginPlay 呼叫 SetScreenFX(Volume, Material)。關閉特效時傳空值。可在設定中提供減少動態效果選項。
4. 固定鏡頭先令所有候選點都在畫內，確認沒有單位突然出現。切換鏡頭、重新進入載具、打開地圖，再檢查 UI 是否重複綁定。

---

# 05　潮濕午後與金色光束

**校準方法**　Windows Desktop、DX12 / SM6、Deferred。Dynamic Global Illumination 同 Reflections 選 Lumen，啟用 Generate Mesh Distance Fields。先放 18% 灰卡、白牆、黑色車漆同鏡面球，喺日光位同簷篷底各放一組。數值按真實場景尺度試調。

| 元件 | 起始設定 | 睇咩調整 |
|---|---|---|
| Movable Directional Light | 65,000 lux，Use Temperature 5100 K，Pitch −24°，Source Angle 0.65° | Atmosphere Sun Light 開啟，Sun Index 0。斜穿街口，避開平照店面 |
| Sky Atmosphere | Earth 預設半徑同 Rayleigh，Mie Scattering Scale 約 0.005–0.009，Anisotropy 0.78 | 先確定遠處高樓尚有層次。Mie 太強會令太陽附近一片白 |
| Movable Sky Light | Real Time Capture，Intensity Scale 1 | 暗巷要有冷暖反差。測固定日光時可改成單次捕捉作比較 |
| Exponential Height Fog | Density 0.018，Height Falloff 0.24，Start Distance 600 cm | 開 Support Sky Atmosphere Affecting Height Fog 後重啟。由黑色散射色開始，避免重複染黃 |
| Volumetric Fog | View Distance 6500 cm，Scattering Distribution 0.64，Albedo 0.88 灰，Extinction Scale 0.85 | 太陽 Volumetric Scattering Intensity 1.35，Cast Volumetric Shadow 開。Height Fog 嘅 Start Distance 同體積霧近端設定分開調 |
| Post Process Volume | Infinite Extent，Auto Exposure Histogram，EV100 10–15.5，補償 0，Speed Up 3、Down 1.2 | 校準先將上下限鎖 13.5，用 HDR Eye Adaptation 視圖檢視，再回復自動 |

## 光束要有遮擋物

太陽光斜穿遮雨棚、椰葉同電線之間嘅縫隙。移動鏡頭至背光約 20–40°，確認陰影嘅體積輪廓同建築貼合。先調光向，再調散射，最後微調曝光補償，每次 0.3 EV。開啟 Lumen Scene 同 Surface Cache 視圖，將長街大網格拆成樓面、牆身同屋頂，補回欠缺嘅反射資料。

**Niagara Dust**　沿幾個逆光街口設固定範圍 GPU emitter。每秒 20–55 粒，壽命 2–5 秒，大小 0.3–1.1 cm，風速 8–20 cm/s，微量 Curl Noise。用 Soft Particle、Depth Fade 同逆光遮罩，距鏡頭 25 m 後淡走。粒子只負責近景塵點，大片光柱由體積散射產生。

**夜景切換**　先量度店面招牌發光對曝光嘅影響。每組檔口用一盞有範圍嘅矩形燈補光，小燈關體積陰影。霧有殘影時先降低快速移動燈光嘅 Volumetric Scattering Intensity。

---

# 06　積水、牆皮與污漬

**主方案用 Vertex Painting 同 Material Attributes。** 先完成柏油、牆灰、裸露水泥同石材四組 PBR 基底。Base Color 貼圖用 sRGB，遮罩與粗糙度用線性取樣，法線貼圖設 Normalmap，非金屬表面 Metallic 設 0。

| 遮罩 | 實際節點與混合順序 | Roughness 起始範圍 |
|---|---|---|
| R　濕度 | 低窪高度、VertexColor.R、朝上法線及兩種尺度噪聲相乘。水窪邊用 SmoothStep 壓窄 | 乾柏油 0.72–0.92，潮濕 0.31–0.48，靜水 0.045–0.12 |
| G　脫漆 | VertexColor.G 加邊角曲率同裂紋高度，HeightLerp 到灰泥。破口邊只加窄法線 | 漆面 0.42–0.65，灰泥 0.72–0.87 |
| B　青苔 | 用牆底高度、滴水路徑同凹位遮罩限制分佈，少量微法線 | 乾苔 0.76–0.9，濕苔 0.44–0.65 |
| A　紅褐色檳榔漬 | 低位局部筆刷乘飛濺形狀，沿重力方向拉長，邊緣褪色。獨立編排少數牆角 | 乾漬 0.55–0.78，新濕痕 0.25–0.39 |

## M_StreetMaster

1. 頂點色先填 (0,0,0,0)，避免匯入預設白色令全街變濕。路面噪聲按世界尺度約 0.5 m、4 m、17 m 疊加，輪跡、裂縫及地渠另用稀疏 Decal。牆身以物件局部高度定位，避免斜路上牆底漂移。
2. 明確定義 Height 值越大越凸。用 Saturate 將 Wetness × (1 − Height) × UpMask 限制在 0–1，以 SmoothStep(0.32,0.52,值) 取深水遮罩。Roughness 先由乾至潮，再過渡至靜水。濕柏油 Base Color 約乘 0.73，最深處把切線法線混向 (0,0,1) 再 Normalize。
3. 先混合脫漆同外牆基底，再疊苔同小面積污漬，最後施加水膜。細節法線用 BlendAngleCorrectedNormals，避免直接逐層相加過度凸凹。先將各通道接 Emissive 除錯，再回到 Lit，檢查低角度反射。
4. Nanite 使用資產層級頂點色或獨立遮罩貼圖。多棟樓共用網格時，資產層級頂點色會同步。每實例差異可用 Custom Primitive Data 驅動縮放、UV 偏移、濕度，或額外使用局部 Decal。先核實指定版本嘅 Mesh Paint 支援。
5. 選用 Substrate 時，在專案副本啟用並重編 Shader。底層用粗糙 Slab，水膜用薄介質 Slab，按水窪遮罩垂直分層，介面折射率約 1.33。遠景保留單層版本。材質分支用 Static Switch，比較 Material Stats 同 GPU 捕捉，再決定是否保留雙層。

---

# 07　用 16.67 ms 驗收

**60 FPS 係測試目標。** 先定一部測試 PC、驅動、場景同解析度，再討論達標。可先揀 RTX 4070、Ryzen 5 7600、32 GB RAM 作參考配置，輸出 2560 × 1440，TSR 67% 內部比例。此配置未實測。

## GPU 時間分配建議

| 通道 | 預算 | 優先調整 |
|---|---:|---|
| Nanite、Base Pass、Prepass | 3.0 ms | 簡化大量重複材質，限制 Masked Overdraw |
| 陰影同直接光 | 3.0 ms | 檢查移動車輛令 VSM 頁面失效嘅範圍 |
| Lumen GI、反射、HWRT 場景更新 | 4.5 ms | 分開量 TLAS、動態 BLAS 同追蹤。從 Surface Cache 反射光照起試 |
| 體積霧、透明、Niagara | 1.4 ms | 減少透明重疊，限制體積霧遠界 |
| TSR、調色、HUD | 2.1 ms | 小地圖用向量，避免第二次完整場景捕捉 |
| 餘量 | 2.67 ms | 預留串流、突然出現嘅車流同視角變動 |

開啟 Support Compute Skin Cache、Support Hardware Ray Tracing 同 Use Hardware Ray Tracing when available，重啟後用 GPU Visualizer 確認。CPU 同 GPU 會重疊執行，唔好將各執行緒耗時直接相加。另設 Game Thread 7 ms、Render Thread 8 ms 嘅初始警戒線。

## 壓力測試次序

- **車同人**　分三輪由 30 車 / 100 人提高至 120 / 500、300 / 1200。近鏡 20–35 m 只為玩家同少數互動車啟用完整 Chaos。其餘用 Mass Transform、ISM 同動畫共享。50–120 m 約 15 Hz、再遠約 5 Hz，畫面用插值。以物件池回收近景 Actor，限制每幀升級數。框架已分頻，表示層同物件池需自行設定。
- **動態幾何**　避免每個車輪、乘客同側鏡各自進入光追場景。遠景骨架換代理，檢查 Visible in Ray Tracing 嘅反射缺口。近景 Nanite 用合適 Fallback Mesh，以 Lumen 視圖驗證側面穿漏。先測有冇明顯變化再剔除細件。
- **電線同燈柱**　建模用 Spline Mesh，出包前按街段烘焙成合併靜態網格。燈柱用 HISM，近處電線用低邊數管，遠處 HLOD 用簡化線束。靜態段關 Tick、碰撞同 WPO。特細線只保留主鏡頭可見，按畫質配置測試陰影、光追同閃爍。
- **量度**　打包 Development，用 stat unit、stat gpu、ProfileGPU 同 Unreal Insights。預熱 30 秒後重播同一條 90 秒路線三次，按市集、橋面、夜景分段記錄 P50、P95、P99 幀時間、最慢幀、顯存同可見人車數。P99 超過 16.67 ms 或密集路口持續跌幀就報告超標，逐項 A/B 測試。
