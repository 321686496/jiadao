const fs=require('fs');const p='app/test/car_catalog_test.dart';let s=fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');if(s.includes('真实考场底图'))process.exit(0);const marker="  test('未知车型回退到第一台车', () {";const add=`  test('真实考场底图资源存在', () async {
    for (final file in const [
      'assets/scenes/driving_school/hero.png',
      'assets/scenes/driving_school/top.png',
    ]) {
      final data = await rootBundle.load(file);
      expect(data.lengthInBytes, greaterThan(1000), reason: file);
    }
  });

`;if(!s.includes(marker))throw new Error('marker');s=s.replace(marker,add+marker);fs.writeFileSync(p,s);console.log('scene asset test added');
