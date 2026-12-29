import 'package:local_maxxer/barrel.dart';

void main() {
  selectPlatform(fallback: (_) => run(designLanguage: DesignLanguage.material));
}
