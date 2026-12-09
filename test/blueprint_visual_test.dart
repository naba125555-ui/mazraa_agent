import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mazraa_agent/main_blueprint.dart';
import 'package:mazraa_agent/blueprint/catalog.dart';
import 'package:mazraa_agent/blueprint/brand_art.dart';
import 'package:mazraa_agent/presentation/design/brand_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
 setUpAll(() async {
  await (FontLoader('Cairo')..addFont(rootBundle.load('assets/fonts/Cairo.ttf'))).load();
  final root=Platform.environment['FLUTTER_ROOT'];
  if(root!=null){
   final f=File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
   if(f.existsSync())await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(await f.readAsBytes())))).load();
  }
 });
 Future<void> capture(WidgetTester t,String id,bool en,bool dark,Widget page,{bool screenshot=true})async{
  t.view.physicalSize=const Size(390,844);t.view.devicePixelRatio=1;
  addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
  final key=GlobalKey();
  await t.pumpWidget(MaterialApp(locale:Locale(en?'en':'ar'),supportedLocales:const [Locale('ar'),Locale('en')],localizationsDelegates:GlobalMaterialLocalizations.delegates,theme:Brand.theme(dark?Brightness.dark:Brightness.light),home:RepaintBoundary(key:key,child:page)));
  await t.pump();
  await t.runAsync(()async{
   final context=key.currentContext!;
   for(final asset in [BlueprintArt.logo,BlueprintArt.home,BlueprintArt.login,BlueprintArt.commerce,BlueprintArt.auction,BlueprintArt.clinical,BlueprintArt.sprig]){
    await precacheImage(AssetImage(asset),context);
   }
  });
  await t.pumpAndSettle();
  if(screenshot){
   final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
   final data=await t.runAsync(()async{final img=await b.toImage();try{return await img.toByteData(format:ui.ImageByteFormat.png);}finally{img.dispose();}});
   if(data!=null){final f=File('build/blueprint-previews/$id-${en?"en":"ar"}-${dark?"dark":"light"}.png');f.parent.createSync(recursive:true);f.writeAsBytesSync(data.buffer.asUint8List());}
  }
  expect(t.takeException(),isNull,reason:'$id rendered at 390x844');
  await t.pumpWidget(const SizedBox.shrink());
 }
 Widget page(String id,bool en,bool dark){
  switch(id){
   case 'G02':return Intro(english:en,onDone:(){},onLanguage:(_){});
   case 'G03':return SignIn(english:en,onLanguage:(_){},onPreview:(){});
   case 'G04':return RecoveryPreview(english:en);
   case 'G05':return Eligibility(english:en,onEnter:(){},onBack:(){});
   default:return DesignPage(page:blueprintById[id]!,english:en,mode:dark?ThemeMode.dark:ThemeMode.light,onOpen:(_){},onBack:(){},onLanguage:(_){},onTheme:(_){},onExit:(){});
  }
 }
 test('Blueprint catalog IDs and references',(){
  expect(blueprintPages.length,91);expect(blueprintById.length,91);
  for(final p in blueprintPages){for(final id in p.links){expect(blueprintById.containsKey(id),isTrue,reason:'${p.id} -> $id');}}
 });
 testWidgets('Actual onboarding entrypoint to workspace', (t)async{
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize=const Size(390,844);t.view.devicePixelRatio=1;
  addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(const BlueprintApp());await t.pumpAndSettle();
  expect(find.byType(Intro),findsOneWidget);
  await t.tap(find.text('تخطي'));await t.pumpAndSettle();
  expect(find.byType(SignIn),findsOneWidget);
  final preview=find.text('معاينة الواجهات دون تسجيل دخول');
  await t.ensureVisible(preview);await t.tap(preview);await t.pumpAndSettle();
  expect(find.byType(Eligibility),findsOneWidget);
  final enter=find.text('دخول مساحة معاينة التصميم');
  await t.ensureVisible(enter);await t.tap(enter);await t.pumpAndSettle();
  expect(find.byType(Workspace),findsOneWidget);
  expect(t.takeException(),isNull);
 });
 for(final p in blueprintPages.where((p)=>p.id!='G01')){
  testWidgets('Render ${p.id} Arabic light',(t)=>capture(t,p.id,false,false,page(p.id,false,false)));
 }
 for(final id in ['G02','G03','G05','G06','B01','B02','B03','A01','A04','V01','V04','V11','V15','G08']){
  for(final combination in [(true,false),(false,true),(true,true)]){
   final en=combination.$1,dark=combination.$2;
   testWidgets('Render $id ${en?"English":"Arabic"} ${dark?"dark":"light"}',(t)=>capture(t,id,en,dark,page(id,en,dark)));
  }
 }
}
