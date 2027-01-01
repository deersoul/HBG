// Indexes are stored in the journal. Only append new items, never renumber them.
class ForestItem {
  final String name;
  final int cost;
  final double scale, lift;
  final double? glowY;
  const ForestItem(
    this.name,
    this.cost,
    this.scale, {
    this.lift = .25,
    this.glowY,
  });
}

const forestItems = [
  ForestItem('비우기', 0, 0),
  ForestItem('소나무', 5, .97),
  ForestItem('텐트', 10, .89),
  ForestItem('모닥불', 15, .80, glowY: .42),
  ForestItem('벚나무', 12, .81),
  ForestItem('단풍나무', 10, .81),
  ForestItem('꽃밭', 5, .54),
  ForestItem('통나무 벤치', 8, .67),
  ForestItem('연못', 15, .78, lift: .08),
  ForestItem('버섯', 5, .53),
  ForestItem('가로등', 10, .85, glowY: .29),
  ForestItem('전구 가랜드', 12, .90, glowY: .42),
  ForestItem('랜턴', 5, .58, glowY: .58),
  ForestItem('수국', 5, .61),
  ForestItem('해바라기 수레', 10, .73),
  ForestItem('장미 아치', 12, .89),
  ForestItem('분수', 15, .84),
  ForestItem('소풍 바구니', 5, .76, lift: .14),
  ForestItem('해먹', 10, .92, lift: .19),
  ForestItem('나무 그네', 12, .91),
  ForestItem('이젤', 8, .65),
  ForestItem('다람쥐', 8, .55),
  ForestItem('토끼', 5, .55),
  ForestItem('고슴도치', 5, .51, lift: .18),
  ForestItem('파랑새 집', 10, .72),
  ForestItem('시바견', 5, .68),
  ForestItem('삼색 고양이', 5, .62),
  ForestItem('비숑', 5, .60),
  ForestItem('강아지 집', 10, .83),
];

const forestGroups = [
  ('나무·꽃', [1, 4, 5, 6]),
  ('캠핑·소품', [2, 7, 8, 9]),
  ('조명', [10, 11, 12, 3]),
  ('정원', [13, 14, 15, 16]),
  ('피크닉', [17, 18, 19, 20]),
  ('동물', [25, 26, 27, 28, 21, 22, 23, 24]),
];
