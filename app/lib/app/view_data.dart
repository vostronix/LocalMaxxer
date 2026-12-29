import 'package:emberaide/barrel.dart';

/// Texts and formats that several features use.
abstract final class AppTexts {
  static const appName = 'Emberaide';
  static const cancel = 'Cancel';
  static const delete = 'Delete';
  static const save = 'Save';
  static const close = 'Close';
  static const copy = 'Copy';
  static const copied = 'Copied';
  static const defaultFolder = 'Default folder';

  static const noModel = 'Download a model first. You find them under Models.';
  static const noImageModel =
      'Download the image model first. You find it under Models.';
  static const engineOff = 'The engine is not running.';
  static const busy = 'The AI is busy. Wait until it is done or stop it.';
  static const apiBusy =
      'Another program is using the AI through the API. Wait until it is done.';
  static const modelsDirBusy =
      'Pause the downloads and stop the AI before changing the folder.';
  static const promptNotSent =
      'The message could not be sent. It may be too long.';
  static const toolFailed = 'Failed';

  static String toolNotAvailable(String name) =>
      'The tool "$name" is not available in this version of the app. '
      'Do it another way or tell the user.';

  static String jobRunTitle(String name, DateTime time) =>
      '$name · ${date(time)}, ${clock(time)}';

  static const _modelNames = {
    qwenModelId: 'Qwen 4',
    deepSeekModelId: 'DeepSeek V4.1 Flash',
    lfmModelId: 'LFM 2.5',
    imageModelId: 'Qwen Image 2.1',
    'whisper': 'Whisper',
    'kokoro': 'Kokoro',
  };

  static String modelName(String id) => _modelNames[id] ?? id;

  static String bytes(num bytes) => switch (bytes) {
    >= 1e9 => '${(bytes / 1e9).toStringAsFixed(1)} GB',
    >= 1e6 => '${(bytes / 1e6).round()} MB',
    >= 1e3 => '${(bytes / 1e3).round()} KB',
    _ => '${bytes.round()} B',
  };

  static String tokens(int count) => switch (count) {
    >= 1048576 =>
      '${(count / 1048576).toStringAsFixed(count % 1048576 == 0 ? 0 : 1)}M',
    >= 10240 => '${(count / 1024).round()}K',
    >= 1024 => '${(count / 1024).toStringAsFixed(1)}K',
    _ => '$count',
  };

  static String duration(Duration duration) => switch (duration) {
    Duration(inHours: > 0 && final hours) =>
      '$hours h ${duration.inMinutes % 60} min',
    Duration(inMinutes: > 0 && final minutes) =>
      '$minutes min ${duration.inSeconds % 60} s',
    _ => '${(duration.inMilliseconds / 1000).toStringAsFixed(1)} s',
  };

  static String percent(double progress) => '${(progress * 100).round()}%';

  static const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String date(DateTime time) => '${time.day} ${months[time.month - 1]}';

  static String clock(DateTime time) =>
      minuteOfDay(time.hour * 60 + time.minute);

  static String minuteOfDay(int minute) =>
      '${'${minute ~/ 60}'.padLeft(2, '0')}:${'${minute % 60}'.padLeft(2, '0')}';
}

/// The texts of a dialog that asks before something can't be undone.
@immutable
final class ConfirmData {
  const ConfirmData({
    required this.title,
    required this.message,
    this.confirmLabel = AppTexts.delete,
  });

  final String title;
  final String message;
  final String confirmLabel;
}

/// One entry of a [ChoiceMenu].
@immutable
final class ChoiceData<T> {
  const ChoiceData({
    required this.value,
    required this.label,
    this.detail,
    this.isSelected = false,
  });

  final T value;
  final String label;
  final String? detail;
  final bool isSelected;
}
