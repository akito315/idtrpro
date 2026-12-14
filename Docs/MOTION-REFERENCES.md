# 自由游泳、人物動作同駕駛參考

2026-12-15　接續[網上 3D 素材](ASSET-REFERENCES.md)同[下版清單](NEXT.md)。v0.11.0 已經 Blender 讀取 Quaternius Standard 動作，見[實際取樣同逐格比較](Walk-0.11/README.md)。下面係之前嘅選材同設計紀錄，其他參考唔代表已裝入遊戲。

## 米提河同恒河優先處理

玩家行入河、跳落水或離船入深水時自動游泳。兩區自由探索都要生效，恒河 100 米比賽獨立計。保留玩家原片 `swin.mp4` 做主角划手、換氣、踢腳嘅主要依據。

| 情況 | 下版效果 | v0.10.0 程式需注意 |
| --- | --- | --- |
| 走落岸邊 | 淺水企定就停步，行動先涉水。越過淺灘漸變至游泳。 | `main.gd` 嘅 `swim()` 淺水分支固定播行路。兩區嘅 `water_depth()` 主要按平面位置計，0.53 係切換門檻，唔代表實測水深。 |
| 跳落河或由船落水 | 按角色接觸水面嘅時刻入水，落水有水花，先浮起再按輸入轉姿。 | 目前用跳躍偏移量做門檻，落船同岸邊判定用唔同數值。要統一船邊、岸邊同橋底判定。 |
| 深水停低 | 自動踩水，面部露出水面，跟水流慢慢漂。 | 現有深水分支只播 `swim`。按相對水流嘅主動速度分辨踩水同前游，避免漂流變成不停划手。 |
| 前進、轉向、加速 | WASD 或方向鍵跟鏡頭方向，Shift 加速，轉向帶動肩膊同髖部，耐力不足轉慢游。 | 保留體力、污染同水流。划手頻率配合速度，音效同水花跟手入水嘅時間。 |
| 上岸或上船 | 斜坡直接涉水上岸，低岸先撐手再收膝，對準船邊按 F。橋面正常步行，橋下繼續游。 | 目前離水只短播 `recover`。用可到達嘅岸邊落腳點，分開碼頭頂、橋底水面、橋墩、梯級同實牆。 |

## 免費動作庫

| 來源 | 查到嘅免費內容 | 對應處理 |
| --- | --- | --- |
| [Quaternius Universal Animation Library](https://quaternius.itch.io/universal-animation-library) · [Standard 動作表](https://quaternius.com/assets/images/fullres/universalanimationlibrary/standard.jpg) | CC0。SWIM 有 IDLE THREADING 同 FWD。另有 DRIVING、SITTING 進出及交談、步行、跑、跳起及落地、蹲、互動、拾取、跪低修理同跳舞。 | 保留玩家原片動作，補踩水、乘客入座、司機姿勢、技工修理同街坊日常。表內嘅坐低起身只涵蓋基礎姿勢，要配合實際門框同車椅修動作。 |
| [Quaternius Universal Animation Library 2](https://quaternius.itch.io/universal-animation-library-2) · [Standard 動作表](https://quaternius.com/assets/images/fullres/universalanimationlibrary2/standard.jpg) | CC0 免費版有 42 段，包含 CLIMBUP 1M、WALK_CARRY、IDLE_TALKING_PHONE、IDLE_RAIL、SLIDE_START、SLIDE_LOOP、SLIDE_EXIT。 | 低岸攀爬只取撐起身體嘅後半段，另做水中抓岸。搬運工負重步行、等車講電話同火車跑酷亦有參考。 |
| [Godot 骨架轉移](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html) · [動畫混合](https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html) | 官方文件。要校準骨骼父子關係、靜止姿勢、比例同根節點。 | 先喺 Blender 對齊共用骨架，校手掌、腳掌同身體重心，再由助手接入現有 `Pipeline/retarget.py`、`cast.py` 同 Godot `motion.gd`。現有取樣器每段用 48 個樣本，留意循環接縫同單次動作結尾。移動由一處控制，避免位移加兩次。 |

只計免費 Standard 版。主角外觀同原裝八段動作參考優先。網上動作未計入角色動作完成數。影片、私人抽幀同連結原片嘅工程留喺本機。

## 人同車點樣配合

| 參考 | 值得採用嘅做法 |
| --- | --- |
| Sketchbook 嘅[入座](https://github.com/swift502/Sketchbook/blob/master/src/ts/characters/character_states/vehicles/EnteringVehicle.ts)、[離座](https://github.com/swift502/Sketchbook/blob/master/src/ts/characters/character_states/vehicles/ExitingVehicle.ts)同[車門](https://github.com/swift502/Sketchbook/blob/master/src/ts/vehicles/VehicleDoor.ts) | MIT，已封存嘅 Three.js 專案。參考左右側進出、司機乘客分座同開關門時序。喺 Godot 按車門、踏級、椅面同手握點分段對齊。 |
| [Entering Car](https://sketchfab.com/3d-models/entering-car-b6b753d6cba441a28254e5290eecd725) · [Exiting Car](https://sketchfab.com/3d-models/exiting-carfala-serio-youtube-07fcda9cba4d46db829af814f0bd6b70) | YourDaddy_kk、GUY 228。對照入座收腳同落車重心轉移。來源未釐清，僅觀察動作。 |
| LasquetiSpice 嘅[連司機行車循環](https://sketchfab.com/3d-models/animated-red-sports-car-with-driver-loop-b5c6d3ba98f344c09f56ffd7d0403888)同[騎電單車循環](https://sketchfab.com/3d-models/animated-supermodel-riding-motorcycle-loop-1895cfbdddb543e68331f51f95365aa9) | 對照座姿、手握軚盤同把手。按右軚的士、貨車踏級、嘟嘟車側開口、電單車跨座分別製作。人力車腳掌跟曲柄，騎手壓彎同停車落腳要獨立處理。 |
| [Rigacar 操作說明](https://digicreatures.net/articles/rigacar.html) · [Blender 4.x 維護分支](https://github.com/webbertakken/rigacar) · [避震器動畫](https://sketchfab.com/3d-models/hardware-strut-shock-absorber-78136802f6134f9992486672a6cbb6f7) | Rigacar 維護分支列明支援 Blender 4.0 至 4.4，外掛 GPLv3。參考輪軸、轉向、回彈同制動點頭。Socksthecat 嘅避震器供觀察行程。三輪車同兩輪車要按輪位獨立綁骨。行車時輪速、輪胎接地、側傾由物理驅動。 |

以上 Sketchfab 項目頁面均列 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。先作動作參考。若要改用檔案，須核查上游權利同實際下載包，保留作者、來源、授權及修改紀錄。

## 車輛物理同操控

- [Godot 官方 Truck Town](https://github.com/godotengine/godot-demo-projects/tree/master/3d/truck_town) 配合[控制器文件](https://docs.godotengine.org/en/stable/tutorials/inputs/controllers_gamepads_joysticks.html)。保留鍵盤操作，另做手掣類比油門、煞車、轉向死區同自訂按鍵。
- [Godot Easy Vehicle Physics](https://github.com/DAShoe1/Godot-Easy-Vehicle-Physics) 用 MIT 授權，作者列 Godot 4.2+。優先參考 simcade 示範嘅鍵盤回軚、反打輔助、循跡、ABS、自動波同懸吊。作者建議每秒至少 120 次物理更新，先評估近車分步計算成本，唔將整個城市改成同一頻率。
- [Godot Advanced Vehicle](https://github.com/Dechode/Godot-Advanced-Vehicle) 嘅 MIT 程式碼同 [Wolfe 車輛物理教學](https://lupine-vidya.itch.io/gdsim/devlog/677572/series-driving-simulator-workshop-mirror) 供研究抓地、側向力、傳動同載重。保留來源聲明，示範模型另計。按 [Godot VehicleBody3D 說明](https://docs.godotengine.org/en/stable/classes/class_vehiclebody3d.html) 嘅限制，同現有 `street.gd`、`fleet.gd` 逐輪受力整合，避免兩組驅動力重疊。

| 功能 | 鍵盤 | 建議手掣 |
| --- | --- | --- |
| 油門、煞車、停定後倒車 | W / S 或上下鍵 | RT / LT |
| 轉向 | A / D 或左右鍵 | 左搖桿 |
| 響號 | 空白鍵或 H | 按左搖桿 |
| 上落車、轉鏡頭 | F、C | Y、按右搖桿 |
| 手煞車，新增建議 | 駕車時左 Ctrl | B |

遊戲仍保留步行 Ctrl 蹲低、空白鍵跳躍同各小遊戲獨立輸入。手煞車同手掣對應屬建議，未實裝。
