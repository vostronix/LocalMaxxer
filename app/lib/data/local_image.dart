import 'dart:io';

import 'package:emberaide/barrel.dart';

/// The picture in the file at [path], for the views.
ImageProvider localImage(String path) => FileImage(File(path));
