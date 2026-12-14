# 主角行路逐格比較　v0.11.0

![Godot 主角側面同正面慢播](walk.gif)

**同一次步行，左邊側面，右邊正面。** 呢段係 Godot 4.7.2 喺 Linux OpenGL Compatibility 渲染嘅主角。24 格／秒慢播，一個循環 47 張獨立畫面，正常速度用 0.80 秒行 1.32 米。灰底係檢查動作用嘅獨立場景。下面兩張格仔圖保留接返開頭嘅第 48 格，逐行由左至右，編號 0 至 47。

## 判斷

舊版腳撐地嗰段仲向前滑，後腳離地時膝頭屈得少，雙手又貼住身。原片後段靠近鏡頭，部分腳掌出咗畫面。今次逐格睇過本機 145 格步行片，改用第 32 至 60 格做循環，保留上身節奏。喺 Blender 用公開動作校準擺手同過腳，改腳跟落地同腳尖推離嘅權重。Godot 改正關節旋轉順序，按行過嘅距離推進步幅。

| 平地行路量度 | v0.10.0 | v0.11.0 |
| --- | ---: | ---: |
| 腳跟或腳尖最深穿地 | 33.1 mm | 小於 0.1 mm |
| 兩腳同時離地時，最低探點離地最高值 | 82.0 mm（第 19 格） | 6.5 mm（第 46 格） |
| 承重期間腳踝水平漂移中位數，兩側分列 | 43.75 / 48.39 mm | 兩側均小於 0.01 mm |
| 膝關節屈曲範圍 | 1.8° 至 28.0° | 4.4° 至 62.2° |
| 單次取樣最大關節角度差 | 21.9° | 13.0° |
| 手腕相對角色根節點嘅前後行程 | 10.1 / 9.1 cm | 21.2 / 23.4 cm |

**仍有問題。** 新版第 46 格仍有約 6.5 mm 空隙。量度用腳跟同前掌兩個骨架探點，鞋底外形、落斜、轉身、起步、停步同跑步過渡都可能有其他誤差。數據只代表固定速度平地循環。遊戲 Windows 版未試玩。

## 同網上公開動作比較

[Quaternius Universal Animation Library Standard](https://quaternius.itch.io/universal-animation-library) 嘅 [CC0 檔案版本](https://github.com/J-Ponzo/gltf-universal-animation-library/tree/e24c23cf2a1323488a3faa226ea7ea21f644b73e) 經 Blender 取樣。兩條參考都係每循環 1.33 秒，身高、節奏及骨架比例同主角有差別。參考用髖部做手腕基準，遊戲用角色根節點。數值用嚟比較趨勢。

| 動作 | 最深屈膝 | 兩側手腕前後行程 | 取捨 |
| --- | ---: | ---: | --- |
| Walk_Loop | 87.3° | 36.3 / 37.9 cm | 參考離地收腿，縮細大幅擺臂 |
| Walk_Formal_Loop | 88.9° | 8.2 / 13.1 cm | 參考收斂手勢，分配俾部分正裝 NPC |
| 旅客 v0.11 | 62.2° | 21.2 / 23.4 cm | 保留背囊旅客較自然嘅中等擺幅 |

[Epic Game Animation Sample](https://dev.epicgames.com/documentation/en-us/unreal-engine/game-animation-sample-project-in-unreal-engine) 示範用動作搜尋處理起步、轉向同跨障礙。[Ubisoft La Forge](https://www.ubisoft.com/en-us/studio/laforge/news/3NWqwcMU9lMfumgfPAEfka/learned-motion-matching) 介紹按姿勢同預測路徑選擇動作。今版按移動距離、支撐腳同速度混合已有片段，未加入完整 Motion Matching。下一步係量 90°、180° 急轉同停步時嘅支撐腳偏移。車輛座位同操控參考見[動作來源](../MOTION-REFERENCES.md)。

## 正面同側面原格

![正面逐格](front.jpg)

![側面逐格](side.jpg)

## 重做量度

[舊版數據](before.csv) · [新版數據](after.csv) · [取樣程式](../../Pipeline/audit_walk.gd) · [統計程式](../../Pipeline/compare_walk.py)

兩版各按原有步速同行距，先預行一個循環。只計連續兩格腳底支撐權重都高過 0.8 嘅腳踝 XZ 位移，每邊舊版有 24 / 23 對，新版各 20 對。兩版承重窗口同速度唔同，漂移係每對樣本嘅數值。角度差檢查上臂、手肘、大腿、膝同足踝嘅局部旋轉。絕對座標以米計，腳跟及前掌高度以毫米計。從倉庫根目錄執行以下指令，Godot 取樣需用對應版本嘅遊戲資產同腳本。舊版速度 2.84，步幅 2.149，混合值 1.0792。

```sh
python Pipeline/compare_walk.py
godot --headless --path Godot --script ../Pipeline/audit_walk.gd -- /tmp/traveller 1.32 1.65 1
```

## 同類遊戲嘅劇情點樣影響玩法

| 公開作品簡介 | 可取嘅設計 | 《街坊放映會》嘅做法 |
| --- | --- | --- |
| [Sleeping Dogs](https://store.steampowered.com/app/307690/) | 人物關係同責任互相拉扯 | 導演想公開放映，製片想買斷。交卷後，下一次追逐會經茶檔或 One BKC |
| [GTA V](https://store.steampowered.com/app/271590/) | 幾個人各有目的，一次決定牽動下一場 | 同一名旅客喺飯盒發現菲林，工場沖片會為拍戲加 18 秒，加演會改變尾班車後嘅交收地點 |
| [Yakuza 0](https://store.steampowered.com/app/638970/) | 日常小事同市內活動變成支線 | 速遞多送一程會改變的士客嘅目的地，幫佢買茶就會影響環城時間 |

以上比較依據發行商公開介紹同玩法結構。任務、角色同對白屬於呢個原創故事。可以跳章，只有完成行程先寫入新結果，重玩會更新該章嘅選擇。
