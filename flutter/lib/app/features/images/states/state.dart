import 'package:local_maxxer/barrel.dart';

enum ImagesField { prompt }

final class ImagesState {
  const ImagesState({this.size = .square, this.baseId});

  final ImageSize size;

  /// The image that the next prompt changes.
  final String? baseId;
}
