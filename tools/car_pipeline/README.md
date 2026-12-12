# 车模接入流水线

把 Sketchfab 上明确标注 **CC BY 4.0 / CC0** 的量产车模型，离线渲染成驾驶模拟需要的
四视角透明 PNG：`card.png`、`chase.png`、`top.png`、`cockpit.png`。

本仓库只保存渲染后的 PNG 精灵图，不随项目分发原始 GLB / 模型文件。

## 依赖

```powershell
cd tools/car_pipeline
npm install
```

需要本机安装 Google Chrome，默认路径：

```text
C:\Program Files\Google\Chrome\Application\chrome.exe
```

## 车型配置

在 `selection.json` 中维护车型：

```json
{
  "id": "bmw_530li",
  "brand": "宝马",
  "name": "530Li",
  "uid": "e81bcaf6dc0b42638b3386bc2f870286",
  "length": 5.10,
  "height": 1.50,
  "cockpit": {
    "driverX": 0.36,
    "eyeY": 1.12,
    "eyeZ": -0.08
  },
  "glassMaterials": ["可选：挡风玻璃材质名"],
  "hideMaterials": ["可选：需要隐藏的线框/辅助材质"]
}
```

字段说明：

- `uid`：Sketchfab 模型 UID。
- `length` / `height`：真实车长、车高（米），用于比例归一化。
- `cockpit.driverX`：驾驶员相对车体中心的横向位置，左舵通常 0.33~0.38。
- `cockpit.eyeY`：眼睛离地高度（米），会作为自动机位搜索的候选。
- `cockpit.eyeZ`：驾驶员相对车体中心的前后比例；负值偏后、正值偏前。
- `glassMaterials`：模型材质名清晰时直接指定挡风玻璃，避免误删内饰。
- `hideMaterials`：例如 Cadillac CT5 的 `edge_color000255` 辅助线框。

## 渲染

先刷新作者、许可证和原始页面信息：

```powershell
node fetch_meta.mjs
```

单台调试：

```powershell
node render_cars.mjs --only audi_a6_c8 --force
```

只重做座舱：

```powershell
node render_cars.mjs --only audi_a6_c8 --force --cockpit-only
```

批量：

```powershell
node render_cars.mjs --force
```

输出写入：

```text
app/assets/models/car/<id>/
  card.png      三分之四前视，车型卡片
  chase.png     车尾正后方，第三人称
  top.png       俯视，车头朝上
  cockpit.png   驾驶位第一视角，挡风玻璃区域透明
```

## 渲染逻辑

- 用 `focusOnVisibleGeometries` 找模型真实中心，不依赖默认 camera target。
- 关闭 camera constraints，允许眼位进入驾驶室。
- 通过轮询 `getNodeMap` 判断模型是否就绪，不依赖可能不触发的 `viewerready`。
- 顶视关闭地面阴影，并按 PCA 车轴把车头转正。
- 座舱先按材质名隐藏玻璃；没有语义名称时，逐个隐藏材质并测量
  “挡风玻璃透明增量 + 仪表台保留率”，避免把内饰一起删掉。
- 座舱会在多组前后位置、眼高之间自动评分：要求挡风玻璃有透视、
  仪表台和方向盘保留、两侧 A 柱不过度缺失。
- 对模型单位过大/过小的车也按真实车长归一化；每次渲染通过新 page 隔离，
  避免 WebGL 上下文堆积。

## 登记到 App

1. `app/pubspec.yaml` 增加 `assets/models/car/<id>/`。
2. `app/lib/features/simulate/car_catalog.dart` 增加一条 `SimCarModel`。
3. `app/assets/models/car/CREDITS.md` 增加作者、原始页面、CC BY 4.0 链接。
4. 运行：

```powershell
cd app
flutter analyze
flutter test
```

`test/gallery/` 会重新生成 18 台车的车外与座舱预览；`test/scenes/` 会重新生成考场场景图。

## 许可与商标

- 只接受明确标注 CC BY 4.0 / CC0、允许商用的模型。
- CC BY 4.0 必须保留作者署名、许可证链接并说明修改。
- CC BY 只授予模型著作权许可，**不授予商标许可**。
- 正式商业发行前应取得相关品牌授权，或在渲染阶段遮盖车标与品牌文字。

## 真实考场场景底图

场景底图来自 Sketchfab 上 CC BY 4.0 的 `Map - Driving School 3D Parking`：

https://sketchfab.com/3d-models/map-driving-school-3d-parking-ded6e9655eb44e1c8b620258eeebb28b

重新渲染：

```powershell
node render_scene_assets.mjs
```

输出：

```text
app/assets/scenes/driving_school/
  hero.png   天空、建筑与远景背景
  top.png    俯视考场地图
```

App 用 `hero.png` 作为天空/建筑背景，用 `top.png` 作为俯视考场底图；
原始 3D 场景不随仓库分发。署名与许可证见
`app/assets/scenes/CREDITS.md`。
