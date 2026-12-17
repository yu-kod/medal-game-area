# 3D モデルの出典

`arcade/assets/models/` のモデルは Tripo Studio(ゆうさんの個人アカウント)で 2026-12-17 に生成した。
権利と利用条件は Tripo の有料プランの規約に従う。

| ファイル | 置き場所 | Tripo の model_id | 生成 |
|---|---|---|---|
| `arcade_stool.glb` | プッシャー各席の前の丸椅子 | `01a2824a-69ee-7daf-a0bd-80e6cc630779` | Text to Model, HD v3.1, PBR テクスチャ, 面数上限 8,000 |
| `arcade_cabinet.glb` | 隣の台(通路の両脇と奥) | `01a2824a-597d-7ee6-99a0-dc90fadddd29` | Text to Model, HD v3.1, PBR テクスチャ, 面数上限 20,000 |

## 取り込みの手順

1. Tripo で GLB に書き出す(丸椅子はテクスチャ 1024、筐体は 2048)
2. Tripo の GLB は `EXT_meshopt_compression` と `KHR_mesh_quantization` が必須拡張になっていて、
   Godot では読めない場合がある。gltf-transform で展開して、拡張の無い GLB にしてから置く
3. Godot のインポートでテクスチャが jpg として横に展開される。これもコミットする

## 向きと大きさ

- 書き出しは**高さ 1・底面中心が原点**に正規化されている。実寸は `PropModels.place()` が Spec の高さに合わせて拡縮する
- 筐体は**前面が +X**を向いて出てくる。`PropModels.TRIPO_FRONT_YAW` で -90° 回して +Z に揃える
- 当たり判定は持たせていない。見た目だけ
