# 《印度旅行模擬器》3D 素材參考

2026-12-15　對應 [v0.10.0 後續工作](NEXT.md)。v0.11.0 已將 [11 件 Poly Haven 物件](Credits-0.11.txt) 下載到本機，經 Blender 整理後匯入 Godot。下面係原始選材建議，其他候選未隨包加入。遊戲保留一位未命名美國旅客，所有新增人物只用於 NPC。主角外觀同玩家提供嘅人物及動作影片繼續做首要依據。

另見[自由游泳、人物動作、車輛動畫及駕駛操作來源](MOTION-REFERENCES.md)。

## 先用三個遊戲場景決定細節

1. **Arun 嘅茶檔，地段 0**　顧客企喺櫃外，店主轉身打開銅茶桶、遞杯，司機架車停喺路旁。先對準手、龍頭、杯口同視線。檔主摸開嘅金屬邊位偏亮，污漬集中喺滴水位。塑膠櫈留一隻俾等客嘅司機，行人仍可穿過。
2. **BKC 大堂**　Viren 嘅西裝領、肩縫同袖口要承受到近鏡。Nita 拎袋、按升降機時有自己嘅重心。Kavya 蹲低協助傷者時，白袍下襬要分開避過膝頭。保留每人嘅面型、髮線、衣着同身形差異。
3. **Sion 車站同鐵路旁**　Lata 上車時提起紗麗，Noor 留出車門落客位置。車廂扶手、座位、門框同角色手腳依同一尺度設計。舊區樓上嘅晾衫通道、地面送貨位同路邊茶檔要互相配合，單一屋仔唔好複製成整條街。

## 人體、表情同服裝

| 來源 | 可以參考或改製嘅內容 | 使用範圍 |
| --- | --- | --- |
| [Renderpeople 免費真人掃描](https://renderpeople.com/free-3d-people/) | Rigged People 有蒙皮骨架，適合睇肩膊、手指同服裝厚度。Posed People 適合對照站姿。 | 本項目只作視覺參考。[條款第 4 節](https://renderpeople.com/general-terms-and-conditions/) 容許遊戲即時渲染，但限制原檔、改件再分發及可輕易抽取嘅資料。唔放入公開倉庫。 |
| [MakeHuman 核心人體](https://static.makehumancommunity.org/about/license.html) · [Blender MPFB](https://static.makehumancommunity.org/mpfb.html) | 沿用現有 hm08 身體拓撲，按影片分開改眼窩、鼻翼、耳廓、下頜、手形同體態。 | 核心資產 CC0。工具程式碼同第三方包另計。 |
| [CutOff3D 印度女性皮膚](https://static.makehumancommunity.org/assets/assetpacks/skins01.html) | cutoff3d_indian_female_enhanced 同 cutoff3d_indian_female_skin 供比較色澤同皮膚細節，屬材質貼圖。 | 兩項均列 CC0。先對 UV，唔用同一塊面覆蓋成批 NPC。 |
| [Margaret Toigo 男女西裝](https://static.makehumancommunity.org/assets/assetpacks/suits01.html) | 男款 toigo_male_suit_tie_and_jacket、女款 toigo_female_suit_2。改肩寬、領片、袖窿同褲腳。 | 呢兩項列 CC0。再按個人骨架做權重。 |
| [Mika Suominen 面部形態](https://static.makehumancommunity.org/assets/assetpacks/faceunits01.html) | 對照眨眼、口角、眼眉變形嘅拆法。 | 紹介頁未見獨立授權，先只參考表情設計。 |

現有 `Pipeline/outfitter.py` 讀入 OBJ 時只取面嘅頂點索引，`Pipeline/surface.py` 另做投影。套用皮膚前，要喺 Blender 保留每個面角嘅 UV 索引，處理耳後、頸、手腕接縫，再將表面烘焙到對應角色。衣服要有內外襟、袖口厚度同關節摺位。髮線同散髮用分束髮片，避免成個頭一塊光滑外殼。

## 印度角色、交通同街景

以下 22 項喺 Sketchfab 個別作品資料均標示可下載及 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。點名稱去原作。面數同動畫段數取自平台 faceCount 及 animationCount。零段表示平台無列動畫。有片段亦未確認骨架、表情形態、動作種類或來源權利。未確認嘅檔案只作參考。

### NPC

| 原作 | 作者 | 面數 | 動畫 | 配對及注意事項 |
| --- | --- | ---: | ---: | --- |
| [Indian Police Man](https://sketchfab.com/3d-models/indian-police-man-43814ac9155b4cb08e1fecdebc7511ae) | ayushcodemate | 172,703 | 2 | Arvind 同 Asha 嘅領口、肩章同腰帶層次。作者提及面部形態，另有其他版本。兩人按各自原片重做。 |
| [Navy-Clad Doctor](https://sketchfab.com/3d-models/navy-clad-doctor-6163c3919b8e47ba8aedfb09e6bd615e) | restore50 | 297,812 | 0 | Kavya 嘅白袍、深藍工作服、聽診器同筆記板。只取服裝分層。 |
| [Indian Man in suit](https://sketchfab.com/3d-models/indian-man-in-suit-985dd9756d89464b9380414b5b12d8aa) | Nodeaxis Interactive | 78,492 | 1 | Viren 嘅西裝合身度同抬臂時袖口位置。 |
| [Indian Office Woman](https://sketchfab.com/3d-models/indian-office-woman-e6c60cafd33c4d54b0b840c4146ed244) | Nodeaxis Interactive | 105,608 | 1 | Nita 嘅通勤姿態、肩頸同手臂自然間距。 |
| [indian woman in traditional saree outfit](https://sketchfab.com/3d-models/indian-woman-in-traditional-saree-outfit-895a6682c82245058f408da36a80cb75) | abhiaimer | 170,946 | 0 | Lata 嘅紗麗斜披、腰摺、腳踝同裙腳活動空間。 |
| [Sareewoman](https://sketchfab.com/3d-models/sareewoman-c28105203127478b8e26ad0474083367) | dk8026854 | 196,395 | 1 | Preeti 同 Rina 嘅披肩方向同手鐲層次，各自有獨立髮型同配色。 |
| [Indian Man In Dhoti](https://sketchfab.com/3d-models/indian-man-in-dhoti-54b9e050d0d6424b848a04bec02a85d0) | anandmohan662 | 21,604 | 0 | 河岸訪客嘅 dhoti 包裹方式，另做跨步、蹲坐同濕布形變。 |
| [Indian Old man walking](https://sketchfab.com/3d-models/indian-old-man-walking-e70a140ad4334c2e8648ac78d61545b3) | anandmohan662 | 10,617 | 1 | 長者步姿。用腳跟着地、重心轉移同擺臂幅度設計動作。 |

### 載具同鐵路

| 原作 | 作者 | 面數 | 動畫 | 配對及注意事項 |
| --- | --- | ---: | ---: | --- |
| [Indian Auto Rickshaw, Ahmedabad, Gujarat, India](https://sketchfab.com/3d-models/indian-auto-rickshaw-ahmedabad-gujarat-india-9075b08e08b149f099f601c3a239cfa1) | Doron Altaratz | 116,743 | 0 | Ahmedabad 實地 LiDAR 掃描。留意頂篷、車身磨損同輪拱比例。掃描連街面，孟買版要另做黃黑外觀、內櫳同活動件。 |
| [Auto Rickshaw](https://sketchfab.com/3d-models/auto-rickshaw-751ab956e2ff47b481cb31e84b82b904) | Sai | 234,329 | 0 | 對照三輪車骨架同側面開口。作者稱可綁骨，平台 GLB 列出零張貼圖。 |
| [Omni car taxi mumbai taxi Kali pili fts 3d](https://sketchfab.com/3d-models/omni-car-taxi-mumbai-taxi-kali-pili-fts-3d-f40f5ac7d9a540ddb68813b490e617d3) | Sunny khude 3d model | 15,000 | 0 | 孟買黃黑小型的士嘅比例。只參考外形，原始來源待查。 |
| [Indian Truck · Tata SE Lorry 3D Model](https://sketchfab.com/3d-models/indian-truck-tata-se-lorry-3d-model-b86c47f6a28347b3a942e33dae1af6f5) | apv004 | 18,560 | 0 | 貨車駕駛室高度、貨斗同輪距。另做原創標誌，平台 GLB 列出零張貼圖。 |
| [MUMBAI Local Train (modified) Passenger Coach](https://sketchfab.com/3d-models/mumbai-local-train-modified-passenger-coach-8503eba663b143a7a4ebf4d005e825c4) | Bhaktraj | 470,717 | 0 | 孟買市郊車廂嘅橫座、欄杆同門位。標題指係改件，先查上游授權。 |
| [Indian railway Seane Scan to Lowpoly](https://sketchfab.com/3d-models/indian-railway-seane-scan-to-lowpoly-7e45f32f6c33433eb3ae2b4621996f73) | keyframesvisual | 24,289 | 0 | 路堤高度、架空電纜同軌旁植被，按現有線形另排。 |

### 街舖、食物、街道同植物

| 原作 | 作者 | 面數 | 動畫 | 配對及注意事項 |
| --- | --- | ---: | ---: | --- |
| [Mumbai Dharavi Slum Street – 3D Environment](https://sketchfab.com/3d-models/mumbai-dharavi-slum-street-3d-environment-ecfa10b56ff84449bf93e1a3590d558c) | Sagar Modi | 758,564 | 0 | Dharavi 單棟街屋場景。參考一樓退台、鐵皮雨簷、水桶、電線同晾衫空間。屬創作場景，唔當實測地圖。 |
| [Indian house blue door](https://sketchfab.com/3d-models/indian-house-blue-door-4bf8649093a7454194bd0fba046dffac) | nayan pachori | 54,238 | 0 | 舊住宅木門嘅門框深度、門閂、鉸位同甩油範圍。 |
| [Thela street food stall](https://sketchfab.com/3d-models/thela-street-food-stall-9407e18db7404bd5855707dd12ecd149) | anandmohan662 | 72,916 | 0 | 手推檔輪軸、頂篷支柱、玻璃櫃高度。按攤檔用途配器具。 |
| [Bhelpuri Shop By Ajay ·indian local shop](https://sketchfab.com/3d-models/bhelpuri-shop-by-ajay-indian-local-shop-b8449c559da9434fbcdfcfcc92a5a082) | AJAY | 14,372 | 1 | Bhel puri 檔嘅層架、玻璃罐同手寫招牌位置。另畫本地店招。 |
| [Vintage Copper Tea Boiler (Indian Style)](https://sketchfab.com/3d-models/vintage-copper-tea-boiler-indian-style-93f52b0eba8a42aea3bba2c67be1bfdf) | Praveen Kumar | 6,820 | 0 | 茶桶龍頭、銅片接縫、銅綠同使用痕跡。拆出壺蓋同開關。 |
| [Indian Street Food Vada Pav 3D Asset](https://sketchfab.com/3d-models/indian-street-food-vada-pav-3d-asset-25f62116f7e848348daffab7c01b941d) | Tushar Khairnar | 60,000 | 0 | Vada Pav 小食挑戰。原件適合近鏡參考，遠處減面，食物分完整、咬開兩個狀態。 |
| [Indian post box old ( FREE )](https://sketchfab.com/3d-models/indian-post-box-old-free-c38f8da07f09440095dd5ddd059d5b72) | Ajay S Anil | 1,190 | 0 | 郵筒放喺地段 35 速遞舖附近，保留投信口高度同底座磨耗。 |
| [Big banyan tree 3d model free](https://sketchfab.com/3d-models/big-banyan-tree-3d-model-free-730023dc312a45668e0734bf6c66c265) | iGauravRajput | 261,687 | 0 | 榕樹板根、氣根同樹冠。近景重做氣根分叉，分開葉叢同樹幹，遠景簡化。 |

## 可喺 Blender 改製嘅街道物件

[Poly Haven 資產授權](https://polyhaven.com/license) 為 CC0，容許改製、商用及再分發資產。網站預覽同網頁文字另計。以下係模型庫列出嘅 polycount，唔等於遊戲匯出後三角面數。

| 物件 | 作者 | 面數 | 放置同用途 |
| --- | --- | ---: | --- |
| [Plastic Monobloc Chair 01](https://polyhaven.com/a/plastic_monobloc_chair_01) | Kuutti Siitonen | 3,356 | Arun 檔口。按座高定坐姿，疊椅留喺牆邊。 |
| [Brass Pot 01](https://polyhaven.com/a/brass_pot_01) | Rico Cilliers | 3,760 | 香料舖秤台旁，近把手同壺底有唔同光澤。 |
| [Plastic Thermos](https://polyhaven.com/a/plastic_thermos) | PierreB3D | 5,514 | 檔主工作枱後方，跟住補茶動作擺放。 |
| [Ceiling Fan](https://polyhaven.com/a/ceiling_fan) | Ulan Cabanilla | 16,356 | 裁縫店頂。拆扇葉轉軸，避開招牌同門框。 |
| [Rollershutter Door](https://polyhaven.com/a/rollershutter_door) | MP | 1,104 | 收舖時落閘。捲閘高度同實體通道同步。 |
| [Modular Electric Cables](https://polyhaven.com/a/modular_electric_cables) | Kuutti Siitonen | 42,078 | 由簷篷去電箱，按錨點做自然垂弧，唔好每棟都一樣。 |
| [Plastic Crate 01](https://polyhaven.com/a/plastic_crate_01) | PierreB3D | 18,320 | 雜貨舖送貨口，依貨量改堆疊位置。 |
| [Cardboard Box 01](https://polyhaven.com/a/cardboard_box_01) | Rahul Chaudhary | 16,952 | 速遞舖取件區，用唔同封箱膠紙同角位壓痕。 |
| [Hand Truck](https://polyhaven.com/a/hand_truck) | Mutanzom3D | 13,220 | Amit 送貨，按握柄位置做手部接觸。 |
| [Metal Tool Chest](https://polyhaven.com/a/metal_tool_chest) | Yann Kervran, John Hutcheson | 14,576 | 維修工場，抽屜朝向工作面。 |
| [Old Tyre](https://polyhaven.com/a/old_tyre) | MP | 2,880 | 維修工場換胎位，胎紋方向同受壓位要合理。 |
| [Cement Bag](https://polyhaven.com/a/cement_bag) | PierreB3D | 844 | 只擺喺施工位置，底層壓扁。 |
| [Metal Office Desk](https://polyhaven.com/a/metal_office_desk) | Ulan Cabanilla | 6,898 | BKC 大堂後勤同保安室。 |
| [Modular Street Seating](https://polyhaven.com/a/modular_street_seating) | Stuart Attenborrow | 25,156 | BKC 入口同有樹蔭嘅行人路，留起身同通行空間。 |
| [Planter Pot Clay](https://polyhaven.com/a/planter_pot_clay) | Amal Kumar | 3,080 | 陶器舖門口、露台花圃，對應植株尺寸。 |

## 下次 GEN 使用流程

- 真人參考、商業掃描同來源未清楚嘅改作，保留公開連結。唔將私人影片、抽幀或外部受限原檔放到 GitHub。
- 擬採用原模型或貼圖時，先核實實際下載包同上游權利，記錄作者、原作連結、授權、下載日期及改動。CC BY 作品要喺隨遊戲附送嘅鳴謝清單署名、附作品及授權連結、交代修改，保留原有權利標示。品牌、肖像等另查。可用 [ambientCG](https://docs.ambientcg.com/license/) 嘅 CC0 材質補路面及牆身。
- 所有立體資產先入 Blender。按米統一比例，拆可動件，處理拓撲、UV、法線、粗糙度、遠近版本、原點及碰撞外形。再由助手整合至 Godot 4。角色保留共用骨架同個別面貌，NPC 每人至少 11 個動作，主角至少 17 個。參考頁嘅動畫段數唔計入現有遊戲進度。
- 將模型按實際用途分配。近鏡主物件保留輪廓同接觸面，街上大量出現嘅物件先烘焙小細節，減少材質數同過大貼圖。避免同一份門面、污漬或一組道具喺相鄰街舖重複。
