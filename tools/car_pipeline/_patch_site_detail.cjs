const fs=require('fs');const p='app/lib/features/simulate/sim_site.dart';let s=fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');const read=f=>fs.readFileSync('tools/car_pipeline/'+f,'utf8').replace(/\r\n/g,'\n');
const marker='    final t = b.map((e) => P3(e.x, y0 + h, e.z)).toList();\n';if(!s.includes(marker))throw new Error('t marker');s=s.replace(marker,marker+read('_box_shadow.txt'));
const wheelStop='  void _drawWheelStop(Canvas canvas, SimCamera cam, double x, double z) {';if(!s.includes(wheelStop))throw new Error('wheelstop marker');s=s.replace(wheelStop,read('_building.txt')+wheelStop);
const coneStart=s.indexOf('  void _drawCone(Canvas canvas, SimCamera cam, double x, double z) {');const fenceStart=s.indexOf('  void _drawFence(',coneStart);if(coneStart<0||fenceStart<0)throw new Error('cone markers');s=s.slice(0,coneStart)+read('_cone.txt')+s.slice(fenceStart);
const oldB=`    add(sx + 20, 66, () => _drawBox3(canvas, cam, sx + 20, 66, 16, 9, 7.2,
        color: const Color(0xFFD9DCD6), topColor: const Color(0xFFB7BDB6)));
    add(sx - 21, 60, () => _drawBox3(canvas, cam, sx - 21, 60, 12, 8, 4.6,
        color: const Color(0xFFCFD4CE), topColor: const Color(0xFFB0B6B0)));`;
const newB=`    add(sx + 20, 66, () => _drawBuilding(canvas, cam, sx + 20, 66, 16, 9, 7.2,
        color: const Color(0xFFD9DCD6), topColor: const Color(0xFFB7BDB6)));
    add(sx - 21, 60, () => _drawBuilding(canvas, cam, sx - 21, 60, 12, 8, 4.6,
        color: const Color(0xFFCFD4CE), topColor: const Color(0xFFB0B6B0)));`;
if(!s.includes(oldB))throw new Error('building calls marker');s=s.replace(oldB,newB);
fs.writeFileSync(p,s);console.log('site detail added');
