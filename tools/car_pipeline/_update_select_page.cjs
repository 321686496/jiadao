const fs=require('fs');const p='app/lib/features/simulate/sim_select_page.dart';let s=fs.readFileSync(p,'utf8');
s=s.replace("    final passed = store.data.simPassed.length;\n", "    final passed = store.data.simPassed.length;\n    final brandLine = SimCarSelection.brands.join(' / ');\n    final carLine = '车型：${kSimCars.length} 款 · $brandLine';\n");
const old="            '车型：宝马 M4 Competition / M4 (F82)、奥迪 RS7 Sportback / R8、大众高尔夫 Mk2、特斯拉 Model 3\\n'\n            '3D 模型均来自 Sketchfab，授权 CC BY 4.0，作者与原始链接见 assets/models/car/CREDITS.md\\n'\n            '车标与车型名称为各自品牌商标，此处仅用于识别车辆，不代表品牌授权或官方背书',";
const neu="            '$carLine\\n'\n            '3D 模型均来自 Sketchfab，授权 CC BY 4.0，作者与原始链接见 assets/models/car/CREDITS.md\\n'\n            '车标与车型名称为各自品牌商标，此处仅用于识别车辆，不代表品牌授权或官方背书',";
if(!s.includes(old))throw new Error('footer marker');s=s.replace(old,neu);fs.writeFileSync(p,s);
