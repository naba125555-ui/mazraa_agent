import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mazraa_agent/application/agent_app.dart';
import 'package:mazraa_agent/data/remote_repository.dart';
import 'package:mazraa_agent/domain/models.dart';
import 'package:mazraa_agent/main_connected.dart';
import 'package:mazraa_agent/presentation/navigation.dart';
import 'package:mazraa_agent/rebuild/workspace.dart';
import 'package:mazraa_agent/rebuild/records.dart';
import 'package:mazraa_agent/blueprint/connected_workspaces.dart';
import 'package:mazraa_agent/presentation/features/home_insights_data.dart';

class CaptureRepository extends RemoteRepository {
 int activeReads=0, completedReads=0, failedReads=0, blockedWrites=0;
 @override Future<dynamic> read(String path,{Json? query}) async {
  activeReads++;
  try { return await super.read(path,query:query); }
  catch (_) { failedReads++; rethrow; }
  finally { activeReads--; completedReads++; }
 }
 @override Future<dynamic> write(String method,String path,Object? body) {
  if(method=='POST' && const {'/api/auth/login','/api/auth/logout'}.contains(path)) {
   return super.write(method,path,body);
  }
  blockedWrites++;
  throw const Failure(403,'Read-only capture');
 }
}
Future<bool> loaded(WidgetTester t,CaptureRepository repo) async {
 final deadline=DateTime.now().add(const Duration(seconds:75));
 int quiet=0,last=-1;
 while(DateTime.now().isBefore(deadline)){
  await t.pump(const Duration(milliseconds:200));
  final current=repo.completedReads;
  final idle=repo.activeReads==0 &&
   PaintingBinding.instance.imageCache.pendingImageCount==0 &&
   find.byWidgetPredicate((w)=>w is CircularProgressIndicator&&w.value==null).evaluate().isEmpty;
  if(idle&&last==current){quiet++;}else{quiet=0;}
  last=current;
  if(quiet>=5){await t.pump(const Duration(milliseconds:250));return true;}
 }
 return false;
}
void main(){
 final binding=IntegrationTestWidgetsFlutterBinding.ensureInitialized();
 testWidgets('Read-only real account capture after data loading',(t)async{
  const email=String.fromEnvironment('CAPTURE_EMAIL');
  const password=String.fromEnvironment('CAPTURE_PASSWORD');
  expect(email.isNotEmpty&&password.isNotEmpty,isTrue,reason:'Missing capture configuration');
  final repo=CaptureRepository(),app=AgentApp(repo),key=GlobalKey();
  final images=<String,String>{},report=<Json>[];
  binding.reportData={'images':images,'report':report};
  t.view.physicalSize=const Size(1440,3088);
  t.view.devicePixelRatio=3.2;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  try{
   await (await SharedPreferences.getInstance()).setBool('connected.intro',true);
   await app.initialize();
   if(app.signedIn)await app.logout();
   await app.login(email,password,remember:false);
   expect(app.signedIn&&app.bootstrap.isNotEmpty&&app.accessError==null,isTrue,reason:'Real login and bootstrap required');
   await app.preferences(language:'ar',theme:'light');
   await t.pumpWidget(RepaintBoundary(key:key,child:ConnectedAgent(app:app)));
   Future<void> snap(String name,int failuresBefore)async{
    final ready=await loaded(t,repo);
    final error=t.takeException(),failures=repo.failedReads-failuresBefore;
    if(!ready||error!=null||failures>0){
     report.add({'screen':name,'status':!ready?'load_timeout':error!=null?'ui_error':'read_error','failedReads':failures});
     return;
    }
    final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img=await b.toImage(pixelRatio:3.2);
    try{
     if(img.width!=1440||img.height!=3088){
      report.add({'screen':name,'status':'size_mismatch','width':img.width,'height':img.height});return;
     }
     final data=await img.toByteData(format:ui.ImageByteFormat.png);
     images[name]=base64Encode(data!.buffer.asUint8List());
     report.add({'screen':name,'status':'captured','width':img.width,'height':img.height});
    }finally{img.dispose();}
   }
   await snap('05-home',0);
   final nav=find.byType(NavigationBar);
   expect(nav,findsOneWidget);
   final roots=['05-home','11-branch','51-auctions','61-medical','91-account'];
   final pv=find.byType(PageView);
   if(pv.evaluate().isNotEmpty){
    final kinds=HomeInsightsData.available(app);
    final controller=t.widget<PageView>(pv.first).controller;
    for(var i=0;i<kinds.length;i++){
     final before=repo.failedReads;
     controller?.jumpToPage(i);await t.pump();
     await snap('05-insight-'+kinds[i].name,before);
    }
   }
   for(var i=1;i<5;i++){
    final before=repo.failedReads;
    t.widget<NavigationBar>(nav).onDestinationSelected!(i);await t.pump();
    await snap(roots[i],before);
   }
   t.widget<NavigationBar>(nav).onDestinationSelected!(0);await t.pump();
   await loaded(t,repo);
   Future<void> route(String name,String route,{int? id,Json? seed,bool tabs=false})async{
    final root=find.byType(RebuiltWorkspace);
    if(root.evaluate().isEmpty){report.add({'screen':name,'status':'navigation_unavailable'});return;}
    final c=t.element(root.first);
    if(!permitted(c,route)){report.add({'screen':name,'status':'not_authorized'});return;}
    final navigator=Navigator.of(c),before=repo.failedReads;
    NavScope.of(c)(route,id:id,seed:seed);
    await t.pump(const Duration(milliseconds:400));
    if(!navigator.canPop()){report.add({'screen':name,'status':'route_not_opened'});return;}
    try{
     await snap(name,before);
     if(tabs){
      final bar=find.byType(TabBar);
      if(bar.evaluate().isNotEmpty){
       final control=DefaultTabController.of(t.element(bar.first));
       for(var i=1;i<control.length;i++){
        final failures=repo.failedReads;
        control.index=i;await t.pump(const Duration(milliseconds:400));
        await snap('$name-tab-'+(i+1).toString(),failures);
       }
      }
     }
    }finally{
     if(navigator.canPop())navigator.pop();
     await t.pump(const Duration(milliseconds:400));
     await loaded(t,repo);
    }
   }
   for(final r in ['H04','H07','H08','H09','H11','T02','N08','A01','C01','F09','G01',...connectedWorkspaces.keys]){
    await route(r,r,tabs:connectedWorkspaces.containsKey(r));
   }
   for(final pair in [
    ('I01',['I02','I03','I04']),('I06',['I08']),('T06',['T07']),
    ('T13',['T13']),('N07',['N07']),('P02',['P03']),
    ('A01',['A05','A08']),('G01',['G03']),('C01',['C02','C03','C04','C05','C06','C08']),
    ('C12',['C12']),('F01',['F02']),('F05',['F06']),('F09',['F10','F12']),
   ]){
    final root=find.byType(RebuiltWorkspace);
    if(root.evaluate().isEmpty)break;
    if(!permitted(t.element(root.first),pair.$1))continue;
    final source=sources[pair.$1]!;
    List<Json> list;
    try{
     final raw=await repo.read(source.path,query:{...source.query,if(source.scope)'delegationId':app.grantId,source.cursor:0,if(pair.$1=='F05')'action':'start'});
     list=source.collection==null?rows(raw):maps(obj(raw)[source.collection]);
    }catch(_){report.add({'screen':pair.$1,'status':'source_read_error'});continue;}
    final row=list.where((x)=>numId(x['id'])>0).firstOrNull;
    if(row==null){for(final r in pair.$2){report.add({'screen':r,'status':'no_real_record'});}continue;}
    for(final r in pair.$2){await route('$r-detail',r,id:numId(row['id']),seed:row);}
   }
   expect(repo.blockedWrites,0,reason:'No business writes permitted');
   expect(images.isNotEmpty,isTrue,reason:'No loaded screens captured');
  }finally{
   await t.pumpWidget(const SizedBox.shrink());
   if(app.signedIn)await app.logout();
   app.dispose();
  }
 },timeout:const Timeout(Duration(minutes:25)));
}
