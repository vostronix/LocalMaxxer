import 'package:emberaide/barrel.dart';

void main() {
  selectPlatform(fallback: (_) => run(designLanguage: DesignLanguage.material));
}
