const fs=require('fs');const p='app/test/car_catalog_test.dart';let s=fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');if(s.includes('默认车型具备多视角'))process.exit(0);const marker="  test('未知车型回退到第一台车', () {";const add=`  test('默认车型具备多视角车外精灵', () async {
    for (final file in const [
      'assets/models/car/bmw_530li/chase.png',
      'assets/models/car/bmw_530li/chase_l.png',
      'assets/models/car/bmw_530li/chase_r.png',
    ]) {
      final data = await rootBundle.load(file);
      expect(data.lengthInBytes, greaterThan(1000), reason: file);
    }
  });

`;if(!s.includes(marker))throw new Error('marker');s=s.replace(marker,add+marker);fs.writeFileSync(p,s);console.log('multiangle test added');
