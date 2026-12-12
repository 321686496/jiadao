export const SRC = {
  law: '《中华人民共和国道路交通安全法》',
  reg: '《中华人民共和国道路交通安全法实施条例》',
  license: '《机动车驾驶证申领和使用规定》（公安部令第162号）',
  demerit: '《道路交通安全违法行为记分管理办法》（公安部令第163号）',
  signs: 'GB 5768—2022《道路交通标志和标线》',
  vehicle: 'GB 7258—2017《机动车运行安全技术条件》',
  light: 'GB 4785—2019《汽车及挂车外部照明和光信号装置的安装规定》',
  safe: 'GA/T 1773.1—2021《机动车驾驶人安全文明操作规范 第1部分：通用要求》',
};

export function s(stem, correct, wrong, explain, citation, kp, difficulty = 2) {
  return { kind: 'single', stem, correct, wrong, explain, citation, kp, difficulty };
}

export function j(stem, truth, explain, citation, kp, difficulty = 1) {
  return { kind: 'judge', stem, truth, explain, citation, kp, difficulty };
}

export function m(stem, correct, wrong, explain, citation, kp, difficulty = 3) {
  return { kind: 'multiple', stem, correct, wrong, explain, citation, kp, difficulty };
}
