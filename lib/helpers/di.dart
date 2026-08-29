
import 'package:get_it/get_it.dart';
import 'package:get_storage/get_storage.dart';

final locator = GetIt.instance;
GetStorage get appData => locator.get<GetStorage>();

Future<void> diSetup() async {
  await GetStorage.init();
  locator.registerSingleton<GetStorage>(GetStorage());
}
