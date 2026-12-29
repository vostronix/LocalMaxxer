import 'package:local_maxxer/barrel.dart';

enum LocalMaxxerRouteSettings implements PresenterSettings {
  welcome(name: 'welcome'),
  chat(name: 'chat', title: 'Chat'),
  images(name: 'images', title: 'Images'),
  jobs(name: 'jobs', title: 'Jobs'),
  job(name: 'job', title: 'Job'),
  library(name: 'models', title: 'Models'),
  settings(name: 'settings', title: 'Settings');

  const LocalMaxxerRouteSettings({required this.name, this.title});

  @override
  final String name;

  @override
  final String? title;
}
