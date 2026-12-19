class_name PusherSpec
extends RefCounted

## プッシャー台 1 台ぶんの寸法。
##
## 座標系: +x = 右、+y = 上、+z = プレイヤー側(手前)。全長は実寸の 10 倍スケール。
##
## 「フィールド」節の値は phase0-pusher で 5 分間の耐久試験に合格した組み合わせで、
## 押し出し機構が成立する条件そのもの。理由が無いのに動かすと台が止まる。
## 実測で判明した成立条件は 4 つ:
##   1. 上段後方は壁の高さまでの固定壁(DECK_Y_TOP)。庇では 2 層目が支えを失う
##   2. 投入は上段の最後方、壁のすぐ手前(CHUTE_Z)。中央に落とすと山に積むだけ
##   3. 投入そのものが動力源。「満ちたら止める」設計にすると台も止まる
##   4. 横穴は盤の可動域より手前だけ。可動域の脇に開けると延々とこぼれる

# --- フィールド(検証済み。触らない) ---

## 側壁の内面。盤面の見える横幅はここで決まる。
## 上段も下段もこの 1 本で通す。片方だけ外へ出すと段差ができて別の台に見える。
const FIELD_HALF_WIDTH := 1.78
## 上段でメダルが載れる範囲。プッシャー盤の縁の内側。
const FLOOR_HALF_WIDTH := 1.70

## 下段の側壁の内面。**上段と同じ位置**。
##
## プレイヤーから見える盤面の横幅は上下段で変わらない。壁を外へ張り出させると
## 盤の最後退位置に段差ができて、そこから下段が始まるように見えてしまう。
##
## 下段が少し広いのは、壁に開けた横穴の奥行きぶんだけメダルの行き場が
## 横に広がるから。壁そのものの位置は上段と同じ。
const LOWER_HALF_WIDTH := FIELD_HALF_WIDTH

const FLOOR_Y := 0.0

const WALL_TOP_Y := 1.6
const WALL_BOTTOM_Y := -2.2

# --- 盤面の奥行き ---
#
# メダル直径(0.25)を単位に決める。実機の盤面はこの比率で「縦長」に見える。
#   上段(プッシャー盤の上)   5 枚 = 125mm  浅い棚
#   下段(盤の前〜前端)      20 枚 = 500mm  こちらが主戦場
# フィールド幅 400mm に対して盤面の奥行きが 625mm になり、奥に長い盤面になる。
#
# 定数は依存順に並べてある。GDScript は前方参照した定数を解決しないので、
# ここの順番を入れ替えると読み込みに失敗する。
const UPPER_STAGE_DEPTH := 1.25
const LOWER_STAGE_DEPTH := 3.75

## ストローク = 上段ステージが前へ出てくる幅。
## 1 往復あたりの押し出し量そのものなので、還元率を決める第一のつまみ(設計書 5 章)。
const PUSHER_STROKE := 1.00

## 後方デッキの奥行き。
## 盤は最後退時に DECK_Z_FRONT から (ストローク + 0.10) だけ後ろへ引くので、
## デッキがそれより浅いと盤の後端が後壁を突き抜ける。必ずストロークに追従させる。
const DECK_DEPTH := PUSHER_STROKE + 0.30

## 前端。ここを越えたメダルが払い出しになる。
## プッシャー前面からの距離が還元率を直接左右する(設計書 5 章)。
const FLOOR_Z_FRONT := 1.60
## 上段と下段の境目。プッシャー盤の前面(最後退時)。
const PUSHER_Z_FRONT_HOME := FLOOR_Z_FRONT - LOWER_STAGE_DEPTH
## 上段の後壁。
const DECK_Z_FRONT := PUSHER_Z_FRONT_HOME - UPPER_STAGE_DEPTH
const FLOOR_Z_BACK := DECK_Z_FRONT - DECK_DEPTH
## 盤の後端。ストローク分だけ前へ出ても後方デッキの下から抜けない位置に置く。
## 抜けると盤の後ろに穴が開き、メダルが台の底へ落ちる。
const PUSHER_Z_REAR_HOME := DECK_Z_FRONT - PUSHER_STROKE - 0.10
const PUSHER_DEPTH := PUSHER_Z_FRONT_HOME - PUSHER_Z_REAR_HOME

# --- プッシャー盤(検証済み。触らない) ---

## 側壁ぎりぎりまで広げる。残る隙間 0.03 はメダル直径よりはるかに狭く、落ちない。
##
## 盤を細くして脇をガードで塞ぐ作りにすると、上段だけ見える幅が狭くなり、
## 下段との境目に段差ができる。実機の盤面は上下段で同じ幅に見えるので、
## 盤のほうを壁いっぱいまで広げてガードを無くす。
const PUSHER_HALF_WIDTH := FIELD_HALF_WIDTH - 0.03
const PUSHER_TOP_Y := 0.50
## 往復周期。重力をスケールに合わせたので、この秒数はそのまま実時間。
## ゆっくり動く台のほうが、山が崩れる様子を目で追える。
## (重力 9.8 のままだった頃の 2.0 は、実時間では 0.63 秒/往復という別物だった)
const PUSHER_CYCLE_SEC := 3.0
## 席ごとの往復周期の癖(#62、設計書 5 章の台ごとのパラメータ)。PUSHER_CYCLE_SEC に掛ける。
## 0 番は実測で合格した値そのもの。ほかは ±10% 以内で、隣どうしが必ず違う並びにしてある。
## 乱数にしないのは、同じ店の同じ台はいつ来ても同じ癖だから。画面には出さない。
## 実測(--demo --seconds=240、各 1 回): 0 番 1.00 → 還元 29% / 横穴 119、
## 1 番 0.92 → 15% / 154、4 番 1.09 → 28% / 143。速い台ほど横にこぼす。崩れや逸脱は出なかった。
const SEAT_CYCLE_SCALE: Array[float] = [1.00, 0.92, 1.07, 0.96, 1.09, 0.94]
## 前進開始フレームに強制的に起こす、プッシャー前方の範囲(設計書 4.4)。
## 下段が深くなったぶん、押した影響が届く範囲も伸びる。
const WAKE_DEPTH := 1.8

# --- サイドガード ---
# 落とし穴を下段だけに限る壁。実機も上段はぐるりと囲われていて、
# 横に落ちるのは前へ出たあとの下段の左右だけ。
#
# これが無いと、プッシャー盤の脇の長い区間で山が延々と横へこぼれ続け、
# 払い出しに対してサイド落下が 3 倍近くになる(実測 払出 5 : 側落 13)。
# 設計書 5 章の「壁のガイド形状」にあたる、還元率を決める形状パラメータ。

## 盤面を囲う壁の内面。上段も下段もここで同じ。
## プレイヤーから見える盤面の横幅は、奥から前端まで変わらない。
const WALL_X_INNER := FIELD_HALF_WIDTH

# --- 横穴(アウトゾーン) ---
#
# プッシャーゲームの三大障害物のひとつで、メダルが減る最大の原因。
# 床の縁と壁のあいだの隙間ではなく、**壁そのものに開けた穴**にする。
# 落ちたメダルは壁の裏の回収路へ入り、プレイヤーからは見えない。
#
# 穴の始まりはプッシャー盤が最も手前まで出てきた位置。
# それより奥は盤の可動域なので、穴を開けると盤の脇からこぼれ続ける。

## 穴が始まる奥行き = 盤の最前進位置。これより奥は盤の可動域。
const OUT_Z_BACK := PUSHER_Z_FRONT_HOME + PUSHER_STROKE
## 穴が終わる奥行き。**下段の前端まで開ける。ここは変えない。**
##
## 横穴を短くすれば払い出しは増えるが、それは実機の作りではない。
## 落ちる量の調整は、うろこねじ(SCREW_*)と前端の坂(EDGE_*)でやること。
## この 2 つが実機で店が触る「フィールド設定」であって、横穴の長さではない。
const OUT_Z_FRONT := FLOOR_Z_FRONT
## 穴の高さ。還元率を決める最大のつまみ(設計書 5 章)。
##
## メダル直径の 1.3 倍(0.32)まで開けると、立ったメダルも重なったメダルも
## まとめて吸い込まれ、横穴 140 : 払い出し 35 という渋さになった。
## 直径の 0.8 倍にして、寝たメダルが 1 枚ずつ入る程度に絞る。
const OUT_HEIGHT := 0.20

## 詰まり防止の庇。穴の上端から盤面側へ張り出す板。
## これが無いと穴の口でメダルが立って橋を架け、穴が塞がる。
## 深く出すほど穴の口が奥まって、横へ落ちにくくなる。
const OUT_HOOD_DEPTH := 0.32
const OUT_HOOD_THICKNESS := 0.05

## 壁の裏の回収路。ここへ落ちたメダルは店の回収箱行き。
const OUT_CHUTE_HALF_WIDTH := 0.55
const OUT_SINK_Y_TOP := -0.15
const OUT_SINK_Y_BOTTOM := -1.60

# --- エッジ(坂) ---
#
# プッシャーゲームの三大障害物のひとつ。前端に設けた坂で、
# メダルを手前へ落としにくくする最後の関門。
# 坂が切れている箇所は「スポット」と呼ばれ、そこだけメダルが落ちやすい。
#
# 横穴・ねじと並んで、店が物理的に設定する「フィールド設定」の要。
# 還元率はここで決まるのであって、乱数では決まらない(設計書 5 章)。

const EDGE_DEPTH := 0.22
## 実機の坂は数 mm。**払い出し量を決める主なつまみのひとつ。**
##
## メダル直径(0.25)に対して:
##   0.050  下段が詰まっていても越えられない。払い出し 0
##   0.035  横穴が全長で開いていると払い出し 3 : 横穴 260
##   0.012  現在値。1.2mm 相当の、乗り越えられる段差
## 落ちる量を絞りたいならここを上げる。緩めたいなら 0 にして坂を無くす。
##   0      坂そのものを作らない ← 現在値
##
## **板の坂は使わない。** 後端で厚みが 0 になる楔なので、先端がナイフエッジになり、
## メダルが乗り上げる前にすり抜ける。前端の関門は下のねじで作る。
const EDGE_HEIGHT := 0.0

## 前端の関門をねじで作る。
##
## 球は薄い楔と違って接触が安定し、メダルが必ず乗り上げてから越える。
## 実機でも前端にネジを打って調整する台がある。
## EDGE_SPOTS の位置だけねじを抜く。そこがこの台の「落ちる場所」になる。
const EDGE_SCREW_INSET := 0.11
const EDGE_SCREW_SPACING := 0.16
const EDGE_SCREW_RADIUS := 0.045
## 0 にすると前端に何も置かない。上げるほど払い出しが減る。
## いまは前端では絞らず、盤面全体のうろこねじのほうで絞っている。
const EDGE_SCREW_HEIGHT := 0.0
## スポットの中心 x と幅。台ごとの個体差になる部分で、
## プレイヤーはここを見て台を選ぶ(設計書 3 章の「目利き」)。
const EDGE_SPOTS: Array[float] = [-0.92, 0.38]
const EDGE_SPOT_WIDTH := 0.60

# --- うろこねじ ---
#
# 三大障害物のひとつ。盤面の底に出したネジの凹凸で、メダルを重ならせて
# うろこ状にする。実機の盤面が平らに敷き詰まって見えないのはこれのせい。
# 店によっては入れていない台もある。

## 実機のネジは直径 25mm のメダルに対して 1mm ほどしか出ていない。
##
## ここを大きくすると盤面の絨毯が引っかかって動かなくなり、
## プッシャーが押しても山が前へ滑らず、手前だけで盛り上がる。
## 実測: 頭 2mm・半径 5.5mm・間隔 55mm では 175 秒運転して払い出し 0 になった。
## メダルを傾けて重ねるのが目的で、止めるのが目的ではない。
## **払い出し量を決めるもうひとつのつまみ。**
## 密で高いほど絨毯が引っかかって前へ滑らず、払い出しが減る。
## 数を減らす / 高さを下げる / SCREW_HEIGHT を 0 にして無くす、で緩められる。
## 間隔はメダル直径(0.25)の 1.5 倍。これより広いとメダルがねじのあいだに
## 平らに収まってしまい、重なり(うろこ)ができない。
const SCREW_SPACING := 0.38
const SCREW_RADIUS := 0.035
## 0 にするとねじを 1 本も置かない。
## メダル厚(0.024)と同じくらい出すと、乗り上げた側が傾いて隣に重なる。
##
## いまは 0。盤面全体に打つと絨毯が引っかかって前へ流れにくくなり、
## 還元率への効きも薄い(撤去しても払い出し 7 → 4 しか動かなかった)。
## 調整は横穴の口のねじ(OUT_SCREW_HEIGHT)でやる。
const SCREW_HEIGHT := 0.0

# --- 横穴の縁のねじ ---
#
# 横穴の口の内側に一列打つ土手。横へ逃げるメダルを減らす。
# 盤面全体に散らすうろこねじと違い、狙った場所に打つ「対策」。
# 実機で店がやるのもこの打ち方。
#
# 横穴の長さは変えられないので、落ちる量はここで絞る。

## 壁の内面からの距離。口のすぐ内側に置く。
const OUT_SCREW_INSET := 0.13
## z 方向の間隔。狭いほど連続した土手に近づく。
const OUT_SCREW_SPACING := 0.30
const OUT_SCREW_RADIUS := 0.045
## 床から出る高さ。0 にすると打たない。**還元率を決める唯一の実効的なつまみ。**
##
## 240 秒 / 自動投入 240 枚前後 での実測(ヘッドレス):
##   0      払い出し  4 : 横穴 180  直近払出率  3%
##   0.035  払い出し 11 : 横穴 138  直近払出率  7%
##   0.045  払い出し 57 : 横穴  59  直近払出率 35%   ← 現在値
##   0.055  払い出し 88 : 横穴  72  直近払出率 55%
##
## 0.035 と 0.055 のあいだで急に効く。メダルが土手を越えられるかどうかの境目が
## このあたりにあるため。細かく詰めるならこの区間を刻むこと。
##
## 盤面全体のうろこねじや前端の坂は、撤去しても払い出しがほとんど変わらなかった
## (払い出し 7 → 4)。横穴までの距離が前端までの距離よりずっと短いので、
## 盤面の途中に何を置いても効かない。効くのは横穴の口そのものだけ。
const OUT_SCREW_HEIGHT := 0.040

# --- 後方デッキ(検証済み。触らない) ---
# プッシャーが前進したとき背後に開く隙間を塞ぐ庇。前面は上段の後壁を兼ねる。

const DECK_Y_BOTTOM := PUSHER_TOP_Y
const DECK_Y_TOP := WALL_TOP_Y

# --- 投入(サイドレール) ---
#
# 日本のプッシャーは上から落とすのではなく、左右の投入口からメダルが
# 立ったまま転がって入ってくる。プレイヤーの選択は「左右どちらの口に入れるか」と
# 「プッシャーの往復のどの位相で入れるか」の 2 つ。乱数は一切挟まない。
#
# 奥行き(z)は左右とも固定で、上段の最後方・後壁のすぐ手前。
# Phase 0 の実測では、ここが押し出し機構の動力源だった。前進時に壁とのあいだへ
# 入り込んだメダルが後退時のつっかえになり、その差分だけ山が前へせり出す。
# ただしこの実測は重力 9.8・摩擦 0.50 時代のものなので、値は調整可能にしてある。

const RAIL_Z := DECK_Z_FRONT + 0.15

## レールは**壁の裏から出口まで一直線**。途中で角度を変えない。
## 折れ曲がりがあると機構として不自然に見えるうえ、継ぎ目でメダルが跳ねる。
## 浅い勾配で距離を稼いで、低い位置まで下ろす。
##
## 勾配は tan。0.1853 ≒ 10.5 度。
const RAIL_SLOPE := 0.1853

## 出口。ここから先はメダルが山の上へ転がり落ちる。
## 上段の面(PUSHER_TOP_Y = 0.50)から 420mm。山の頂上からは 200mm ほど。
## これ以上下げると山が育ったときにレールを塞ぐ。
## 左右の口で落下点が分かれるように、中央まで運びきらない位置で切る。
const RAIL_EXIT_X := 1.30
const RAIL_EXIT_Y := 0.86

## 首振りの支点。壁の内面に一致させる。
## 傾斜部はここを原点とする子ノードに載せてあるので、
## この点を軸に y 回転させれば実機の首振りシュートになる。
const RAIL_ENTRY_X := WALL_X_INNER
const RAIL_ENTRY_Y := RAIL_EXIT_Y + (RAIL_ENTRY_X - RAIL_EXIT_X) * RAIL_SLOPE

## 給送部の外端。**側壁の裏側**にある。
##
## 実機の投入ユニットは、台の裏のメダル循環器(ホッパー)がメダルを 1 枚ずつ
## レールに乗せ、そのレールが側壁を貫通してフィールドに入ってくる構造。
## メダルは壁の裏で生まれ、開口をくぐって出てくる。
## 壁の内側にレールが生えているだけだと、メダルが宙から湧いたように見える。
const RAIL_FEED_X := 2.75
const RAIL_FEED_Y := RAIL_EXIT_Y + (RAIL_FEED_X - RAIL_EXIT_X) * RAIL_SLOPE

## 溝の幅(z 方向)。メダルのコリジョン厚 0.036 の約 2.5 倍。
## 狭すぎると詰まり、広すぎると寝て転がらなくなる。
const RAIL_CHANNEL_WIDTH := 0.09
const RAIL_WALL_THICKNESS := 0.04
const RAIL_WALL_HEIGHT := 0.30
const RAIL_FLOOR_THICKNESS := 0.06

# --- 壁の貫通部 ---
#
# 傾いた筒を四角い穴に通すので、穴は筒より必ず縦に大きくなる。
# その遊びからメダルが台の裏へ抜ける(実測: 上下 0.08 の遊びで投入 65 枚中 29 枚が消失)。
# 穴を小さくするだけでは筒が通らないので、**筒と同じ角度で傾いた襟(カラー)**を
# 筒の上下に添えて遊びを埋める。実機のシュートも壁の貫通部にフランジが付いている。

## 壁を抜く x の範囲。サイドガードの内面から側壁の外面まで。
const RAIL_PORT_X_INNER := WALL_X_INNER
const RAIL_PORT_X_OUTER := FIELD_HALF_WIDTH + 0.2

## 筒の断面。床の下端から蓋の上端まで(レール面からの相対値)。
## 蓋は中心が 床面 + RAIL_WALL_HEIGHT に来るので、上端はさらに板厚の半分。
const RAIL_TUBE_BELOW := RAIL_FLOOR_THICKNESS
const RAIL_TUBE_ABOVE := RAIL_WALL_HEIGHT + RAIL_FLOOR_THICKNESS * 0.5
const RAIL_TUBE_HALF_DEPTH := RAIL_CHANNEL_WIDTH * 0.5 + RAIL_WALL_THICKNESS

const RAIL_PORT_HALF_DEPTH := RAIL_TUBE_HALF_DEPTH + 0.01
## 穴の縦範囲。内側の端でのレール面の高さから下に、外側の端での高さから上に取る。
const RAIL_PORT_Y_BOTTOM := (
	RAIL_EXIT_Y + (RAIL_PORT_X_INNER - RAIL_EXIT_X) * RAIL_SLOPE - RAIL_TUBE_BELOW - 0.02
)
## 側壁の上端(WALL_TOP_Y)を超えないこと。超えると壁が上まで割れる。
const RAIL_PORT_Y_TOP := (
	RAIL_EXIT_Y + (RAIL_PORT_X_OUTER - RAIL_EXIT_X) * RAIL_SLOPE + RAIL_TUBE_ABOVE + 0.02
)

## 襟の厚み。穴の縦の遊び(勾配 × 壁の厚み)より厚ければ塞がる。
const RAIL_COLLAR_THICKNESS := 0.16
## 襟を壁の前後にはみ出させる余裕。
const RAIL_COLLAR_MARGIN := 0.10

## 循環器がメダルをレールへ送り出す初速。
## 勾配が全区間に効くので、転がり出しのきっかけがあれば足りる。
## 円盤は滑りから転がりに移る間に速度の 1/3 を失うので、その分を見込んである。
const RAIL_ENTRY_SPEED := 3.6

## 送り出すときの傾き(ラジアン)。±この範囲でばらつかせる。
##
## 完全な垂直で置くと、転がりきったあと**直立したまま止まる**。
## 数学的には釣り合っているので倒れる理由が無く、そのまま眠ってしまう。
## 実物のメダルがシュートから完全な垂直で出ることはないので、
## わずかに傾けておく。傾いた円盤は転がりながら弧を描き、速度が落ちると倒れる。
##
## これは還元率を操作する乱数ではなく、物体の個体差にあたるもの(設計書 5 章)。
## 場に敷くときの向きに乱数を使っているのと同じ扱い。
const RAIL_SPAWN_LEAN := 0.06

# --- 払い出し口 → シュート → 受け皿 ---
# 前端からこぼれたメダルは消さない。傾斜を滑って受け皿に溜まり、そこに残る。
# 実機で一番気持ちが良い部分なので、物理のまま見せる。

## 払い出し口の間口。前端から前面ガラスまでの開口。設計書 5 章の payout_mouth。
const MOUTH_Z_BACK := FLOOR_Z_FRONT
const MOUTH_Z_FRONT := 2.00

const RAMP_Z_BACK := 1.50
const RAMP_Z_FRONT := 2.55
const RAMP_Y_BACK := -0.50
const RAMP_Y_FRONT := -1.25

const TRAY_FLOOR_Y := -1.45
const TRAY_Z_BACK := 2.40
const TRAY_Z_FRONT := 3.30
## 払い出しシュートと受け皿の半幅。床の半幅(1.70)のすぐ外側に取る。
## この壁がサイドの落とし穴の前端を塞ぐ栓も兼ねていて、
## 横に逃げたメダルが払い出し側へ回り込むのを防いでいる。
const TRAY_HALF_WIDTH := LOWER_HALF_WIDTH + 0.05
const TRAY_WALL_THICKNESS := 0.12
## 受け皿の手前の縁。実機は手ですくえるように低い。
## 高くすると立ち姿勢の目線から皿の中が見えなくなる。
const TRAY_LIP_HEIGHT := 0.20
## 受け皿に残せる枚数。超えたぶんは古い順に自動で回収する。
## 実機なら手ですくう部分で、ここが溢れると床にこぼれる。
const TRAY_CAPACITY := 160

# --- 前面ガラス ---

const GLASS_Z := MOUTH_Z_FRONT
const GLASS_Y_BOTTOM := -0.30
## フィールド面から 450mm。ここが低いと天板がフィールドの奥を隠して、
## 立ち姿勢の見下ろし角では上段が見えなくなる。
## 天板。フィールド面から 740mm 上 ＝ 店の床から 1700mm。
##
## 立った目線(床から 1520mm)より上に来る。実機のガラスもそうなっていて、
## プレイヤーは天板越しではなく**ガラス越しに**盤面を見る。
## ここが目線より低いと、台を上から覗き込む形になって腰高の箱に見える。
const GLASS_Y_TOP := 7.40
## 台内照明の高さ。天板とは切り離してある。
##
## 天板を上げたときに一緒に上げると、距離の二乗で盤面が暗くなる
## (450mm → 740mm で 2.7 倍暗い)。灯具は盤面の近くに吊る。
const HOUSE_LAMP_Y := 4.35
const GLASS_THICKNESS := 0.06

# --- 筐体 ---
#
# 実機の単体プッシャー筐体の外寸に合わせる。
#   幅 700mm / 奥行 840mm / 全高 1690mm
#   フィールド面の高さ 床上 950mm  → この座標系の y = 0 が床上 950mm
# 以前は全高 755mm・フィールド面 床上 378mm で、しゃがまないと遊べない台だった。
# 高さが合っていないと、立ち姿勢の目線から受け皿の中が縁に隠れて見えない。

## 側壁(2.0)＋壁厚＋横穴の回収路(1.10)＋外壁 がすべて収まる幅。
## ここが足りないと回収路が筐体の外へはみ出す。
const CABINET_HALF_WIDTH := 3.75
## 床。フィールド面から 950mm 下。部屋の床もこの高さに合わせる。
const CABINET_Y_BOTTOM := -9.60
## 盤面が奥に伸びたぶん筐体も深くなる。FLOOR_Z_BACK より必ず奥に置くこと。
const CABINET_Z_BACK := -5.90
const CABINET_Z_FRONT := 4.20
## 席の外装は天板(GLASS_Y_TOP)で終わる。
## クレジット表示は抽選モニターの中へ移したので、その上の帯はもう持たない。
## 店内で最初に目に入る発光面は、島の中央塔(TOWER_*)が受け持つ。

# --- 丸椅子 ---
#
# メダルコーナーの席の前に置く背もたれの無い丸椅子。見た目だけで当たり判定は持たない。
# モデルは PropModels.STOOL。

## 座面の高さ。床から 650mm。フィールド面(床上 950mm)を座って見下ろせる高さ。
const STOOL_HEIGHT := 6.50
## 筐体の前面から 330mm 手前。座った目線(VIEW_EYE)の真下あたりに来る。
const STOOL_Z := CABINET_Z_FRONT + 3.30

# --- メダルカップ ---
#
# 受け皿の右脇、払い出し口の横を塞ぐ棚(PusherShell の MouthPanel)の上面に置く。
# 受け皿の中に置くと払い出されたメダルの物理と重なるので、必ず棚の上。
# モデルは PropModels.CUP。見た目だけで当たり判定は持たない。

## 実物のメダルカップは高さ 100mm 前後。
const CUP_HEIGHT := 1.0


## カップの置き場所。棚の上面(GLASS_Y_BOTTOM)の中央。
static func cup_origin() -> Vector3:
	var ledge_x_inner := TRAY_HALF_WIDTH + TRAY_WALL_THICKNESS
	return Vector3(
		(ledge_x_inner + CABINET_HALF_WIDTH) * 0.5,
		GLASS_Y_BOTTOM,
		(GLASS_Z + CABINET_Z_FRONT) * 0.5
	)


# --- 前面パネル ---
#
# 受け皿より下の前面(PusherShell の CabinetApron)に被せる、見た目だけのパネル。
# 箱(当たり判定)はそのまま残し、その手前に薄く重ねる。モデルは PropModels.FRONT_PANEL。

## 前面の箱の上端。受け皿の床から 20mm 下。PusherShell の CabinetApron と共有する。
const APRON_Y_TOP := TRAY_FLOOR_Y - 0.2
## パネルの厚み。箱の手前にこれだけ張り出す。
const FRONT_PANEL_DEPTH := 0.15


## パネルが収まる箱。筐体の幅いっぱい、床から前面の箱の上端まで。
static func front_panel_box() -> AABB:
	return AABB(
		Vector3(-CABINET_HALF_WIDTH, CABINET_Y_BOTTOM, CABINET_Z_FRONT),
		Vector3(CABINET_HALF_WIDTH * 2.0, APRON_Y_TOP - CABINET_Y_BOTTOM, FRONT_PANEL_DEPTH)
	)


# --- 側壁の LED ---
#
# 実機は側壁の上端に白い LED の粒が並んでいる。見た目だけで当たり判定は持たない。

const WALL_LED_PITCH := 0.25
const WALL_LED_RADIUS := 0.035


## 両側の壁の上端に、盤の奥から前端まで等間隔に並べた LED の中心。
static func wall_led_positions() -> PackedVector3Array:
	var out := PackedVector3Array()
	var count := int((FLOOR_Z_FRONT - FLOOR_Z_BACK) / WALL_LED_PITCH)
	var start := FLOOR_Z_BACK + WALL_LED_PITCH * 0.5
	for side in [-1.0, 1.0]:
		for i in count:
			out.append(
				Vector3(
					side * (WALL_X_INNER + 0.1),
					WALL_TOP_Y + WALL_LED_RADIUS,
					start + i * WALL_LED_PITCH
				)
			)
	return out


# --- ガラス左右のパネル ---
#
# ガラスの左右を塞ぐ箱(PusherShell の FrontPanelL/R)の手前に被せる、見た目だけのパネル。
# 席に座って真っ先に目に入る面。モデルは PropModels.GLASS_SIDE_PANEL。

## ガラスと縦框が占める半幅。これより外側が FrontPanelL/R。
const GLASS_OPENING_HALF_WIDTH := LOWER_HALF_WIDTH + 0.2
## パネルの厚み。
const GLASS_SIDE_PANEL_DEPTH := 0.12
## FrontPanelL/R の手前の面。箱は GLASS_Z を中心に厚み 0.14(PusherShell.PANEL_THICKNESS)。
const GLASS_SIDE_PANEL_Z := GLASS_Z + 0.07


## パネルが収まる箱。side は -1 が左、+1 が右。
static func glass_side_panel_box(side: float) -> AABB:
	var width := CABINET_HALF_WIDTH - GLASS_OPENING_HALF_WIDTH
	var x_left := GLASS_OPENING_HALF_WIDTH if side > 0.0 else -CABINET_HALF_WIDTH
	return AABB(
		Vector3(x_left, GLASS_Y_BOTTOM, GLASS_SIDE_PANEL_Z),
		Vector3(width, GLASS_Y_TOP - GLASS_Y_BOTTOM, GLASS_SIDE_PANEL_DEPTH)
	)


# --- 島(マルチステーション) ---
#
# 日本のメダルプッシャーは単体筐体ではなく、中央のタワーを 4 席または 6 席が
# 囲む島型が主流。席ごとに独立したフィールドとプッシャー盤を持ち、
# 中央のタワーだけを共有する。
#
# 席数は還元率にも遊びの密度にも影響しないので、見た目の選択として扱う。

const STATION_COUNT_4 := 4
const STATION_COUNT_6 := 6
const DEFAULT_STATION_COUNT := STATION_COUNT_4

## 中央塔の高さ。席の外装(HEADER_Y_TOP)より上に出る部分が看板になる。
## 塔の高さ。冠の頂点で店の床から 2660mm ＝ 天井(3160mm)まであと 500mm。
## 席の天板(1700mm)より 1m 近く高く、店内のどこからでも見える。
const TOWER_SHAFT_Y_TOP := 12.0
const TOWER_CROWN_Y_TOP := 17.0
## 発光帯は席の天板(GLASS_Y_TOP)より上に置く。下げると台に隠れる。
const TOWER_BAND_Y_BOTTOM := 8.2
const TOWER_BAND_Y_TOP := 10.8
## 冠の上に載せる金のメダルの飾り(PropModels.TOWER_TOPPER)の高さ。350mm。
## 天井の蛍光灯の下に収める。
const TOWER_TOPPER_HEIGHT := 3.5


## 島の中心から席の原点までの距離。
##
## 席は幅 CABINET_HALF_WIDTH*2 の矩形で、内側の端(CABINET_Z_BACK)が
## 正 N 角形の内接円に接する位置まで下げると隣同士がちょうど触れる。
## 内接半径 = (幅/2) / tan(π/N)。
static func station_radius(count: int) -> float:
	var apothem := station_apothem(count)
	return apothem - CABINET_Z_BACK + 0.30


## 中央に空く正 N 角形の内接半径。中央塔の太さの上限。
static func station_apothem(count: int) -> float:
	return CABINET_HALF_WIDTH / tan(PI / float(count))


## 席 index の配置。ローカル +z が外(プレイヤー側)を向く。
## その席のプッシャーの往復周期。
static func seat_cycle_sec(seat: int) -> float:
	return PUSHER_CYCLE_SEC * SEAT_CYCLE_SCALE[seat % SEAT_CYCLE_SCALE.size()]


static func station_transform(index: int, count: int) -> Transform3D:
	var basis := Basis(Vector3.UP, TAU * float(index) / float(count))
	return Transform3D(basis, basis * Vector3(0.0, 0.0, station_radius(count)))


# --- チェッカー(抽選の入口) ---
#
# 盤面に開けた**実体のある穴**。落ちたメダルは下のシュートを通り、
# その途中のセンサーで数えられて回収される。
#
# 空中に判定領域を置くような、実機で作れない方式にしないこと。
# センサーもスイッチも「メダルが物理的にどこを通ったか」しか分からない。
# 穴なら、メダルは入るか入らないかのどちらかで、途中に留まれない。
# 判定は「シュートを通った」という事実だけで、速度も姿勢も見ない。
#
# 穴は**プッシャー盤の可動域の中**に開ける。盤は床の上を滑る蓋なので、
# 盤そのものが穴のシャッターになる ── 前に出ている間は塞がり、引くと開く。
# 追加の機構は要らない。実機で言えば、盤の下に落とし穴があるだけ。
#
# この開閉の位相が、そのまま判定の条件になっている。
# 盤が引く行程で上段の縁からメダルがこぼれるが、そのとき縁のすぐ前は
# ちょうど蓋が退いて開いたところで、落ちたメダルはここへ入る。
# 床に残ったメダルは次の前進で穴の上を横切り、そのあと蓋が閉じる。
# つまり 1 枚のメダルが穴に触れる機会は通過の 1 回だけで、
# 同じメダルが何度も判定されることが構造的に起こらない。
#
# 制約がひとつ増える。可動域の中には**床から上に出っ張るものを置けない**。
# 盤の底面が床すれすれを通るので、段差を立てると盤に当たる。

## 穴の幅。メダル(直径 0.25)が落ちられる最小限にする。
## 広いほど保留が溜まりやすく、0.52 幅では 41 回/分も入って払い出しが死んだ。
## 抽選 1 回に約 4 秒かかるので、通過は 15 回/分あたりに収めたい。
const CHUCKER_HALF_WIDTH := 0.16
## 可動域の**奥寄り**。盤が最後退したときにだけ顔を出す位置に置く。
##
## 盤の前面は最後退で PUSHER_Z_FRONT_HOME にちょうど並ぶので、そこより
## 手前でないと永久に開かない。100mm だけ前に出して、開く窓を作る。
## クランクは正弦運動なので、奥の縁が開くのは 1 往復のうち約 2 割。
## この短い窓が開くのは盤が引き切った瞬間で、上段の縁もそのとき一番奥にある。
## つまり穴が開くのと、そこへメダルが落ちてくるのが同じ位相で起きる。
const CHUCKER_Z_BACK := PUSHER_Z_FRONT_HOME + 0.10
const CHUCKER_Z_FRONT := CHUCKER_Z_BACK + 0.30

## 縁の段差は 0。可動域の中では床より上に出せない(盤の底に当たる)。
## 落ちてきたメダルだけを選り分ける役目は、蓋の開閉が引き継いだ。
const CHUCKER_LIP_HEIGHT := 0.0
## 穴の下のシュート。この中を通ったところで数えて回収する。
const CHUCKER_SINK_Y_TOP := -0.10
const CHUCKER_SINK_Y_BOTTOM := -1.10

# --- 抽選の画面 ---
#
# メダルを撃ち出している場所の後ろの壁 ── 後方デッキの前面に貼る。
# 天板(GLASS_Y_TOP)より下に収めないと、見下ろす画角では天板の陰に入って見えない。

# --- バックボード ---
#
# 上段の後壁(WALL_TOP_Y)から天板までを塞ぐ板。抽選モニターはこの面に付く。
# 天板を上げたぶんここが空くので、塞がないと台の中が奥まで素通しになる。
#
# モニターを目線の高さまで上げないのは、島型の実機がそうなっているから。
# 席ごとの抽選画面は盤面のすぐ上にあって、盤面を見下ろしたまま視界に入る。
# 目線の高さに来る大きな表示は、島の中央塔が共有で持つ役割。

const BACKBOARD_Z := DECK_Z_FRONT
const BACKBOARD_Y_BOTTOM := WALL_TOP_Y
const BACKBOARD_Y_TOP := GLASS_Y_TOP

const SCREEN_Z := DECK_Z_FRONT + 0.03
## 台の内幅いっぱいに広げた 16:9 のモニター。
## 保留もクレジットもこの中に出すので、外付けのランプや表示器は要らない。
const SCREEN_HALF_WIDTH := 1.72
## 天板を上げたぶん空いたバックボードの中ほどに掛ける。
## 上限は画角で決まる ── 盤面を見下ろす視界の上端が 5.2 あたりなので、
## 画面の上端(SCREEN_Y_TOP)がそれを超えると首を振らないと全部見えない。
const SCREEN_Y_BOTTOM := 2.90
const SCREEN_Y_TOP := SCREEN_Y_BOTTOM + SCREEN_HALF_WIDTH * 2.0 * 9.0 / 16.0
## 額縁の張り出し。画面より一回り大きい黒枠で、筐体に嵌まっている感じを出す。
const SCREEN_BEZEL_MARGIN := 0.10
const SCREEN_BEZEL_DEPTH := 0.14
## 画面の上、天板までの空きに被せる飾り(PropModels.BACKBOARD_CREST)の厚み。見た目だけ。
const BACKBOARD_CREST_DEPTH := 0.10


## 飾りが収まる箱。台の内幅いっぱい、額縁の上端から天板まで。
static func backboard_crest_box() -> AABB:
	var bottom := SCREEN_Y_TOP + SCREEN_BEZEL_MARGIN
	return AABB(
		Vector3(-FIELD_HALF_WIDTH, bottom, BACKBOARD_Z),
		Vector3(FIELD_HALF_WIDTH * 2.0, BACKBOARD_Y_TOP - bottom, BACKBOARD_CREST_DEPTH)
	)


## 画面の中の保留の数。実機のランプの数(Roulette.STOCK_MAX)と揃える。
const STOCK_LAMP_COUNT := 6

# --- 抽選の払い出し口 ---
#
# 当たったメダルはクレジットに直接足さない。画面の下、後方デッキの前面に
# 開けた口から**実物のメダルとして上段へ落とす**。
#
# 実機のホッパーがこうなっている。当たっても手元には来ず、盤面に積まれる。
# そこから先はふつうのメダルと同じで、押されて前端まで運ばれて初めて自分のものになる。
# 400 枚当てても盤面に 400 枚載るだけで、取り切れるかどうかは盤面の仕事。
# これがあるおかげで、抽選の確率と盤面の形状が別々の役割を持てる。
#
# 口はデッキ前面を貫くダクトにする。奥は塞がっていて、その先(循環器)は作らない。
# 見えるのは、暗い口から傾いた樋を伝ってメダルが転がり出てくるところだけ。

const PAYOUT_PORT_HALF_WIDTH := 0.24
## 上段の面(PUSHER_TOP_Y = 0.50)から 420mm 上。山がここまで積むことはない。
const PAYOUT_PORT_Y_BOTTOM := 0.92
## 天井までの隙間はダクトのどこでもメダルの直径(0.25)より広く取る。
## 狭いと、転がってきた 1 枚が立ったまま噛んで詰まる。
const PAYOUT_PORT_Y_TOP := 1.36
## デッキ前面をこの厚みだけ切り分けて、そこにダクトを通す。
const PAYOUT_CHUTE_DEPTH := 0.34
## 樋の奥がこれだけ高い。転がり出るのに必要な勾配。
const PAYOUT_CHUTE_RISE := 0.14
## 樋の板厚。
const PAYOUT_CHUTE_THICKNESS := 0.05
## メダルが現れる位置。ダクトの奥、樋の上。
const PAYOUT_SPAWN_Z := DECK_Z_FRONT - PAYOUT_CHUTE_DEPTH + 0.10
## 送り出しの初速。レール(RAIL_ENTRY_SPEED)と同じ考え方で、
## 転がり出すきっかけぶんだけ。あとは樋の勾配が運ぶ。
const PAYOUT_SPAWN_SPEED := 2.2
## 1 枚出すごとの間隔。実機のホッパーは毎秒 10 枚前後。
## ジャックポット 400 枚なら 40 秒かけて出続けることになる。
const PAYOUT_INTERVAL := 0.10

# --- 検証用の境界(ここを出たら「吹き飛んだ」と判定する) ---

const BOUNDS_HALF_X := 4.3
const BOUNDS_Y_MIN := -4.2
const BOUNDS_Y_MAX := 4.5
const BOUNDS_Z_MIN := -7.0
const BOUNDS_Z_MAX := 4.5

## どのシンクにも入らずに落ちてきたメダルを拾う最終防壁。ここに来たら異常。
const VOID_Y_TOP := -3.00
const VOID_Y_BOTTOM := -3.90

## サイドの落とし穴の底。ここに入ったメダルは店の回収箱行き = プレイヤーの損。

# --- プール(設計書 4.5) ---

## 設計書の想定は 300 枚だが、Phase 0 の実測ではこの寸法の台は 300 枚では成立しない。
## 上下 2 段を 1 層で埋めるだけで約 280 枚必要で、そこから積み増さないと山が前端に届かない。
## 受け皿に残るぶん(最大 TRAY_CAPACITY)も同じプールから出る。
## 盤面を縦長にしたぶん敷き詰めに必要な枚数が増えた(初期敷設だけで約 380 枚)。
const POOL_SIZE := 1200

## 台の観覧位置。プレイヤーがこの台の前に立ったときのカメラ。
## 台の前に立った人の目線。床上 1600mm、筐体前面から 520mm 手前。
##   目の高さ = CABINET_Y_BOTTOM + 16.0 = 6.40 → わずかに屈めて 6.20
## 画面の上端がヘッダー(クレジット表示)、下端が受け皿になる画角。
## マーキーは頭上で見切れる。遊んでいる最中に自分の台の看板は見えないのが実際。
## 払い出しは機械が回収して計上するので、受け皿を画面に入れる必要が無い。
## そのぶん盤面へ寄れる。画面の上端がヘッダー(クレジット表示)、下端が前端の坂。
const VIEW_EYE := Vector3(0.0, 5.60, 7.00)
const VIEW_TARGET := Vector3(0.0, 2.84, 1.00)
const VIEW_FOV := 46.0
