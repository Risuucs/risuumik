/// Ambang minimal kemiripan judul agar dianggap komik yang sama.
const kTitleMatchThreshold = 0.8;

final _nonAlnum = RegExp(r'[^a-z0-9]+');
final _numbers = RegExp(r'\d+');

/// Menormalkan judul: huruf kecil, tanda baca jadi spasi, spasi dirapatkan.
String normalizeTitle(String title) {
  return title.toLowerCase().replaceAll(_nonAlnum, ' ').trim();
}

/// Skor kemiripan judul `0.0..1.0`.
/// Judul dengan angka berbeda (mis. "Hero" vs "Hero 2") selalu bernilai `0.0`.
double titleSimilarity(String a, String b) {
  final na = normalizeTitle(a);
  final nb = normalizeTitle(b);
  if (na.isEmpty || nb.isEmpty) return 0;
  if (na == nb) return 1;

  final numsA = _numbers.allMatches(na).map((m) => m.group(0)!).toList();
  final numsB = _numbers.allMatches(nb).map((m) => m.group(0)!).toList();
  if (!_listEquals(numsA, numsB)) return 0;

  final tokensA = na.split(' ').toSet();
  final tokensB = nb.split(' ').toSet();
  final overlap = tokensA.intersection(tokensB).length;
  final dice = (2 * overlap) / (tokensA.length + tokensB.length);
  return dice;
}

bool _listEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
