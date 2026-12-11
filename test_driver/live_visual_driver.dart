import 'dart:convert';
import 'dart:io';
import 'package:integration_test/integration_test_driver.dart';

Future<void> main()=>integrationDriver(responseDataCallback:(data)async{
 final dir=Directory('build/live-visual');
 await dir.create(recursive:true);
 final images=(data??{})['images'] as Map? ?? {};
 for(final item in images.entries){
  final name=item.key.toString();
  if(!RegExp(r'^[A-Za-z0-9-]+$').hasMatch(name))continue;
  await File(dir.path+'/$name.png').writeAsBytes(base64Decode(item.value as String));
 }
 await File(dir.path+'/report.json').writeAsString(const JsonEncoder.withIndent('  ').convert((data??{})['report']??[]));
});
