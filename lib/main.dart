import 'package:material_ui/material_ui.dart';
import 'package:my_project/app/app.dart';
import 'package:my_project/app/composition.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(HomeLabApp(dependencies: buildDependencies(prefs)));
}
