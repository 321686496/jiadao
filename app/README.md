# jiadao

Flutter 驾考学习 + 驾驶模拟应用。

## 车模资源与授权

模拟器提供 6 台真实量产车型，每台车都有独立标定的驾驶位与真实内饰：

- 宝马 M4 Competition（G82）、宝马 M4（F82）
- 奥迪 RS7 Sportback、奥迪 R8
- 大众高尔夫 Mk2
- 特斯拉 Model 3

模型均来自 Sketchfab，授权为 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)，
允许商用与修改。逐车型的作者、原始链接、修改说明见
[`assets/models/car/CREDITS.md`](assets/models/car/CREDITS.md)。

项目使用离线预渲染的透明 PNG 精灵图（`assets/models/car/<carId>/`）：
`chase.png` 车外尾随、`top.png` 俯视、`cockpit.png` 驾驶位第一视角、`card.png` 车型卡片。
座舱图保留透明挡风玻璃区域，运行时直接叠在实时道路场景上，因此内饰与道路透视是对齐的。

### 商标说明

车标、格栅徽标与车型名称属于各自品牌商标。CC BY 4.0 只覆盖模型著作权，不授予商标许可。
本项目仅用于驾驶教学演示与车辆识别，不代表任何品牌授权、赞助或官方背书。
正式商业发行前建议取得品牌商标许可，或在渲染阶段替换/遮盖车标并避免暗示官方关系。

### 追加车型

完整流水线见 [`../tools/car_pipeline/README.md`](../tools/car_pipeline/README.md)：

1. 用 `tools/car_pipeline/fetch_sketchfab.mjs` 下载明确 CC BY / CC0 的 GLB；
2. 用 `tools/car_pipeline/render_cars.mjs` 生成 `chase/top/cockpit/card` 四张图；
3. 在 `lib/features/simulate/car_catalog.dart` 注册，并把作者/许可/来源补进 CREDITS.md。

`SKETCHFAB_API_TOKEN` 只在下载步骤需要，运行 App 与测试都不依赖网络。

### 已选好、待下载的车型

以下三台已在 Sketchfab 找到 **CC BY 4.0** 且允许下载的模型，
因 Sketchfab 下载接口需要账号 Token，暂未落盘：

| 车型 | Sketchfab | 作者 | 许可 | 面数 |
| --- | --- | --- | --- | --- |
| 凯迪拉克 CT5 2020 | `a69e0f4d3dba4aa992abe356857e90d7` | Vladi | CC BY 4.0 | 323k |
| 奥迪 A8 / S8 (D4) | `44f95a01a6774b07b3a7fb7fa5bafc7b` | Merc_TV | CC BY 4.0 | 355k |
| 大众 Passat B8（迈腾） | `41af8da6d8054229ba1f462cd25ba0b4` | Nieve5677 | CC BY 4.0 | 394k |

提供 Token 后可直接运行：

```powershell
$env:SKETCHFAB_API_TOKEN = "你的 token"
cd tools/car_pipeline
npm install
node fetch_sketchfab.mjs --uids a69e0f4d3dba4aa992abe356857e90d7,44f95a01a6774b07b3a7fb7fa5bafc7b,41af8da6d8054229ba1f462cd25ba0b4
```