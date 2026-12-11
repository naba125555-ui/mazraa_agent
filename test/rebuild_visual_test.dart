import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mazraa_agent/application/agent_app.dart';
import 'package:mazraa_agent/main_connected.dart';
import 'package:mazraa_agent/presentation/navigation.dart';
import 'package:mazraa_agent/rebuild/workspace.dart';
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
void main(){
 for(final mode in [('ar','light'),('en','dark')]){
  testWidgets('S23 Ultra fixture screens ${mode.$1}-${mode.$2}',(t)async{
   SharedPreferences.setMockInitialValues({'connected.intro':true});
   final repo=FakeRepository(),app=AgentApp(repo),key=GlobalKey();
   t.view.physicalSize=const Size(450,965);t.view.devicePixelRatio=1;
   addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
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
   final screens=<(String,int?)>[
    ('H04',null),('H07',null),('N01',null),('N04',1),('I08',1),('T13',1),('N07',1),('P03',1),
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
    else{expect(find.byType(RebuiltRecordPage),findsOneWidget,reason:s.$1);}
    await capture(t,key,'${s.$1}-$suffix');
    final page=find.byType(RebuiltWorkflowPage).evaluate().isNotEmpty?find.byType(RebuiltWorkflowPage):s.$1=='T02'?find.byType(RebuiltPos):s.$1=='H07'?find.byType(RebuiltNotifications):find.byType(RebuiltRecordPage);
    Navigator.of(t.element(page)).pop();await frames(t);
   }
   expect(repo.writes,isEmpty);
   await t.pumpWidget(const SizedBox.shrink());app.dispose();
  });
 }
}
