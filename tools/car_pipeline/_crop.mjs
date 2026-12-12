import sharp from 'sharp';
await sharp('E:/Project/jiakaobaodian/app/test/goldens/chase.png').extract({ left: 220, top: 110, width: 420, height: 170 }).resize({ width: 840 }).toFile('E:/Project/jiakaobaodian/app/test/goldens/_crop_cones.png');
console.log('ok');
