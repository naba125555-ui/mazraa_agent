import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mazraa_agent/main_connected.dart';
import 'package:mazraa_agent/application/agent_app.dart';
import 'package:mazraa_agent/domain/models.dart';
import 'package:mazraa_agent/blueprint/connected_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fake_repository.dart';
import 'package:mazraa_agent/rebuild/workspace.dart';
import 'package:mazraa_agent/rebuild/pos.dart';
import 'package:mazraa_agent/rebuild/insight_visuals.dart';
import 'package:mazraa_agent/presentation/features/home_insights_data.dart';

class LoginRepository extends FakeRepository {
 LoginRepository(){session=null;}
 int logins=0;
 @override Future<void> login(String email,String password,{bool remember=true}) async {
  logins++;
  if(email!='fixture@example.invalid'||password!='fixture-password')throw const Failure(401,'Invalid credentials');
  epoch++;session=Session({'userId':10,'token':'test','refreshToken':'test-refresh'});
 }
}
Future<void> settle(WidgetTester t)async{
 for(var i=0;i<8;i++){await t.pump(const Duration(milliseconds:100));}
}
void main(){
 testWidgets('Insight charts keep chronological direction and fit compact cards',(t)async{
  const snapshot=InsightSnapshot(headline:150,headlineAr:'إجمالي الفواتير',headlineEn:'Invoiced sales',currency:'SAR',values:[InsightValue('متوسط الفاتورة','Average invoice',75),InsightValue('مرتجعات البيع','Sales returns',10),InsightValue('عدد الفواتير','Invoice count',2)],series:[10,140],secondary:[0,10],days:['13/12','14/12']);
  for(final arabic in [true,false]){
   await t.pumpWidget(MaterialApp(home:Scaffold(body:Directionality(textDirection:arabic?TextDirection.rtl:TextDirection.ltr,child:Center(child:SizedBox(width:300,height:218,child:InsightVisualPage(kind:InsightKind.sales,snapshot:snapshot,arabic:arabic,onDetails:(){})))))));
   await t.pump();
   expect(find.byKey(const ValueKey('insight-time-chart')),findsOneWidget);
   expect(t.getCenter(find.text('13/12')).dx,lessThan(t.getCenter(find.text('14/12')).dx));
   expect(t.takeException(),isNull);
  }
 });
 for(final brightness in Brightness.values){
  testWidgets('SurfacePanel supports material ink and list interactions in ${brightness.name} mode',(t)async{
   var tapped=false,checked=false;
   await t.pumpWidget(MaterialApp(theme:ThemeData(brightness:brightness),home:Scaffold(body:SurfacePanel(child:Column(mainAxisSize:MainAxisSize.min,children:[
    ListTile(title:const Text('Tap row'),onTap:()=>tapped=true),
    StatefulBuilder(builder:(c,setState)=>CheckboxListTile(title:const Text('Check row'),value:checked,onChanged:(v)=>setState(()=>checked=v??false))),
   ])))));
   await t.pumpAndSettle();
   expect(t.takeException(),isNull);
   await t.tap(find.text('Tap row'));await t.pumpAndSettle();
   await t.tap(find.text('Check row'));await t.pumpAndSettle();
   expect(tapped,isTrue);expect(checked,isTrue);expect(t.takeException(),isNull);
  });
 }
 testWidgets('Onboarding, rejected login, successful login and five real workspaces',(t)async{
  SharedPreferences.setMockInitialValues({});
  final repo=LoginRepository(),app=AgentApp(repo);
  t.view.physicalSize=const Size(430,932);t.view.devicePixelRatio=1;
  addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
  await app.initialize();await t.pumpWidget(ConnectedAgent(app:app));await settle(t);
  final skip=find.text('تخطي');expect(skip,findsOneWidget);
  await t.tap(skip);await settle(t);expect(find.byType(ConnectedSignIn),findsOneWidget);
  final fields=find.byType(TextFormField);
  await t.enterText(fields.at(0),'fixture@example.invalid');await t.enterText(fields.at(1),'bad');
  final button=find.widgetWithText(FilledButton,'تسجيل الدخول');
  await t.ensureVisible(button);await t.tap(button);await settle(t);
  expect(repo.logins,1);expect(app.signedIn,isFalse);
  await t.enterText(fields.at(1),'fixture-password');await t.ensureVisible(button);await t.tap(button);await settle(t);
  expect(repo.logins,2);expect(app.signedIn,isTrue);expect(find.byType(ConnectedShell),findsOneWidget);
  expect(repo.reads.map((r)=>r['path']),containsAll(['/api/agent/mobile/bootstrap','/api/agent/me','/api/agent/operations/home','/api/users/me']));
  expect(find.byType(RebuiltWorkspace),findsOneWidget);
  expect(find.byType(RebuiltInsights),findsOneWidget);
  final nav=find.byType(NavigationBar);
  expect(nav,findsOneWidget);
  expect(t.widget<NavigationBar>(nav).destinations.length,5);
  for(final label in ['الفرع','المزادات','الطبي','حسابي']){
   final d=find.descendant(of:nav,matching:find.text(label));await t.tap(d);await settle(t);expect(t.takeException(),isNull,reason:label);
  }
  await t.tap(find.descendant(of:nav,matching:find.text('الفرع')));await settle(t);
  final invoiceHub=find.text('الفواتير وعروض الأسعار');
  await t.ensureVisible(invoiceHub);await t.tap(invoiceHub);await settle(t);
  final tabs=find.byType(TabBar);
  expect(tabs,findsOneWidget);
  expect(find.descendant(of:tabs,matching:find.text('الفواتير')),findsOneWidget);
  expect(find.descendant(of:tabs,matching:find.text('عروض الأسعار')),findsOneWidget);
  expect(repo.writes,isEmpty);
  await t.pumpWidget(const SizedBox.shrink());app.dispose();
 });
 testWidgets('Revoked access hides protected links',(t)async{
  SharedPreferences.setMockInitialValues({'connected.intro':true});
  final repo=FakeRepository();
  repo.responses['/api/agent/mobile/bootstrap']={'doctorApproved':false,'dispensingApproved':false,'delegations':[]};
  final app=AgentApp(repo);await app.initialize();await t.pumpWidget(ConnectedAgent(app:app));await settle(t);
  final nav=find.byType(NavigationBar);
  await t.tap(find.descendant(of:nav,matching:find.text('الفرع')));await settle(t);
  expect(find.text('نقطة البيع'),findsNothing);
  expect(find.text('اختر تفويضًا نشطًا لعرض خدمات الفرع.'),findsOneWidget);
  expect(repo.writes,isEmpty);
  await t.pumpWidget(const SizedBox.shrink());app.dispose();
 });
 testWidgets('New POS adds repeated taps to one server-backed cart line',(t)async{
  SharedPreferences.setMockInitialValues({'connected.intro':true});
  final repo=FakeRepository(),app=AgentApp(repo);
  t.view.physicalSize=const Size(430,932);t.view.devicePixelRatio=1;
  addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
  await app.initialize();await t.pumpWidget(ConnectedAgent(app:app));await settle(t);
  final nav=find.byType(NavigationBar);
  await t.tap(find.descendant(of:nav,matching:find.text('الفرع')));await settle(t);
  final link=find.text('نقطة البيع');await t.ensureVisible(link);await t.tap(link);await settle(t);
  expect(find.byType(RebuiltPos),findsOneWidget);
  final product=find.byKey(const ValueKey('new-pos-item-1'));
  await t.tap(product);await settle(t);await t.tap(product);await settle(t);
  expect(app.basket.length,1);expect(app.basket.single['quantity'],2);
  expect(repo.writes,isEmpty);
  await t.pumpWidget(const SizedBox.shrink());app.dispose();
 });

}
