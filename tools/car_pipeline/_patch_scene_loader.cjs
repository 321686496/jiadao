const fs=require('fs');const p='app/lib/features/simulate/sim_page.dart';let s=fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');
s=s.replace('  SimCarSprites? _carSprites;\n','  SimCarSprites? _carSprites;\n  SimSceneArt? _sceneArt;\n');
s=s.replace('    _loadCarSprites();\n','    _loadCarSprites();\n    _loadSceneArt();\n');
const method=`  Future<void> _loadSceneArt() async {
    try {
      final images = await Future.wait([
        _loadImage('assets/scenes/driving_school/hero.png'),
        _loadImage('assets/scenes/driving_school/top.png'),
      ]);
      if (!mounted) {
        for (final image in images) {
          image.dispose();
        }
        return;
      }
      _sceneArt?.dispose();
      setState(() {
        _sceneArt = SimSceneArt(hero: images[0], top: images[1]);
      });
    } catch (error) {
      debugPrint('Scene art load failed: \$error');
    }
  }

`;const marker='  void _reset() {';if(!s.includes(marker))throw new Error('reset marker');s=s.replace(marker,method+marker);
s=s.replace('    _carSprites?.dispose();\n    SystemChrome.setPreferredOrientations','    _carSprites?.dispose();\n    _sceneArt?.dispose();\n    SystemChrome.setPreferredOrientations');
const oldPainter='painter: SimPainter(_engine, _engine.elapsed,\n                      carSprites: _carSprites),';const newPainter='painter: SimPainter(_engine, _engine.elapsed,\n                      carSprites: _carSprites, sceneArt: _sceneArt),';if(!s.includes(oldPainter))throw new Error('painter call marker');s=s.replace(oldPainter,newPainter);
fs.writeFileSync(p,s);console.log('scene art loader added');
