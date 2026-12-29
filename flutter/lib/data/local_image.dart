import 'dart:io';

import 'package:local_maxxer/barrel.dart';

/// The picture in the file at [path], for the views.
ImageProvider localImage(String path) => FileImage(File(path));
