import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mazraa_agent/application/agent_app.dart';
import 'package:mazraa_agent/main_connected.dart';
import 'package:mazraa_agent/presentation/navigation.dart';
import 'package:mazraa_agent/rebuild/workspace.dart';
import 'package:mazraa_agent/presentation/features/home_insights_data.dart';
import 'package:mazraa_agent/rebuild/details.dart';
import 'package:mazraa_agent/rebuild/pos.dart';
import 'package:mazraa_agent/rebuild/records.dart';
import 'fake_repository.dart';

Future<void> frames(WidgetTester t)async{
 for(var i=0;i<10;i++){await t.pump(const Duration(milliseconds:100));}
}
Future<void> capture(WidgetTester t,GlobalKey key,String file)async{
 await frames(t);
 expect(t.takeException(),isNull,reason:file);
 final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{
  final image=await boundary.toImage(pixelRatio:3.2);
  try{
   expect(image.width,1440);expect(image.height,3088);
   final png=await image.toByteData(format:ui.ImageByteFormat.png);
   final output=File('build/blueprint-previews/screens/$file.png');
   await output.parent.create(recursive:true);
   await output.writeAsBytes(png!.buffer.asUint8List());
  }finally{image.dispose();}
 });
}
Future<void> loadVisualFonts() async {
 final families=<String,List<String>>{
  'IBM Plex Sans Arabic':['assets/fonts/IBMPlexSansArabic-Regular.ttf','assets/fonts/IBMPlexSansArabic-Medium.ttf','assets/fonts/IBMPlexSansArabic-Bold.ttf'],
  'Inter':['assets/fonts/Inter.ttf'],
 };
 for(final family in families.entries){
  final loader=FontLoader(family.key);
  for(final path in family.value){
   loader.addFont(File(path).readAsBytes().then(ByteData.sublistView));
  }
  await loader.load();
 }
 final icons=FontLoader('MaterialIcons');
 final sdk=Platform.environment['FLUTTER_ROOT'];
 final file=sdk==null?null:File('$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
 icons.addFont(file!=null&&file.existsSync()?file.readAsBytes().then(ByteData.sublistView):rootBundle.load('fonts/MaterialIcons-Regular.otf'));
 await icons.load();
}
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 setUpAll(loadVisualFonts);
 for(final mode in [('ar','light'),('en','dark')]){
  testWidgets('S23 Ultra fixture screens ${mode.$1}-${mode.$2}',(t)async{
   SharedPreferences.setMockInitialValues({'connected.intro':true});
   final repo=FakeRepository(),app=AgentApp(repo),key=GlobalKey();
   t.view.physicalSize=const Size(450,965);t.view.devicePixelRatio=1;
   addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
   // Only the visual harness uses this larger synthetic catalog. No live writes.
   repo.responses['/api/agent/directory/sale-stock']={'items':[
    for(var i=1;i<=9;i++) {...FakeRepository.stock,'id':i,'productVariantId':i,'name':mode.$1=='ar'?['علف تسمين','مستلزمات النحل','سماد زراعي','مطهر بيطري','قفازات فحص','عبوة رش','أدوات زراعية','مكمل غذائي','سرنجة بيطرية'][i-1]:'Fixture item $i','sku':'TEST-$i','unit':mode.$1=='ar'?'عبوة':'Box','unitPrice':25.0*i},
   ],'hasMore':false};
   repo.responses['/api/notifications']=[
    for(var i=1;i<=5;i++) {'id':i,'title':mode.$1=='ar'?['استشارة تحتاج متابعة','طلب تغذية المخزون','تذكير بزيارة ميدانية','مزاد بانتظار المراجعة','تم استلام تحويل'][i-1]:'Fixture notification $i','body':mode.$1=='ar'?'إشعار تجريبي لاختبار عرض القائمة':'Synthetic notification for visual verification','isRead':i>2,'createdAt':DateTime.utc(2026,12,14,10-i).toIso8601String()},
   ];
   await app.initialize();await app.preferences(language:mode.$1,theme:mode.$2);
   await t.pumpWidget(RepaintBoundary(key:key,child:ConnectedAgent(app:app)));await frames(t);
   final suffix='${mode.$1}-${mode.$2}';
   final nav=find.byType(NavigationBar);
   for(var i=0;i<5;i++){
    t.widget<NavigationBar>(nav).onDestinationSelected!(i);await frames(t);
    expect(find.byType(RebuiltWorkspace),findsOneWidget);
    await capture(t,key,'root-${i+1}-$suffix');
   }
   t.widget<NavigationBar>(nav).onDestinationSelected!(0);await frames(t);
   final pager=find.descendant(of:find.byType(RebuiltInsights),matching:find.byType(PageView));
   final kinds=HomeInsightsData.available(app);
   for(var i=1;i<kinds.length;i++){
    t.widget<PageView>(pager).controller!.jumpToPage(i);await frames(t);
    await capture(t,key,'insight-${kinds[i].name}-$suffix');
    if(const [InsightKind.sales,InsightKind.finance,InsightKind.field].contains(kinds[i]))expect(find.byKey(const ValueKey('insight-time-chart')),findsOneWidget);
   }
   t.widget<PageView>(pager).controller!.jumpToPage(0);await frames(t);
   final screens=<(String,int?)>[
    ('H04',null),('H07',null),('H09',null),('N01',null),('N04',1),('I08',1),('T13',1),('N07',1),('P03',1),
    ('A05',1),('A08',1),('G03',1),('C02',1),('C06',1),('C12',1),('F02',1),('F06',1),('F10',1),('F12',1),
    ('I02',1),('T07',1),('T02',null),
   ];
   for(final s in screens){
    final root=t.element(find.byType(RebuiltWorkspace));
    NavScope.of(root)(s.$1,id:s.$2);await frames(t);
    if(RebuiltWorkflowPage.supports(s.$1,s.$2)){
     expect(find.byType(RebuiltWorkflowPage),findsOneWidget,reason:s.$1);
    }else if(s.$1=='T02'){expect(find.byType(RebuiltPos),findsOneWidget);}
    else if(s.$1=='H07'){expect(find.byType(RebuiltNotifications),findsOneWidget);}
    else if(s.$1=='H09'){expect(find.byType(RebuiltSync),findsOneWidget);}
    else{expect(find.byType(RebuiltRecordPage),findsOneWidget,reason:s.$1);}
    await capture(t,key,'${s.$1}-$suffix');
    if(s.$1=='T02'){
     await t.tap(find.byKey(const ValueKey('new-pos-item-1')));await frames(t);
     await t.tap(find.byKey(const ValueKey('new-pos-item-2')));await frames(t);
     await t.tap(find.byKey(const ValueKey('pos-open-cart')));await frames(t);
     await capture(t,key,'T02-cart-$suffix');
     await t.tap(find.byKey(const ValueKey('pos-clear-cart')));await frames(t);
     await capture(t,key,'T02-clear-confirmation-$suffix');
     Navigator.of(t.element(find.byType(AlertDialog))).pop(false);await frames(t);
     Navigator.of(t.element(find.byKey(const ValueKey('pos-clear-cart')))).pop();await frames(t);
    }
    final page=find.byType(RebuiltWorkflowPage).evaluate().isNotEmpty?find.byType(RebuiltWorkflowPage):s.$1=='T02'?find.byType(RebuiltPos):s.$1=='H07'?find.byType(RebuiltNotifications):s.$1=='H09'?find.byType(RebuiltSync):find.byType(RebuiltRecordPage);
    Navigator.of(t.element(page)).pop();await frames(t);
   }
   expect(repo.writes,isEmpty);
   await t.pumpWidget(const SizedBox.shrink());app.dispose();
  });
 }
}
