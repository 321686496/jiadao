import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 一台可驾驶的量产车型。
///
/// 资源目录约定（每台车独立预渲染）：
///   assets/models/car/<id>/chase.png     车外尾随视角（透明底）
///   assets/models/car/<id>/top.png       俯视视角（透明底，车头朝上）
///   assets/models/car/<id>/cockpit.png   驾驶位第一视角（透明挡风玻璃）
///   assets/models/car/<id>/card.png      车型卡片（三分之四前视）
@immutable
class SimCarModel {
  const SimCarModel({
    required this.id,
    required this.brand,
    required this.name,
    required this.year,
    required this.bodyType,
    required this.power,
    required this.accent,
    required this.widthMeters,
    required this.lengthMeters,
    required this.heightMeters,
    required this.credit,
    required this.license,
    required this.sourceUrl,
  });

  final String id;
  final String brand;
  final String name;
  final String year;
  final String bodyType;
  final String power;
  final String accent;
  final double widthMeters;
  final double lengthMeters;
  final double heightMeters;
  final String credit;
  final String license;
  final String sourceUrl;

  String get assetDir => 'assets/models/car/$id';

  String asset(String file) => '$assetDir/$file';

  String get title => '$brand $name';
}

/// 已接入的真实量产车型。
///
/// 所有模型均来自 Sketchfab 上标注为 CC BY 4.0 的作品，
/// 允许商用与二次修改，但必须保留作者署名。详见 assets/models/car/CREDITS.md。
const List<SimCarModel> kSimCars = <SimCarModel>[
  SimCarModel(
    id: 'bmw_m4_competition',
    brand: '宝马',
    name: 'M4 Competition',
    year: '2021',
    bodyType: '双门轿跑',
    power: '3.0T 直六 · 后驱',
    accent: '#1C69D4',
    widthMeters: 2.012,
    lengthMeters: 4.547,
    heightMeters: 1.381,
    credit: '𝙎𝙍𝙏 𝙋𝙚𝙧𝙛𝙤𝙧𝙢𝙖𝙣𝙘𝙚™',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/bmw-m4-competition-m-package-5c0a2dafb1ad408d9fc9eeef9aee531b',
  ),
  SimCarModel(
    id: 'bmw_m4_f82',
    brand: '宝马',
    name: 'M4 (F82)',
    year: '2015',
    bodyType: '双门轿跑',
    power: '3.0T 直六 · 后驱',
    accent: '#E4002B',
    widthMeters: 2.000,
    lengthMeters: 4.549,
    heightMeters: 1.418,
    credit: 'Black Snow',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/bmw-m4-f82-8e87379f40fd40dcac0a751e22c1a188',
  ),
  SimCarModel(
    id: 'bmw_530li',
    brand: '宝马',
    name: '530Li',
    year: '2021',
    bodyType: '四门豪华轿车',
    power: '2.0T 四缸 · 后驱',
    accent: '#2D5C88',
    widthMeters: 1.870,
    lengthMeters: 5.100,
    heightMeters: 1.500,
    credit: 'Nieve5677',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/bmw-5-series-g30-2021-e81bcaf6dc0b42638b3386bc2f870286',
  ),
  SimCarModel(
    id: 'audi_rs7',
    brand: '奥迪',
    name: 'RS7 Sportback',
    year: '2014',
    bodyType: '四门性能轿跑',
    power: '4.0T V8 · 四驱',
    accent: '#C4002F',
    widthMeters: 2.047,
    lengthMeters: 4.761,
    heightMeters: 1.438,
    credit: 'drbanana',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/audi-rs7-2014-384931e3cff9451db310bc74e45b99b6',
  ),
  SimCarModel(
    id: 'audi_r8',
    brand: '奥迪',
    name: 'R8',
    year: '2008',
    bodyType: '中置跑车',
    power: '4.2 V8 · 四驱',
    accent: '#8C8F94',
    widthMeters: 2.015,
    lengthMeters: 4.236,
    heightMeters: 1.221,
    credit: 'Randomness',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/audi-r8-0e5c6feed3ff489093e33e686dd8f796',
  ),
  SimCarModel(
    id: 'audi_a6_c8',
    brand: '奥迪',
    name: 'A6L',
    year: '2021',
    bodyType: '四门行政轿车',
    power: '3.0T V6 · 四驱',
    accent: '#28516F',
    widthMeters: 1.890,
    lengthMeters: 5.050,
    heightMeters: 1.460,
    credit: 'Mona x Supercars',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/audi-a6-55-tfsi-quattro-c8-04925f2cea0c4090a58d13d88e3f16d9',
  ),
  SimCarModel(
    id: 'audi_a8_d4',
    brand: '奥迪',
    name: 'A8L',
    year: '2011',
    bodyType: '四门旗舰轿车',
    power: '3.0T V6 · 四驱',
    accent: '#1D3B52',
    widthMeters: 1.950,
    lengthMeters: 5.270,
    heightMeters: 1.490,
    credit: 'Nieve5677',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/2011-audi-a8-034ca2941e704dcfb286cd1800c08e08',
  ),
  SimCarModel(
    id: 'vw_golf_mk2',
    brand: '大众',
    name: '高尔夫 Mk2',
    year: '1984',
    bodyType: '两厢掀背',
    power: '1.8 化油器 · 前驱',
    accent: '#E07B26',
    widthMeters: 1.872,
    lengthMeters: 3.814,
    heightMeters: 1.354,
    credit: 'ARDmation',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/volkswagen-golf-ii-740500f10bc94e7a91c2290e445fcb39',
  ),
  SimCarModel(
    id: 'vw_magotan_b8',
    brand: '大众',
    name: '迈腾 B8',
    year: '2019',
    bodyType: '四门中型轿车',
    power: '2.0T 四缸 · 前驱',
    accent: '#2B4C7E',
    widthMeters: 1.830,
    lengthMeters: 4.870,
    heightMeters: 1.460,
    credit: '007',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/2019-volkswagen-passat-20-tsi-a043500349fc4f61973793a5b23984f9',
  ),
  SimCarModel(
    id: 'vw_tiguan_l',
    brand: '大众',
    name: '途观 L',
    year: '2022',
    bodyType: '中型 SUV',
    power: '2.0T 四缸 · 四驱',
    accent: '#1F6B5B',
    widthMeters: 1.840,
    lengthMeters: 4.730,
    heightMeters: 1.670,
    credit: '007',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/2022-volkswagen-tiguan-l-1d7d043003df486aa66f83f566553634',
  ),
  SimCarModel(
    id: 'merc_e300',
    brand: '奔驰',
    name: 'E 300 L',
    year: '2022',
    bodyType: '四门豪华轿车',
    power: '2.0T 四缸 · 后驱',
    accent: '#7A8C99',
    widthMeters: 1.860,
    lengthMeters: 5.070,
    heightMeters: 1.470,
    credit: 'Merc_TV',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/mercedes-benz-w213-2016-2023-dd08667063514040aa27387803bc6e8d',
  ),
  SimCarModel(
    id: 'cadillac_ct5',
    brand: '凯迪拉克',
    name: 'CT5',
    year: '2020',
    bodyType: '四门运动轿车',
    power: '2.0T 四缸 · 后驱',
    accent: '#B08D57',
    widthMeters: 1.880,
    lengthMeters: 4.920,
    heightMeters: 1.450,
    credit: 'David_Holiday',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/cadillac-ct5-fee53419bf07472abec92f155de467a7',
  ),
  SimCarModel(
    id: 'porsche_911',
    brand: '保时捷',
    name: '911 Turbo S',
    year: '2021',
    bodyType: '双门高性能跑车',
    power: '3.8T 水平对置六缸 · 四驱',
    accent: '#B12A2A',
    widthMeters: 1.850,
    lengthMeters: 4.535,
    heightMeters: 1.300,
    credit: '007',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/2021-porsche-911-turbo-s-992-86b221dd27514b408f8a8ed4e625bbea',
  ),
  SimCarModel(
    id: 'volvo_xc60',
    brand: '沃尔沃',
    name: 'XC60',
    year: '2023',
    bodyType: '中型豪华 SUV',
    power: '2.0T 轻混 · 四驱',
    accent: '#2E5B66',
    widthMeters: 1.900,
    lengthMeters: 4.710,
    heightMeters: 1.660,
    credit: 'tonielpro520',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/2023-volvo-xc60-986e54be12664ff59d0748d003883ace',
  ),
  SimCarModel(
    id: 'toyota_camry',
    brand: '丰田',
    name: '凯美瑞',
    year: '2023',
    bodyType: '四门中型轿车',
    power: '2.5L 混动 · 前驱',
    accent: '#C8102E',
    widthMeters: 1.840,
    lengthMeters: 4.880,
    heightMeters: 1.450,
    credit: 'sultan',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/toyota-camry-v80-98c70e5aa53446728fea4d8f448bbf33',
  ),
  SimCarModel(
    id: 'honda_accord',
    brand: '本田',
    name: '雅阁',
    year: '2024',
    bodyType: '四门中型轿车',
    power: '1.5T 四缸 · 前驱',
    accent: '#B5121B',
    widthMeters: 1.860,
    lengthMeters: 4.980,
    heightMeters: 1.450,
    credit: 'Nazh Design',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/2024-honda-accord-89820f6164ec491da844f286b612d8d4',
  ),
  SimCarModel(
    id: 'byd_han',
    brand: '比亚迪',
    name: '汉 EV',
    year: '2023',
    bodyType: '四门纯电轿车',
    power: '纯电 · 四驱',
    accent: '#0C2340',
    widthMeters: 1.910,
    lengthMeters: 4.980,
    heightMeters: 1.500,
    credit: 'dianwei768',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/byd-han-32534b0677de43e39c2dc7d520f9056c',
  ),
  SimCarModel(
    id: 'tesla_model3',
    brand: '特斯拉',
    name: 'Model 3',
    year: '2018',
    bodyType: '四门轿车',
    power: '纯电 · 后驱',
    accent: '#E31937',
    widthMeters: 2.079,
    lengthMeters: 4.576,
    heightMeters: 1.416,
    credit: 'Ameer Studio',
    license: 'CC BY 4.0',
    sourceUrl:
        'https://sketchfab.com/3d-models/tesla-2018-model-3-5ef9b845aaf44203b6d04e2c677e444f',
  ),
];

/// 当前选中的车型（持久化在 SharedPreferences）。
class SimCarSelection {
  static const String prefsKey = 'sim.car.v2';
  static String _id = 'bmw_530li';

  static String get id => _id;

  static SimCarModel get current => byId(_id);

  static SimCarModel byId(String? id) {
    for (final car in kSimCars) {
      if (car.id == id) return car;
    }
    return kSimCars.first;
  }

  static List<String> get brands {
    final out = <String>[];
    for (final car in kSimCars) {
      if (!out.contains(car.brand)) out.add(car.brand);
    }
    return out;
  }

  static List<SimCarModel> ofBrand(String brand) =>
      kSimCars.where((car) => car.brand == brand).toList(growable: false);

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(prefsKey);
      if (saved != null && kSimCars.any((car) => car.id == saved)) {
        _id = saved;
      }
    } catch (error) {
      debugPrint('Car selection load failed: $error');
    }
  }

  static Future<void> select(String id) async {
    if (!kSimCars.any((car) => car.id == id) || id == _id) return;
    _id = id;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefsKey, id);
    } catch (error) {
      debugPrint('Car selection save failed: $error');
    }
  }
}
