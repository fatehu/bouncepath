# Bouncepath

[![Verify](https://github.com/fatehu/bouncepath/actions/workflows/verify.yml/badge.svg)](https://github.com/fatehu/bouncepath/actions/workflows/verify.yml) · [Public API](pkg.generated.mbti) · [MIT](LICENSE)

Analytic 2D ricochet paths, sensor events and replayable puzzle witnesses for MoonBit.

用一道反弹谜题试试。三个目标分散在圆桌上，球只有 780 单位行程，每次反弹额外扣 12。把一圈分成 720 个方向后，求解器找到一段跨 27 个采样点的可行区间。选中间的第 482 号方向，也就是 241°，一杆就能按顺序碰到三个目标。

![默认场景实际回放，三枚绿色目标均已命中](docs/preview.png)

## 快速运行

安装 [MoonBit 工具链](https://www.moonbitlang.com/download/)，克隆项目后在根目录执行。核心计算和命令行无需 Node。

```sh
moon check --deny-warn
moon test
moon run cmd/check
moon run cmd/check -- --example
```

前一条运行命令输出求解报告，后一条打印可编辑的场景。自定义场景用单个 JSON 参数传入。以下命令适用于 Bash。

```sh
scene=$(moon run cmd/check -- --example)
moon run cmd/check -- "$scene"
```

命令本身的退出码为 0 时有覆盖方案，为 1 时有目标未被采样命中，为 2 时输入或求解失败。没有目标时方案是空数组。没有方案时 JSON 省略 `plan`。

### 浏览器实验台

在 Node.js 22 下执行下面两条命令，双击生成的 `_build/bouncepath.html` 即可离线使用，无需服务器或 npm 依赖。

```sh
moon build --target js --release
node tools/build-demo.mjs
```

在球台上拖动可改变朝向。选择“矩形多球”，依次点右侧三个推荐角度，逐杆检查各自覆盖的目标。“镜像发射”会同时显示两条独立轨迹。展开页面底部的 JSON 可修改完整场景。导出的报告同时保留输入、采样方案和当前试射结果。

### 直接调用

以下是可执行的 [quickstart_test.mbt](quickstart_test.mbt)。在同一模块的外部测试中用 `@bouncepath` 引用包。其他 MoonBit 项目引入本模块后，在 `moon.pkg` 中导入 `"fatehu/bouncepath"`。

```moonbit
test "a one-shot witness replays on the same table" {
  let level = @bouncepath.example()
  let table = level.build()
  let grid = table.survey(level.launch, bins=720)
  guard grid.shortest() is Some([aim]) else {
    fail("expected one covering shot")
  }
  let shot = table.fire(level.launch, aim.angle)
  assert_true(shot.complete)
  assert_eq(shot.entries.length(), 3)
  assert_eq(aim.bin, 482)
  let path = shot.paths[0]
  assert_eq(path.between(-1, path.length), [0, 1, 2])
  assert_eq(path.at(0), Some(level.launch.origin))
}
```

## 坐标、碰撞与回放

- 所有坐标使用统一长度单位。圆桌 `["Ring", r]` 以原点为中心。矩形 `["Rect", w, h]` 的两个参数分别是半宽和半高。角度用弧度，方向为 `(cos θ, sin θ)`。演示窗口中 y 轴向下。
- 追踪球心时，外墙向内缩一个球半径，圆形障碍和目标向外扩同样的距离。起点必须严格位于可行区域内部。扩张后相切或重叠的固体会被拒绝。目标可重叠，只记录每个目标的首次进入。
- 圆形障碍的切线不改变方向，矩形角点同时翻转两个方向分量。长度容差取最大半轴的 `1e-11` 倍。极小间隙或几乎相切的轨迹会受浮点精度影响。
- `Trace.at(d)` 以实际路径长度定位，反弹费用不计入路径。以 `Trace.between(previous, current)` 提取半开区间 `(previous, current]` 内的事件。首次查询用负起点可包含出发时的接触。
- `mirror=true` 时只对第二个起点和初速度做 x 轴坐标取反，桌面布局保持不变。两条路径相互穿过，合并时每个目标保留最早事件。同距时主球优先。

## 搜索的保证和边界

`survey` 检查 `phase + 2πi / bins`，其中 `0 ≤ i < bins`。支持 1 至 65,536 个方向、最多 16 个目标和绝对值不超过 2π 的相位。每个方向对应一个目标位集。相连的一杆全中方向组成窗口，首尾相接时会合并。

每杆都从原点位重新发射，已触发的目标仍然可穿过。为求最少杆数，先把单杆能覆盖的集合传播到其子集，再按最低位目标划分剩余集合，用动态规划保留每组的实际发射角。令目标数为 n，搜索后的集合求解最坏时间为 O(bins + n·2ⁿ + 3ⁿ)，额外空间为 O(2ⁿ)。接近上限的配置建议先在命令行评估。

**最优性限于采样网格。** 未命中的目标可能落在两个采样角之间。可通过改变 `phase` 或加密采样复核。达到反弹上限时，单杆结果有 `BounceLimit` 标记，整轮搜索会报告 `Incomplete`，不会把截断结果计为未命中。本库不模拟旋转、摩擦、重力或移动障碍。

## 验证与参考

```sh
moon build --target js --release
node tools/replay.mjs
node tools/check-cli.mjs
node tools/check-docs.mjs
```

[独立校验脚本](tools/replay.mjs) 把矩形展开成平铺平面，在直线上计算目标镜像的首次接触，逐项核对 720 个角度与 4 个目标。另有穷举对照、角点、切线、空目标、跨零窗口和镜像并发命中测试。CI 在 wasm-gc、wasm、JS、native 上检查、构建并运行测试。

几何背景可参阅 [Box2D 形状与射线查询文档](https://box2d.org/documentation/md_collision.html)。本仓库独立实现静态圆和矩形上的几何求交，未引入外部物理引擎。

## 开发与许可

核心包只依赖 MoonBit 标准库。项目使用 [MIT](LICENSE) 许可。实现、测试和文档均使用 OpenAI Codex 辅助完成。桌面截图来自本仓库的离线演示。
