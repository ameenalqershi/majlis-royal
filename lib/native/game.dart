typedef Json = Map<String, dynamic>;
Never invalid(String message) => throw FormatException(message);

abstract class TableGame {
  int? get winner;
  Json view(int seat);
  void play(int seat, Json input);
}

const gems = ['السماوي', 'الوردي', 'البنفسجي', 'العنبر', 'النعناعي', 'المرجان'];
const inks = {'r': 'أحمر', 'b': 'أزرق', 'g': 'أخضر', 'y': 'ذهبي', 'w': 'حرّة'};
const ranks = {
  'skip': 'تخطَّ التالي',
  'reverse': 'عكس الاتجاه',
  'all': 'تخطَّ الجميع',
  'discard': 'تخلّص من اللون',
  'd2': '+2',
  'd4': '+4',
  'back4': 'عكس +4',
  'd6': '+6',
  'd10': '+10',
  'wheel': 'روليت',
};
String cardLabel(String c) => ranks[c.substring(1)] ?? c.substring(1);
