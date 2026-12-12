import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiadao/features/simulate/car_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('车型库包含多品牌与多车型', () {
    expect(kSimCars.length, 18);
    expect(kSimCars.map((car) => car.id).toSet().length, kSimCars.length);
    for (final brand in const [
      '宝马',
      '奥迪',
      '大众',
      '奔驰',
      '凯迪拉克',
      '保时捷',
      '沃尔沃',
      '丰田',
      '本田',
      '比亚迪',
      '特斯拉'
    ]) {
      expect(kSimCars.where((car) => car.brand == brand).length,
          greaterThanOrEqualTo(1));
    }
    expect(SimCarSelection.ofBrand('宝马').length, 3);
    expect(SimCarSelection.ofBrand('奥迪').length, 4);
    expect(SimCarSelection.ofBrand('大众').length, 3);
  });

  test('真实考场底图资源存在', () async {
    for (final file in const [
      'assets/scenes/driving_school/hero.png',
      'assets/scenes/driving_school/panorama.jpg',
      'assets/scenes/driving_school/top.png',
    ]) {
      final data = await rootBundle.load(file);
      expect(data.lengthInBytes, greaterThan(1000), reason: file);
    }
  });

  test('默认车型具备多视角车外精灵', () async {
    for (final file in const [
      'assets/models/car/bmw_530li/chase.png',
      'assets/models/car/bmw_530li/chase_l.png',
      'assets/models/car/bmw_530li/chase_r.png',
    ]) {
      final data = await rootBundle.load(file);
      expect(data.lengthInBytes, greaterThan(1000), reason: file);
    }
  });

  test('未知车型回退到第一台车', () {
    expect(SimCarSelection.byId('not-a-car').id, kSimCars.first.id);
    expect(SimCarSelection.byId(null).id, kSimCars.first.id);
  });

  test('每台车的四张资源都存在且非空', () async {
    for (final car in kSimCars) {
      for (final file in const [
        'chase.png',
        'top.png',
        'cockpit.png',
        'card.png'
      ]) {
        final data = await rootBundle.load(car.asset(file));
        expect(data.lengthInBytes, greaterThan(1000),
            reason: '${car.id}/$file');
      }
    }
  });
}
