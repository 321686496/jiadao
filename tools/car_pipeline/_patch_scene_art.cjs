const fs=require('fs');const p='app/lib/features/simulate/engine.dart';let s=fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');const add=fs.readFileSync('tools/car_pipeline/_scene_backdrop.txt','utf8').replace(/\r\n/g,'\n');
const cls=`class SimSceneArt {
  final ui.Image hero;
  final ui.Image top;

  SimSceneArt({required this.hero, required this.top});

  void dispose() {
    hero.dispose();
    top.dispose();
  }
}

`;const marker='class SimPainter extends CustomPainter {';if(!s.includes(marker))throw new Error('painter marker');s=s.replace(marker,cls+marker);
s=s.replace('  final SimCarSprites? carSprites;\n  SimPainter(this.engine, this.t, {this.topOverride, this.carSprites});','  final SimCarSprites? carSprites;\n  final SimSceneArt? sceneArt;\n  SimPainter(this.engine, this.t,\n      {this.topOverride, this.carSprites, this.sceneArt});');
const oldSky='    _drawSky(canvas, size, horizon);\n    _drawSkyline(canvas, size, horizon);\n    _drawGround(canvas, size, horizon);';const newSky='    _drawSky(canvas, size, horizon);\n    if (sceneArt != null) {\n      _drawSceneBackdrop(canvas, size, horizon, chase);\n    } else {\n      _drawSkyline(canvas, size, horizon);\n    }\n    _drawGround(canvas, size, horizon);';if(!s.includes(oldSky))throw new Error('sky block');s=s.replace(oldSky,newSky);
const vignette='  void _drawVignette(Canvas canvas, Size size) {';s=s.replace(vignette,add+vignette);
const topStart='  void _paintTop(Canvas canvas, Size size) {\n    canvas.drawRect(\n        Offset.zero & size, Paint()..color = const Color(0xFF11161A));';const topNew='  void _paintTop(Canvas canvas, Size size) {\n    canvas.drawRect(\n        Offset.zero & size, Paint()..color = const Color(0xFF11161A));\n    _drawSceneTopBackdrop(canvas, size);';if(!s.includes(topStart))throw new Error('top start');s=s.replace(topStart,topNew);
fs.writeFileSync(p,s);console.log('scene art integrated');
