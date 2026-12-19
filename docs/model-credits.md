# 3D モデルの出典

`arcade/assets/models/` のモデルは Tripo Studio(ゆうさんの個人アカウント)で 2026-12-17 に生成した。
権利と利用条件は Tripo の有料プランの規約に従う。

| ファイル | 置き場所 | Tripo の model_id | 生成 |
|---|---|---|---|
| `arcade_stool.glb` | プッシャー各席の前の丸椅子 | `01a2824a-69ee-7daf-a0bd-80e6cc630779` | Text to Model, HD v3.1, PBR テクスチャ, 面数上限 8,000 |
| `arcade_cabinet.glb` | 隣の台(通路の両脇と奥) | `01a2824a-597d-7ee6-99a0-dc90fadddd29` | Text to Model, HD v3.1, PBR テクスチャ, 面数上限 20,000 |
| `medal_lender.glb` | 左右の壁際のメダル貸機 | `01a2828f-ba24-7f12-9511-d23c23d84b18` | Text to Model, HD v3.1, PBR テクスチャ, 面数上限 15,000 |
| `medal_cup.glb` | 各席の受け皿の右脇の棚 | `01a28293-cb89-74a0-9481-be1e488e4634` | Text to Model, HD v3.1, PBR テクスチャ, 面数上限 5,000 |
| `pusher_front_panel.glb` | プッシャー筐体の受け皿より下の前面(2026-12-19 に印刷アート調で作り直し) | `01a28e43-ccfa-72a8-8c84-a592c2aec944` | Text to Model, HD v3.1, PBR テクスチャ, 面数上限 10,000 |
| `tower_topper.glb` | 島の中央塔の冠の上 | `01a283f2-fa04-7a8b-8d89-5897f36f755a` | Text to Model, HD v3.1, PBR テクスチャ, 面数上限 15,000 |
| `medal.glb` | メダル 1 枚(描画メッシュと法線マップ) | `01a28dba-4ab1-7ae2-a005-d2c9e891ab0e` | Text to Model, HD v3.1, PBR テクスチャ, 面数上限 500 → gltf-transform simplify で 246 三角形 |
| `pusher_glass_side_panel.glb` | ガラスの左右のパネル(左は鏡像。2026-12-19 に印刷アート調で作り直し) | `01a28e43-bf07-75c6-b4f6-5dfd3b865439` | Text to Model, HD v3.1, PBR テクスチャ, 面数上限 8,000 |
| `backboard_crest.glb` | 抽選画面の上、天板までの飾り(金の枠・歯車・電球) | `01a28e43-88e9-7d0e-8100-c002a0b568f6` | Text to Model, HD v3.1, PBR テクスチャ, 面数上限 15,000 |
| `medal_counter.glb` | 貸機の隣のメダル計数機 | `01a283f2-f9eb-7b36-a654-4ea7d06fdfae` | Text to Model, HD v3.1, PBR テクスチャ, 面数上限 15,000 |

メダルカップは 1 回目(「半透明の青いカップ」で指示)が、側面にメダルの凹凸が焼き込まれた
暗い塊になったので作り直した。**Tripo に「半透明」を頼むと中身を表面に描こうとする。**
不透明・無地の壁・中身は縁より上だけ、と書くと素直に出る。

## 取り込みの手順

1. Tripo で GLB に書き出す(丸椅子はテクスチャ 1024、筐体は 2048)
2. Tripo の GLB は `EXT_meshopt_compression` と `KHR_mesh_quantization` が必須拡張になっていて、
   Godot では読めない場合がある。gltf-transform で展開して、拡張の無い GLB にしてから置く
3. Godot のインポートでテクスチャが jpg として横に展開される。これもコミットする

## 向きと大きさ

- 書き出しは**高さ 1・底面中心が原点**に正規化されている。実寸は `PropModels.place()` が Spec の高さに合わせて拡縮する
- 筐体と貸機は**前面が +X**を向いて出てくる(Tripo の書き出しはこの向きが基本らしい)。`PropModels.TRIPO_FRONT_YAW` で -90° 回して +Z に揃える
- 前面パネルは「薄い板」と頼んでも箱状で出てきた。`PropModels.fit()` で筐体の前面の箱に軸ごとに合わせて潰している
- メダルは 1 枚 300 三角形以下(`medal_geometry_test.gd`)。Tripo の下限は 500 面なので、
  `gltf-transform simplify --ratio 0.25 --error 0.03` で間引いてから置く。色は Tripo のテクスチャが暗いので使わず、法線マップだけ借りる
- 当たり判定は持たせていない。見た目だけ
