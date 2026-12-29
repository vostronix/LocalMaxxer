import 'package:emberaide/barrel.dart';

enum EmberaideRouteSettings implements PresenterSettings {
  welcome(name: 'welcome'),
  chat(name: 'chat', title: 'Chat'),
  images(name: 'images', title: 'Images'),
  jobs(name: 'jobs', title: 'Jobs'),
  job(name: 'job', title: 'Job'),
  library(name: 'models', title: 'Models'),
  settings(name: 'settings', title: 'Settings');

  const EmberaideRouteSettings({required this.name, this.title});

  @override
  final String name;

  @override
  final String? title;
}
