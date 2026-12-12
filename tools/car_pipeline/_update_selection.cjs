const fs = require('fs');
const p = 'E:/Project/jiakaobaodian/tools/car_pipeline/selection.json';
const cars = JSON.parse(fs.readFileSync(p, 'utf8'));
for (const c of cars) {
  if (c.id === 'audi_a8_d4') {
    c.uid = '034ca2941e704dcfb286cd1800c08e08';
    c.length = 5.27;
    c.cockpit = { driverX: 0.37, eyeY: 1.18, eyeZ: -0.09 };
  }
  if (c.id === 'porsche_911') {
    c.uid = '86b221dd27514b408f8a8ed4e625bbea';
    c.length = 4.535;
    c.cockpit = { driverX: 0.33, eyeY: 1.03, eyeZ: -0.05 };
  }
}
fs.writeFileSync(p, JSON.stringify(cars, null, 2) + '\n');
console.log(cars.map(c => `${c.id} ${c.uid} ${c.length}`).join('\n'));
