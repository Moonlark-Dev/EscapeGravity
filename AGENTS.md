# AGENTS.md — Escape Gravity

面向 AI 编码代理与人类维护者的项目指南。项目内文档、注释、提交信息、界面文案均为中文；新增内容请保持一致。

## 项目简介

《Escape Gravity》是一款 2D 俯视角、物理驱动、**没有直接攻击**的太空肉鸽。玩家只能推进、加力、释放技能，靠诱导敌人自己的追踪导弹撞上敌人来造成伤害。

- 当前版本：**1.7.1**
- 引擎：**Godot 4.7.2 stable**，GL Compatibility 渲染器
- 逻辑分辨率：**1280×720**，`canvas_items` 拉伸 + `expand` 适配宽屏/刘海屏
- 目标平台：**Windows x86_64**、**Android arm64-v8a（横屏）**
- 美术/音频：全部为预渲染 PNG / WAV；引擎运行时**不绘制任何几何图形**
- UI 语言：仅中文；字体 WenQuanYi Zen Hei（随包分发，许可见 `licenses/`）

## 发布状态

- 仓库已发布：<https://github.com/Moonlark-Dev/EscapeGravity>（公开，**MIT**），`main` 已推送。
- GitHub Actions（`.github/workflows/build.yml`）在每次 push / PR 时跑无头自测、导出 Windows/Linux 与 Android debug 测试包并上传工件；推送 `v*` tag 自动创建 GitHub Release。
- 未经用户明确要求，不要创建仓库、修改仓库可见性、打 tag、发 Release 或上传发行包到其他位置。
- 用户说“暂不发布”时，只做本地提交，不要顺手推送或发 Release。
- 本版**不提供 Web 构建**，`export_presets.cfg` 也没有 Web 预设。

## 技术栈与运行环境

| 项 | 值 |
|---|---|
| 引擎 | Godot 4.7.2 stable（`/home/dsh/workspace/_godot/Godot_v4.7.2-stable_linux.x86_64`） |
| 语言 | GDScript（无 C#，无第三方插件） |
| 物理 | 自写积分 + 圆碰撞，**没有使用 Godot 物理引擎** |
| 导出 | Windows / Linux / Android；Android 使用 JDK 17 + Android SDK |
| Android SDK | `/home/dsh/opt/android-sdk`（build-tools 35，platform 35/36） |
| JDK | `/home/dsh/opt/jdk17` |

路径是当前开发机的约定；换机器时用环境变量覆盖，不要把绝对路径写死进游戏代码。

## 目录结构

```
escape-gravity-release/
├── .github/
│   ├── actions/setup-godot/   # 下载/缓存 Godot 与导出模板的复合 action
│   └── workflows/build.yml    # 自测 + Windows/Linux/Android 测试包 + 工件 + Release
├── project.godot              # 项目配置、autoload、拉伸、ETC2/ASTC
├── export_presets.cfg         # Windows / Linux / Android 导出预设（不含签名口令）
├── LICENSE                    # MIT
├── scenes/main.tscn           # 唯一场景入口
├── src/
│   ├── main.gd                # 应用外壳：标题、开局、暂停、淡入淡出、截图/自测入口
│   ├── menu.gd                # 标题、暂停、设置、玩法说明
│   ├── ui.gd                  # HUD、雷达、威胁弧、方位标记、触屏、升级/商店/结算
│   ├── run.gd                 # 单局主控：状态机、生成、碰撞、XP、商店、燃料、深度
│   ├── ship.gd                # 惯性、加力、燃料、蓝条、护盾、操作辅助
│   ├── missile.gd             # 敌方追踪导弹
│   ├── enemy.gd               # 五种敌人：炮塔/导弹巢/偏导母舰/引力阱舰/双子中继站 + 精英词缀
│   ├── meteor.gd              # 陨石
│   ├── matter.gd              # 物质 / XP
│   ├── zone.gd                # 安全区 / 检查站 / 商店
│   ├── galaxy.gd              # 程序化星系、区块流式、探索网格、刷新点
│   ├── route.gd               # 隐藏行进路线：商店/安全区/检查站/敌人预置点
│   ├── backdrop.gd            # 相机锚定的视差星云/星点
│   ├── gravity_body.gd        # 天体引力
│   ├── decoy.gd / anchor.gd / fx.gd
│   ├── assets.gd / audio.gd / store.gd / controls.gd
│   ├── consts.gd              # 全部平衡常量
│   ├── defs.gd                # 道具、技能、升级池、五大流派改装、技能觉醒
│   └── selftest.gd            # 无头断言 + 机器人可玩性
├── assets/
│   ├── world/                 # 56 张世界贴图
│   ├── ui/                    # 68 张 UI 贴图
│   ├── audio/                 # 23 个 WAV
│   └── fonts/ui.ttc           # 中文字体
├── tools/                     # 素材生成、构建、打包脚本
├── docs/                      # 设计对照、美术契约、QA、截图
├── licenses/                  # 字体等第三方许可
├── build/                     # 导出产物（gitignored）
├── dist/                      # 发布包（gitignored）
└── keystore/                  # Android 签名密钥（gitignored，禁止提交）
```

## 硬性约束（改代码前必读）

1. **禁止运行时绘制。** 代码中不得出现 `_draw()`、`draw_*()`、`ColorRect`、`Polygon2D`、`Line2D`。所有画面必须来自 `assets/` 下的预渲染 PNG：用 `Sprite2D`、`TextureRect`、`NinePatchRect`、`TextureProgressBar`、`Label` 与带贴图的粒子。唯一允许的“绘制”字样是截图等待 `RenderingServer.frame_post_draw`。
2. **素材可替换。** 新美术按同名同尺寸覆盖 `assets/` 文件即可，逻辑不应依赖颜色/形状。需要新图形时，先加到 `tools/gen_assets_*.py` 生成 PNG，再在场景里引用；不要在引擎里画。
3. **碰撞体必须贴合可见贴图。** 当前值：飞船半径 40（贴图可见 111×82）、导弹 12（64×28）、陨石 17（96×96 @0.42）、炮塔 420、导弹巢 300（贴图缩放 `R/124`）、偏导母舰 360、引力阱舰 320、双子中继站 210（缩放分母见 `Enemy.SPRITE_R`）。换图改变主体占比时，同步改 `src/consts.gd` / `src/enemy.gd`。
4. **1280×720 逻辑分辨率 + expand。** 布局用锚点/容器，不要按 1280 写死 x 坐标。移动端标题按钮必须锚定屏幕中心；触屏技能键在**右侧**，不得移回左侧。
5. **不用物理引擎。** 速度积分、阻尼、硬上限、圆碰撞都在 `ship.gd` / `run.gd` 内自写；保持确定性，方便无头自测。
6. **随机必须可复现。** 世界生成、刷新、掉落统一用 `RandomNumberGenerator` 并显式播种；不要在模拟逻辑里用全局 `randf()`（视觉特效除外）。
7. **中文 UI。** 新增文案用中文；字体已随包分发，不要引入会破坏 Android 包体的字体。
8. **一击结束的难度基线。** 护盾 20、敌方导弹 25；不要为了“更容易”悄悄改伤害/护盾而不更新文档和自测。
9. **不提交构建产物和密钥。** `build/`、`dist/`、`.godot/`、`keystore/` 已被 `.gitignore` 排除；不要 `git add -f`。
10. **签名口令不进入 Git。** `export_presets.cfg` 只引用 keystore 路径与别名；口令放在本地 `keystore/env.sh`（gitignored）或 CI secret，通过 `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD` 等环境变量注入。不要 `git add -f keystore/`，也不要把口令写进 README、构建日志或提交信息。

## 关键玩法不变量

这些行为是 1.0.8 从 1.0.5 基线重做、1.0.9 调整过升级与撞击、1.1.0 把修整区改为击杀即刷新、1.2.0 增加自杀无人机、1.3.0 扩充敌人生态与肉鸽流派、1.4.0 调整成长节奏与导弹绕飞、1.5.0 拆分蓝条并加入检查站后的基线，别无意改回去：

- **导弹入场**：敌人在视野内时，从炮塔最近的三炮口之一 / 导弹巢前向口、`R+14` 处出膛；被发现的敌人在视野外仍按设计文档从玩家侧向 **820px** 进入。锁定期导弹不与来源敌人碰撞，避免刚出膛自爆。
- **导弹引力**：锁定中与脱锁后都持续受天体引力（`MISSILE_GRAVITY_SCALE=0.6`）；引力强于转向能力时会把导弹拉离拦截线。只有玩家的辅助装置会平衡恒星引力，别把导弹也豁免。
- **导弹锁定期只绕“侧边的壳”（1.4.0 起，1.7.1 收敛）**：锁定中仍把敌舰外壳当实体，但**外壳正好挡在“导弹→目标”连线上时不绕飞**——`Missile._hull_blocks_aim` 判定后直接放行，导弹会撞进外壳并在 `_resolve_collisions` 里结算 25 伤害，这是玩家诱导伤害的主要来源。只有外壳在侧边、本来只是擦过（`_avoidance_steer`，提前量 **140px**、余量 **14px**）时才改朝绕壳切线；`_resolve_hull_penetration` 仍把位置硬推回外壳外 0.5px 并切向滑行。**别退回“无条件绕开所有外壳”**：那样视野内的导弹几乎打不到敌人，玩家只能看着视野外的弹把敌人磨死（1.7.1 的试玩反馈就是这个）。来源敌人在锁定中仍免碰撞（发射豁免），脱锁后才结算。
- **导弹脱锁改为指向判定**：不再数 5 秒。锁定中每帧比较 `run.target_position(self)` 方位与 `vel.angle()`，夹角超过 `EG.MISSILE_UNLOCK_ANGLE=60°` 就 `unlock()`（脱锁后不再追玩家，但仍受引力弯折、并被最近的敌舰温和吸引，见下一条）。`MISSILE_LOCK_ARM_TIME=0.9s` 是校准期：普通弹出膛即开始判，`sneak` 奇袭弹要等进场（`seen`）后再判；`lock_timer` 只留给子母分裂弹的 5 秒分裂倒计时。近炸增幅 / 惯性制导篡改 / 连锁殉爆都挂在 `unlock()` 上，所以急转、贴壳绕飞、点按加力甩指向都能触发它们。**不要退回按时间脱锁**。
- **点按加力瞬时冲量**：`PlayerShip.step` 在 `want_boost` 的上升沿调用 `_apply_boost_burst`，沿输入方向给 **200 px/s** 冲量；合成速度仍封顶加力极速 **212**（无阻力下不能靠连点永久叠到 720）。消耗加力槽 **0.8 秒**、冷却 **0.55 秒**，燃料仍按实际 Δv 扣；按住不放只触发一次。它是“急转甩开导弹指向”的核心动作，别改成持续加力或无限叠速。
- **敌人刷新与发现**：按 `RunRoute` 预生成顺序取点（首段 2000~2500，之后 2600~3200）；**刷新点必须离玩家 ≥ `ENEMY_SPAWN_PLAYER_MIN=1900` 且不在屏幕内**——路线点是按“玩家沿路线前进”预生成的，玩家偏航/飞过头时下一段节点可能正好在脸上，`_relocate_spawn` 会沿“玩家→计划点”的方位成环重找（`_enemy_spawn_ok` 校验距离/屏幕/天体/修整区/其他敌人）；双子中继站的公转轴与“玩家→中心”垂直（`_twin_pair_angle`），两座都留在玩家前方两侧，别退回随机公转角（会把另一座甩到脸上）。**敌人刷新即 `hunting=true`**：旧实现要等玩家走进 `ENEMY_AGGRO_RANGE=2100` 才动，玩家从旁边飞过去后它就站成背景。移动分三层（`Enemy.travel_speed`）：蹲守圈内 `speed_in`（炮塔 18）；离开蹲守圈用接近速度（视野外 `speed_out` 240 / 视野内 `speed_out×0.5`）；距离超过外壳 + `ENEMY_CHASE_RANGE=1600` 时以 `speed_out×ENEMY_CHASE_MULT`（炮塔 360）追赶。**安全区最多间隔两个敌人**（`safe_active`：普通段 55% 且不会连续两段缺失，检查站段不出安全区），**检查站每 3 段一个**，商店比安全区离路线更远。路线只用于布局、不渲染；不要改回随机方向刷新。敌人未进入玩家屏幕前不可见、不进雷达/方位/血条；贴图进入屏幕的同一帧才算 `discovered`。
- **未发现也会开火**：`enemy._fire_hidden` 在屏幕边缘外 180~320px 生成偷袭弹，切线初速让它绕弧切入；72% 的方向落在敌人方位 ±57° 内，其余全随机。偷袭弹 `sneak=true`，单独上限 `ENEMY_HIDDEN_MAX=2`，且**不占**正常 3 枚直射名额。别用 `locked_missile_count()` 把它们算进去，否则会挤掉正面齐射、破坏诱导循环。
- **开局即有安全区/商店/检查站**：`_initial_spawn` 先生成路线首段安全区（`route.safe_at(0)`，并消费掉 `next_safe`），再放商店、物化第一个检查站、生成首个敌人；修整区不需要首杀解锁。首段安全区在路线 35% 处、横向偏移 560~720，离飞船通常 ≥1000px，不会被 `clearance+180` 的捕获圈在开局就拽走。之后每次击败敌人都由 `_refresh_rest_zones` 调用 `_spawn_safe_respawn` / `_spawn_shop_respawn` 按路线预置点刷新；路线缺失时才回退 `find_unexplored_point(700, 1875)`。不要把补给锁回首杀之后。
- **安全区/检查站与敌人保持间距**：安全区预置在相邻两段敌人的中点（`SAFE_T=0.50`，首段 `SAFE_FIRST_T=0.35`），横向偏移 560~720；检查站落在每第 3 段的中点、与安全区/商店相反一侧 620~800，圆心都离两侧敌人预置点 ≥1150。刷新时 `_clear_zone_of_enemies` 会按 `ZONE_ENEMY_CLEAR=640` 推开正在交战的敌人，敌人刷新校验同一间距，差额沿安全区/商店径向滑出，不要退回 900px 的环形跳点。别再把安全区挪回贴着上一场战斗的位置。安全区出生时只有 `ZONE_ENTRY_RADIUS=78`，但所有间距/引力/燃料判定都用 `clearance_radius()`（恒为完整 280）；玩家到中心才扩张，扩张同一帧把 `radius` 设为 280，动画只影响外观。检查站从出现起就是完整 R280。`gravity_ship_at` 在安全区/检查站的 `clearance + ZONE_GRAVITY_SHELTER_EXTRA=420` 内返回零（station-keeping），否则 3R 引力圈会把进站/停靠的飞船拖出去；注意这个驻留口袋比捕获圈（+180）大。
- **安全区/检查站只吸“想进站”的玩家（1.7.1）**：`assist_accel` 在 `clearance_radius()+ZONE_INFLUENCE_EXTRA=180` 的影响圈内把速度朝“指向圆心的目标速度”拉（`ZONE_CAPTURE_SPEED=360`、`ZONE_CAPTURE_ACCEL=900`、`ZONE_CAPTURE_GAIN=2.2`），但**只有满足任一条件才施加**：航向有朝圈内的分量（点积 >0.35）、玩家输入在往圈里推（输入点积 ≥ -0.35）、速度低于 `ZONE_CAPTURE_MAX_FLYBY=260`（漂移/无动力）、或已贴到 `clearance+70`。650 px/s 的切向掠过必须能直接飞过去——旧实现（+420 圈、520/1600/3.2）会把掠过也硬拽进圈，这就是“没想进安全区也会被吸进去”。`gravity_ship_at` 的驻留口袋仍是 `clearance+420`，进站路线不会被恒星引力甩出去。玩家明确朝圈外推进（输入点积 < -0.35）时仍可脱离。进圈后由 1400 px/s² 反推停靠。**停靠完成（在圈内停稳过一次，`Zone.docked`）后必须立刻停止反推**：完成补给的玩家斜向离开时不能继续沿 -vel 刹车，否则会被压在约 57 px/s、十几秒里烧掉几十点燃料；反推只在 `docked=false` 时生效，别退回“一直刹车、只靠输入点积放手”的旧实现。
- **物质必须可靠吸收**：`MATTER_ABSORB=260`，进入后 `MATTER_TRACTOR_LOCK=5s` 锁定，并以 `MATTER_TRACTOR_SPEED=1200`（高于飞船外部上限 720）直接追向飞船，`MATTER_COLLECT_RADIUS=40` 内拾取。即使玩家高速侧掠或正在远离，物质也会追上并被吸收，不能出现“靠近后被甩飞”的行为；别改回“只加一个小加速度 + 520 速度上限”。
- **修整区只在击败敌人后立即刷新**：`kill_enemy()` 在 `depth += 1` 后调用 `Run._refresh_rest_zones()`，把安全区与商店各自移到**下一段路线预置点**（若下一段按 `safe_active` 设计没有安全区，则保持 `safe_zone=null`，不要用随机点兜底）（`_spawn_safe_respawn` → `route.safe_at`、`_spawn_shop_respawn` → `_next_route_shop_for_progress`，游标至少推进到当前深度）；顺序固定为先安全区、后商店，旧信标先移除，两者刷新后仍互不重叠。**没有任何倒计时**：不要重新引入 `ZONE_RESPAWN` / `SHOP_RESPAWN` / `safe_respawn_timer` / `shop_respawn_timer`，也不要恢复 `_maybe_refresh_shop`；离开安全区/商店本身不触发刷新（离开安全区 HUD 文案为“离开安全区 · 击败敌人后刷新下一个”）。击败敌人时若玩家正停靠在安全区（`safe_zone.entered`）或处于商店范围/商店面板（`shop_inside` / `state == State.SHOP`），刷新挂起为 `pending_safe_refresh` / `pending_shop_refresh`，由 `_leave_safe` / `_leave_shop` 在同一帧补刷，不能把区域从玩家脚下抽走。下一名敌人仍是击杀后 `DEPTH_SAFE_TIME=8` 秒刷新。**玩家没有任何代币（`tokens <= 0`）时刷新修整区只刷新安全区、不刷新商店**：`_refresh_rest_zones` 与 `_spawn_shop_respawn` 都在入口处提前返回并清掉 `pending_shop_refresh`，保留现有商店信标不动，等玩家拿到代币后的下一次击杀再把它搬到新的路线点；开局预置的商店仍保留，不要顺手把无代币的商店删掉或改成“不生成初始商店”。检查站不参与击杀刷新，只由 `_spawn_next_checkpoint` 在开局/离开时物化。
- **空白路径可能藏加速天体**：`RunRoute._make_route_body` 有 42% 概率尝试把该段的天体锚点放进两个敌人之间的空白路径（`PATH_BODY_T=0.56~0.78`、横向 ≤240、半径 200~280），只有避开安全区/商店/检查站/两侧敌人/已生成路线天体时才接受，否则回退到原侧方锚点（`BODY_T=0.50`、偏移 = 天体半径 + 180~340，R380~520；有检查站的段换到另一侧）。每段仍保证有一个天体锚点。
- **无限地图**：`Backdrop._process` 必须用相机中心 `c` 锚定图层；删掉 `c` 项会导致离开初始区块后背景消失。`Galaxy.LOAD_RADIUS=3`、`MAX_BODIES=90`，空区块保底一颗天体；`Galaxy._generate_chunk` 会为落在该区块的路线段补一颗行星；物质每 2 秒按飞船周边 3400px 数量补充，5200px 外回收。
- **触屏右侧控制列**：底部加力 150px → 其上技能 92×2 → 再上物品栏 → 物品提示；代币读数在雷达下方。方位标记重叠时沿屏幕边缘错开。
- **真惯性**：太空无阻力（`SHIP_DRAG=0`），松开推进保持速度；`SHIP_MAX_SPEED=150` 只是引擎可加速到的上限，超过后推进只用于转向/减速，不能把惯性压回；外部速度安全上限 `SHIP_SPEED_HARD=720`。别把全局硬上限加回 150。
- **燃料按实际 Δv**：`ship.step` 只按本帧真正改变的速度量扣油；到极速后按住推进不耗油，滑行免费。加力槽同理，只有实际加速才消耗。**技能只花蓝条**：`ship.energy`（上限 100、2.5/s 回充）由 `cast_skill` 扣，安全区/检查站回满；不要再从技能里扣 `ship.fuel`。
- **检查站（1.5.0）**：`_spawn_next_checkpoint` 常驻一个检查站标记；进入时 `_enter_checkpoint` 回满燃料/蓝条/加力槽、清导弹陨石、`_checkpoint_fire` 用可见导弹击毁所有已刷新敌人（不计击杀/深度）、`_skip_route_to_checkpoint` 把 `next_enemy/next_safe/next_shop/depth` 推到检查站所在段并跳过旧节点、`_refresh_rest_zones` 把旧修整区挪到新游标前方；站内可花 1 代币修满护盾。离开时移除旧站并物化下一个。不要把检查站做成普通安全区或按击杀刷新。
- **环绕加速**：`BODY_GRAVITY_RANGE=3`（原 2）；`assist_accel` 在贴体 320px 内沿切线加速，速度 600 处淡出；离开引力圈后速度保留。安全区/检查站停靠反推上限 `SHIP_SAFE_BRAKE=1400`，以 600~720 进站要能在 R280 内停住；只有明确朝圈外推进时才放手。
- **天体与内容双向避让**：新天体落点用 `Galaxy.body_fits()` 检查已加载天体、当前飞船、安全区/检查站/商店/敌人和**全部路线预置节点**；安全区/检查站/商店/敌人刷新用 `_clear_body_point()` 的 18 圈 × 24 方向环形搜索，安全区按完整 R280、敌人按外壳、天体按表面 + `BODY_CONTENT_MARGIN=160` 留白。别再把 `_clear_body_point` 的 clearance 传成 90/120。
- **升级只在安全区/检查站结算**：`on_matter_collected` 打满经验只累加 `pending_levels` 并提示“待升级 ×N”，**不要**在游玩中调用 `begin_levelup`；`_enter_safe` / `_enter_checkpoint` 里才把攒下的次数逐张弹出。停靠期间继续吸物质攒出的新等级也应立刻弹面板。
- **升级池只出有效卡**：`Defs.roll_upgrades` 里权重 ≤0 的卡一律不进卡池（`slot` 满格、`eco_cruise` 叠到 5 折、该流派改装满层、`skill_awaken` 没有可觉醒技能时都为 0）。`slot` 的条件是 `item_slots < ITEM_SLOTS_MAX`（不是 `inventory.size() < item_slots`，那样背包一满就永远刷不出扩建），背包满时权重 11、未满 6。`skill_new` 不再因为技能槽满而被剔除——它改为带 `replace=true` 进池，由 `State.REPLACE_SKILL` 处理替换。
- **脱锁弹牵引与停滞销毁（1.7.1）**：`Missile._drift_towards_enemy` 给脱锁的普通弹/二段加速弹温和牵引（`MISSILE_DRIFT_ATTRACT_TURN=0.7`、`MISSILE_DRIFT_ATTRACT_PULL=150`、范围 `MISSILE_DRIFT_ATTRACT_RANGE=1400`；水雷/分裂弹/黑入弹不参与，`chain` 改装优先）。速度 < `MISSILE_STALL_SPEED=30` 持续 `MISSILE_STALL_TIME=1s` 即销毁；`_cleanup` 每帧把 `dead` 弹头清出 `missiles` 并释放节点——别退回“只置 dead 不清理”，那会让弹头停在场景里。
- **视野外命中必须有 HUD 反馈（1.7.1）**：`Run.damage_enemy` 调 `hud.damage_event`，屏幕外的命中在屏幕边缘画方位箭头 + 伤害数字（8 个标记池，`_refresh_damage_feed` 由 `flash_update` 驱动）；击毁 toast 带伤害来源（`Enemy.last_damage_cause`）。不能只靠世界空间的 `Fx.text`——它在屏幕外看不见。
- **撞击伤害按速度**：`_resolve_collisions` 用 `ship.bounce_from()` 返回的法线冲击速度，经 `collision_damage()` 把 40~380 px/s 映射到 **0.5~5**；撞敌人 ×1.5，撞敌人与撞天体的最终值都封顶 **5**。擦边（法线速度 <40）不掉血。别退回固定 3~7 的 remap。
- **自杀无人机（1.2.0）**：`drone.gd` 独立于 `enemies` 数组；460 px/s / 0.22 rad/s（转弯半径约 2090），撞玩家/敌人各 5 伤害并**当场解体**。大转弯半径下玩家靠机动甩开：锁定最多 5s，近身进入 240px 后开始远离立即 `_lose_lock`，`locked=false` 永久生效、不再追踪，残骸直线飞 8s 后消失。`_update_spawns` 每 8s 成对刷新，**玩家视野内有安全区/检查站/商店时暂停**，锁定上限 6；`Drone._zone_ward` 用 320px 驱离圈推离、进入区域本体即解体；`_cast_pulse` 范围内直接解体。不要把它并进 `enemies`，否则会破坏主敌人的发现/血条/计数。
- **五种主敌人随深度轮换（1.3.0）**：`Run.enemy_kind_for_depth` 用 `(depth-1) % 5` 取 `["turret","nest","aegis","singularity","twin"]`；`Run._make_attacker` 统一填属性。**偏导母舰**（R360/HP70/0.35 rad/s）：`Enemy.facing` 追玩家，`apply_hit` 用命中点角度把正面 ±60° 的伤害压到 20%（25→5）且不触发过热，舰尾 ±60° 吃 1.5 倍暴击（37.5）并进入 4 秒长过热；**不要把它改成按距离或按导弹朝向判定**。**引力阱舰**（R320/HP60）：`_rig_fields` 每 7 秒斥力 / 3.5 秒虹吸切换，斥力只推偏速度 <260 的导弹（高速弹凿穿），虹吸同时拉玩家（加速度 260）、导弹与陨石，虹吸结束时 `burst_left` 补齐一次齐射。**双子中继站**（R210×2）：`Run.spawn_enemy` 成对生成并互相 `twin` 链接，leader 用 `_move_pair` 围绕 `pair_center` 以 0.42 rad/s 公转、间距 1500（1.4.0 由 750 翻倍）；受击设 `heal_delay=3`，若另一座未过热则 `heal_left` 回血；一座倒下后另一座失联暴走（`twin=null`、提速、`elite=true`），**两座都倒下才 `depth += 1` 并刷新修整区**，`kills` 也只记一次。
- **新敌方弹药（1.3.0）**：`Run.roll_enemy_ammo` 决定弹种——深度 <3 只出普通弹，深层导弹巢 35% 子母分裂弹，其余按 `min(0.5, 0.10×(depth-2))` 出二段加速弹。二段加速弹前 1.8 秒 110 px/s / 0.9 rad/s，之后 340 px/s / 0.12 rad/s；子母分裂弹在锁定倒计时结束时 `_split()` 成 3 枚 `frag`（无锁、12 伤、7 秒寿命），不要改成“脱锁平飞”。伤害走 `Missile.dmg`，不要再回退到全局 `MISSILE_DMG_ENEMY`；水雷 `mine` 无锁、90~120 px/s、可被脉冲反推。
- **精英词缀（1.3.0）**：深层血量斜率是 **+14%/层**（`EG.DEPTH_HP_GROWTH`），精英在 `depth >= 6` 且 `(depth-6) % 4 == 0` 出现，×1.45 血 + 齐射 +1，并带一个词缀：`point_defense`（两颗护卫球，每颗每 1.2 秒挡一发，速度 ≥280 的导弹凿穿）、`phase_blink`（过热结束时瞬移到玩家侧翼 900px，双子不抽此词缀）、`volatile`（血量 ×0.7，每次过热向四周抛 6 枚水雷）。别再改回“每 5 层单纯 ×1.6 血”。
- **核心改装（1.3.0 起，1.6.0 / 1.7.0 扩充）**：`Run.mods: Dictionary`（id→层数，上限 3），`Defs.MODS` **23 张**，分 `gravity/deceive/billiard/trap/skip` 五流派。效果集中在 `Run._update_mods`、`on_missile_unlock`、`damage_enemy`（连锁殉爆/相对论/信号增幅）、`on_hacked_hit`/`on_directed_hit`、`_resolve_collisions`（回收反应堆/冲撞装甲/台球反弹）、`_cast_pulse`（矢量脉冲/质量投射器/木马协议）、`_cast_hijack`、`_resonance_tick`、`on_decoy_gone`/`on_anchor_gone` 与 `hit_ship_by_meteor`。`ship.boost_free` 由 `_update_mods` 每帧写入，`ship.fuel_cost_mult` 由节能巡航维护；`ship.boost_burst_bonus / boost_burst_cd_bonus` 由「抢跑喷口」写入。
- **1.6.0 三流派**：
  - **欺骗劫持**：新技能「骇入协议」`Run._cast_hijack` + `hijack_missile()` 把 `Missile.target` 改成 `"enemy"`、`hack_target` 指向最近敌人，`locked=true`；黑入弹不占 `locked_missile_count()`，转向 ×1.6，`_avoidance_steer`/`_resolve_hull_penetration` 必须跳过 `hack_target`，否则永远打不进去。`inertia_hack` 把“脱锁”直接接到黑入，不再是 12° 微偏。
  - **星体台球**：`vector_pulse` 只给一次直线速度（`redirected=true`，不追踪），命中走 `hack_dmg_mult` 与 `on_directed_hit`；对偏导母舰瞄准护盾侧缘。`ricochet` 在命中后 `_ricochet_to` 下一个敌人，每枚一次。
  - **引力弹弓**：`ram_plating` 在 `_resolve_collisions` 里按法线速度 `ram_damage()` 对敌结算，`damage_enemy(..., ignore_shield=true)` 绕过偏导母舰正面盾；冲撞回盾/回加力槽/短暂无敌/敌人硬直。`slingshot_core` 在环绕或速度 ≥350 时回盾回蓝。
  - **升级卡按流派出**：`Defs.roll_upgrades` 不再有 `mod_card`，改为 `mod_gravity` / `mod_deceive` / `mod_billiard` / `mod_trap` / **`mod_skip`** 五张卡，只抽本流派未满层改装；新增 `shield_max`（+6）与 `energy_max`（+20、回能 +15%）。
- **有限终局（1.7.0）**：普通敌人只到 `EG.RUN_NORMAL_LAST=30`。`spawn_enemy` 在 `depth >= FINAL_BOSS_DEPTH=31` 时只走 `_spawn_final_boss`；深度 30 段的第 10 个检查站被进入后**立即**刷最终旗舰（不必等 8 秒）。最终旗舰 `kind="boss"`、R520、**固定 900 血、不吃深度成长/精英词缀**；`_checkpoint_fire` 必须跳过它，`_leave_checkpoint` 在 `checkpoint_leg >= RUN_NORMAL_LAST-1` 时不再预生成下一个信标——这是“boss 不能被跳过”的实现。旗舰倒下后 `_spawn_final_checkpoint` 在它身后 1600px 放最终检查站（`checkpoint_leg=FINAL_CHECKPOINT_LEG=30` 哨兵），进入走 `_win()`：`State.WON`、冻结模拟、`hud.show_gameover(summary with won=true)` 显示「航道贯通」，`main` 允许在 WON 下重开。**不要退回无限深度，也不要把最终检查站做成普通检查站的“跳游标”**。
- **逃课流（1.7.0）**：第五学校 `skip`，5 张改装，定位是“机动 → 检查站 → 终局刮痧”，**没有任何爆发伤害**：
  - `skip_afterburner` 抢跑喷口：`_update_mods` 写 `ship.boost_burst_bonus=40×层数`、`boost_burst_cd_bonus=0.12×层数`，`ship._apply_boost_burst` 使用它们（冲量上限仍受 212 合成极速约束）。
  - `skip_slipstream` 滑流规避：`hurt_ship` 在速度 ≥350 时按 `max(0.40, 1-0.12×层数)` 减伤；低速不减伤。
  - `skip_scrape` 刮削弹头：`damage_enemy` 在 `apply_hit` 后额外扣 `2×层数` 真伤并计入伤害统计，**不要**把它做成第二遍 `apply_hit`（会被偏导母舰正面盾再衰减一次）。
  - `skip_last_stand` 末路续航：护盾 <30% 时每 5 秒回 2×层数 盾 / 4×层数 蓝。
  - `skip_beacon` 跳站协议：安全区额外 +20% 燃料并回满加力槽，检查站额外 +1 代币。
  - 升级池的 `mod_skip` 与四张旧流派卡同权；该流派全满后权重归零。
- **技能觉醒（1.3.0）**：技能 Lv3 后 `Defs.roll_upgrades` 给 `skill_awaken` 卡；有两条分支的技能（脉冲）先出通用卡，选中后进入 `State.AWAKEN_CHOICE` 二选一（`ui.show_awaken_choice`），单分支技能直接落地。`Run._apply_awaken` 把 `s["awaken"]` 记在技能字典上并把等级设 4；`_cast_*` 用 `skill_awaken("pulse")` 等分支。**不要**把觉醒做成独立技能槽。技能槽满时 `skill_new` 卡仍会刷出并带 `replace=true`，`choose_upgrade` 转入 `State.REPLACE_SKILL` 弹双槽对比，替换后新技能继承原槽一半等级（向下取整、至少 1）。
- **升级卡说明自适应（1.4.0）**：升级卡 306×430、说明区 254×160；`ui._fit_label` 用 `Font.get_multiline_string_size` 实测排版高度，15px 放不下就逐级缩到 10px。商店行、技能替换、觉醒二选一共用。别再退回固定 15px + 100px 高的说明区（长说明会被卡片底边裁掉）。
- **PC 手柄键位（1.4.0）**：`Controls._input` 根据最近一次输入设备切 `pad_active` 并发出 `device_changed`；`Controls.hint(action)` 返回当前设备键位，HUD、菜单、所有覆盖层都只显示同一套键位。手柄绑定：左摇杆移动、RB 加力、Y/B 技能、X 使用物品、←/→ 切换物品、Start 暂停、A 结算再来一局、方向键选卡（`card_1~5`）。**RB 不要再同时绑 `item_next`**（会一次触发两件事）。
- **升级池（1.3.0）**：`fuel_25` 已删除，换成 `eco_cruise`（油耗 ×0.88，叠到 0.5 为止，`ship.fuel_cost_mult` 同步）；燃料上限卡 +40/+80；`slot` 权重背包满 11 / 未满 6；满油时不再出燃料卡这条语义由“删除燃料卡”取代。**别再往池子里加回 `fuel_25`**。
- **商店三货架（1.3.0）**：`_roll_shop` 固定 3 行——补给位 1~2 代币（护盾补片/备用能源/现场满额维修）、战术道具位 3~4（干扰弹/诱饵弹/紧急充能/引力水雷/加力灌注）、黑市 5~7（必出改装或觉醒）。offer 字典用 `kind`（item/service/mod/awaken）+ `title/desc/rarity/icon/shelf`，`ui._make_shop_row` 只读这些字段。背包满时购买**不再拒买**，直接进入 `State.DESTROY` 丢弃替换，替换后回到商店面板（`destroy_and_take` 里判断 `shop_inside`）。

- **平衡**：初始燃料 **270**、蓝条 **100**（2.5/s 回充）（1.4.0 由 500 收紧后定为 270）；每级经验 **100**（1.4.0 由 20 ×5）；推进 4/s、加力 **4.8/s（1.2×）**（均按实际 Δv），3× 推力，引擎极速 150 / 加力 212，初始槽 **6.6s**；点按加力冲量 **200 px/s / 0.8s 槽 / 0.55s CD**；护盾 20。导弹：普通弹 **150**，但第一个敌人（深度 1 炮塔）只有 **138**（略低于玩家基准 150），深度 2 起恢复 150。
- **状态机**：`PLAYING / LEVELUP / SHOP / DESTROY / DEAD / REPLACE_SKILL / AWAKEN_CHOICE / WON`；暂停由 `main.gd` 控制，`run.paused` 冻结模拟。`REPLACE_SKILL` 是技能槽满时选新技能的双槽对比面板，`choose_skill_replace` / `cancel_skill_replace` 负责收尾；`AWAKEN_CHOICE` 是双分支技能（脉冲）的觉醒二选一，`choose_awaken` / `cancel_awaken_choice` 负责收尾，取消同样退还这次升级。
- **存档**：`user://escape_gravity.cfg` 只保存设置与历史记录；没有中途存档 / 云存档 / meta 解锁。

## 常用命令

```bash
# 无头自测（源工程）
/home/dsh/workspace/_godot/Godot_v4.7.2-stable_linux.x86_64 \
  --headless --path . -- --selftest

# 一键构建：import + 自测 + Windows/Linux/Android 导出 + dist 打包
bash tools/build_all.sh

# 只导出 Windows
/home/dsh/workspace/_godot/Godot_v4.7.2-stable_linux.x86_64 \
  --headless --path . --export-release "Windows Desktop" build/windows/EscapeGravity.exe

# 只导出 Android（需要 JDK 17 / SDK / keystore；口令由 keystore/env.sh 注入）
source keystore/env.sh
JAVA_HOME=/home/dsh/opt/jdk17 ANDROID_HOME=/home/dsh/opt/android-sdk \
  /home/dsh/workspace/_godot/Godot_v4.7.2-stable_linux.x86_64 \
  --headless --path . --export-release "Android" build/android/EscapeGravity.apk

# 桌面截图（Xvfb）
xvfb-run -a -s "-screen 0 1280x720x24" ./build/linux/EscapeGravity.x86_64 -- --shots=/tmp/shots

# 移动端 20:9 截图（触屏 UI）
xvfb-run -a -s "-screen 0 2400x1080x24" ./build/linux/EscapeGravity.x86_64 \
  --resolution 2400x1080 -- --touch --shots=/tmp/shots_mobile

# 打包 dist + SHA256SUMS（CI 只打包 windows,linux）
python3 tools/make_dist.py --platforms windows,linux
```

注意：

- `--shots` / `--touch` 是 `OS.get_cmdline_user_args()`，必须放在 `--` 之后。
- Android 导出会读取 `keystore/escapegravity.keystore` 与环境变量口令；该目录不在 Git 中，换机器需另行恢复。
- 不要在仓库里启动 Web 服务器；用户已明确不需要 Web 试玩。
- CI 在 push / PR 时自动运行（`.github/workflows/build.yml`），也可用 `gh workflow run build.yml` 手动触发；本地不必重复导出已验证的平台。

## 验证与完成标准

改动运行逻辑后，至少完成：

1. `RESULT: 345 checks, 0 failed`；导出包内再跑一次 `./build/linux/EscapeGravity.x86_64 --headless -- --selftest`。
2. 用导出包重新生成截图；桌面 16 张（含 `13_aegis` / `14_twin` / `15_checkpoint` / `16_boss` / `17_victory`）+ 移动端 20:9 一张，检查标题居中、触屏按钮不重叠。
3. 无运行时绘制审计（应只有 `RenderingServer.frame_post_draw` 一条命中）：
   ```bash
   grep -rn "_draw\|draw_\(line\|circle\|arc\|polygon\|polyline\|string\|colored_polygon\)\|ColorRect\|Polygon2D\|Line2D" src/
   ```
4. APK：`apksigner verify` 通过 v2 + v3；`aapt2 dump badging` 的包名/版本/SDK/arm64/landscape 正确；无危险权限。
5. Windows：`file build/windows/EscapeGravity.exe` 为 PE32+ x86-64，尾部含 `GDPC` 内嵌 PCK。
6. 同步文档：`README.md` 的版本与更新日志、`docs/DESIGN_MAP.md`、`docs/QA.md`、`docs/ART.md`（如改缩放）、`docs/selftest_output.txt`。
7. 推送后确认 GitHub Actions 绿色，且 `escape-gravity-dist` / `EscapeGravity-windows-x86_64` / `EscapeGravity-linux-x86_64` / `EscapeGravity-android-debug` 工件已生成。

## 常见任务

- **改平衡数值**：只改 `src/consts.gd`（少数在 `run.gd` / `enemy.gd`），同时更新自测里的硬编码期望、`docs/DESIGN_MAP.md` 的数值表、`docs/QA.md` 与 `README.md` 的更新日志。
- **换美术**：按 `docs/ART.md` 的同名文件覆盖；若主体占比变化，改碰撞半径或 `enemy.gd` 的缩放分母；重新导入并生成截图。
- **加技能/道具**：`src/defs.gd` 加定义 → `run.gd` 的 `cast_skill` / `use_item` / 升级池 → `ui.gd` 的图标与文案 → 自测。
- **改移动端布局**：`ui.gd._build_touch` 与 `menu.gd._button_centered`；必须用 `--touch --resolution 2400x1080` 重新截图。
- **改键位提示**：`controls.gd` 的 `HINTS` 是唯一键位表（`[键盘, 手柄]`），界面一律用 `Controls.hint(action)` / `ui._key_tag()`；新面板别忘了 `_on_device_changed` 的重画分支。
- **改敌人 AI**：`enemy.gd.step`（移动/安全区绕行/开火）与 `run.gd._next_enemy_position`（路线刷新）；`_find_enemy_spawn` 只作路线缺失时的回退。不要破坏“视野内炮口、视野外 820”的入场规则。
- **改地图流式**：`galaxy.gd.ensure_around` / `_generate_chunk`、`route.gd`、`backdrop.gd`、`run.gd._update_spawns` 的物质补充；改完在远点（如 120000px）验证仍有一天体与背景，并跑路线自测。
- **改文档/截图**：截图由导出包生成，不要用编辑器截图冒充；`docs/.gdignore` 防止 Godot 导入 docs 内的 PNG。

## Git 约定

- 当前在 `main` 分支；`origin` 为 <https://github.com/Moonlark-Dev/EscapeGravity.git>（公开，MIT）。
- 提交信息用中文或英文均可，建议 `type(scope): subject`，例如：
  - `fix(mobile): 技能键移到右侧并放大`
  - `fix(world): 背景改为相机锚定`
  - `docs: 更新 1.0.8 验证记录`
- 一个提交只做一类改动；不要把一个功能、格式化、文档混在一起。
- 提交前检查：
  ```bash
  git status --short --ignored
  ```
  确认没有 `build/`、`dist/`、`keystore/`、`.godot/`、`__pycache__/` 被跟踪。
- **不要**在没有用户明确要求时 `git tag`、`git push`、创建 Release 或上传 APK/zip。
- 发版流程：改版本与文档 → 推送 `main` → 等 Actions 绿色 → 推送 `vX.Y.Z` tag（触发 `release` job）。Android APK 仍由本地导出后手工附到 Release（CI 不接触签名密钥）。

## 已知限制

- Android 没有真机实测；只做了导出、签名、aapt2 静态检查和同 PCK 的 Linux 运行验证。
- Windows exe 未做商业代码签名，首次运行可能出现 SmartScreen。
- 触屏/手柄未做 UI 焦点导航：菜单（设置/玩法说明/音量）仍需要点击/触摸；手柄可直接 A 开始、Start 暂停、方向键选卡与 A 再来一局。
- 仅中文 UI；没有多语言。
- 激光、中途存档、meta 解锁未实现（技能替换已在 1.3.0 补齐，见 `docs/DESIGN_MAP.md` 的差异 / 取舍表）。
- 音效为程序化合成占位，未做人耳母带试听。
- 低端 Android 帧率未做基准；掉帧时优先减少物质数量与星云层数。
