const fs=require('fs');const p='app/lib/features/simulate/engine.dart';let s=fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');const read=f=>fs.readFileSync('tools/car_pipeline/'+f,'utf8').replace(/\r\n/g,'\n');
const old=`    // 车身姿态：侧倾 + 悬挂起伏 + 轻微俯仰
    canvas.save();
    final pivot = rect.center;
    canvas.translate(pivot.dx, pivot.dy + engine.bodyBob * 26);
    canvas.rotate(engine.bodyRoll);
    canvas.scale(1.0, 1.0 + engine.bodyPitch * .5);
    canvas.translate(-pivot.dx, -pivot.dy);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      rect,
      Paint()..filterQuality = FilterQuality.high,
    );
    canvas.restore();
    _drawCarGlow(canvas, cam, sprites);
`;if(!s.includes(old))throw new Error('car pose marker');s=s.replace(old,read('_car_pose.txt'));
const marker='  void _drawCarGlow(Canvas canvas, SimCamera cam, SimCarSprites sprites) {';if(!s.includes(marker))throw new Error('glow marker');s=s.replace(marker,read('_wheel_contacts.txt')+marker);
fs.writeFileSync(p,s);console.log('wheel contacts added');
