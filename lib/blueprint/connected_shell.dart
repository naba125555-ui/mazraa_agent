import 'dart:async';
import 'package:flutter/material.dart';
import '../domain/models.dart';
import '../domain/screens.dart';
import '../presentation/navigation.dart';
import '../presentation/shared/scope.dart';
import '../presentation/shared/widgets.dart';
import '../presentation/shell.dart';
import '../rebuild/workspace.dart';
import '../rebuild/pos.dart';
import '../rebuild/records.dart';
import '../rebuild/details.dart';
import 'connected_extensions.dart';
import 'connected_workspaces.dart';

/// The five blueprint roots use real session, grant and operation controllers.
/// Legacy screen IDs are intentionally retained internally so real IDs, seeds,
/// receipt navigation, and server contracts are not broken.
class ConnectedShell extends StatefulWidget{
 const ConnectedShell({super.key});
 @override State<ConnectedShell> createState()=>_ConnectedShellState();
}
class _ConnectedShellState extends State<ConnectedShell> with WidgetsBindingObserver{
 int tab=0;
 int? scope;
 final visited=<int>{0};
 final depth=List<int>.filled(5,1);
 final keys=List.generate(5,(_)=>GlobalKey<NavigatorState>());
 late List<_DepthObserver> observers;
 Timer? timer;
 bool refreshing=false;
 @override void initState(){
  super.initState();WidgetsBinding.instance.addObserver(this);
  observers=List.generate(5,(i)=>_observer(i));startPolling();
 }
 _DepthObserver _observer(int i)=>_DepthObserver((d){
  WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted&&depth[i]!=d)setState(()=>depth[i]=d);});
 });
 void startPolling(){timer?.cancel();timer=Timer.periodic(const Duration(seconds:30),(_)=>refresh());}
 Future<void> refresh()async{
  if(!mounted||refreshing)return;
  final app=context.app;
  if(!app.signedIn)return;
  refreshing=true;try{await app.refreshAccess();}catch(_){}finally{refreshing=false;}
 }
 @override void didChangeAppLifecycleState(AppLifecycleState state){if(state==AppLifecycleState.resumed){refresh();startPolling();}else{timer?.cancel();}}
 @override void dispose(){timer?.cancel();WidgetsBinding.instance.removeObserver(this);super.dispose();}
 void select(int i){setState((){tab=i;visited.add(i);});}
 void open(String route,{int? id,Json? seed}){
  final app=context.app;
  final extra=connectedExtraRoutes.contains(route);
  final grouped=connectedWorkspaces.containsKey(route);
  if(grouped?!canOpenWorkspace(context,route):extra?!canOpenExtra(context,route):(!implementedScreens.contains(route)||!app.canOpen(screen(route)))){
   toast(context,context.tr('الخدمة غير متاحة ضمن صلاحياتك الحالية.','Service unavailable under current permissions.'));return;
  }
  if(route=='H05'){select(0);keys[0].currentState?.popUntil((r)=>r.isFirst);return;}
  final nav=keys[tab].currentState;
  if(nav==null)return;
  // Keep cross-module operations in their source stack (e.g. prescription to receipt).
  final signature='$route:${id??"root"}';
  final observer=observers[tab];
  if(observer.stack.isNotEmpty&&observer.stack.last.settings.name==signature)return;
  if(observer.stack.any((r)=>r.settings.name==signature)){
   nav.popUntil((r)=>r.settings.name==signature);return;
  }
  nav.push(MaterialPageRoute<void>(settings:RouteSettings(name:signature),builder:(_)=>route=='H07'?const RebuiltNotifications():route=='H09'?const RebuiltSync():route=='T02'?const RebuiltPos():route=='T05'?RebuiltCheckout(quote:seed?['quote']==true,existing:obj(seed?['existingQuote'])):RebuiltWorkflowPage.supports(route,id)?RebuiltWorkflowPage(route,id:id):RebuiltRecordPage.supports(route,id)?RebuiltRecordPage(route,id:id):grouped?ConnectedWorkspace(route):extra?ConnectedExtraPage(route):ScreenPage(route,id:id,seed:seed??{},compact:true)));
 }
 Widget root(int i)=>RebuiltWorkspace(section:i);
 @override Widget build(BuildContext context){
  final app=context.app;
  if(app.bootstrap.isEmpty)return Scaffold(body:SafeArea(child:Center(child:Padding(padding:const EdgeInsets.all(22),child:Column(mainAxisSize:MainAxisSize.min,children:[
   Image.asset('assets/branding/mazraa.png',width:76,height:76),const SizedBox(height:20),
   if(app.accessError==null)...[const CircularProgressIndicator(),const SizedBox(height:12),Text(context.tr('جاري التحقق من الحساب والتفويضات','Verifying account and delegations'))]
   else...[Notice(failureText(context,app.accessError!),error:true),const SizedBox(height:12),BusyButton(label:context.tr('إعادة الاتصال','Reconnect'),run:app.refreshAccess)],
   TextButton(onPressed:app.logout,child:Text(context.tr('تسجيل الخروج','Sign out'))),
  ])))));
  if(scope!=app.scopeRevision){
   scope=app.scopeRevision;
   // Discard stale protected routes on any change to delegation or authority.
   for(var i=0;i<5;i++){keys[i]=GlobalKey<NavigatorState>();observers[i]=_observer(i);depth[i]=1;}
   visited..clear()..add(tab);
  }
  final top=observers[tab].stack.lastOrNull?.settings.name?.split(':').first;
  final showNavigation=depth[tab]<=1||top!=null&&(connectedWorkspaces.containsKey(top)||const {'T02','A01','C01','G01','N08','F09','H07'}.contains(top));
  return NavScope(open:open,child:PopScope(canPop:false,onPopInvokedWithResult:(didPop,result)async{
   if(didPop)return;
   if(await keys[tab].currentState?.maybePop()==true)return;
   if(mounted&&tab!=0)select(0);
  },child:Scaffold(
   body:IndexedStack(index:tab,children:[for(var i=0;i<5;i++)if(visited.contains(i))Navigator(key:keys[i],observers:[observers[i]],onGenerateRoute:(_)=>MaterialPageRoute<void>(settings:RouteSettings(name:'section:$i'),builder:(_)=>root(i)))else const SizedBox.shrink()]),
   bottomNavigationBar:!showNavigation?null:NavigationBar(selectedIndex:tab,onDestinationSelected:select,destinations:[
    NavigationDestination(icon:const Icon(Icons.home_outlined),selectedIcon:const Icon(Icons.home_rounded),label:context.tr('الرئيسية','Home')),
    NavigationDestination(icon:const Icon(Icons.storefront_outlined),label:context.tr('الفرع','Branch')),
    NavigationDestination(icon:const Icon(Icons.gavel_outlined),label:context.tr('المزادات','Auctions')),
    NavigationDestination(icon:const Icon(Icons.medical_services_outlined),label:context.tr('الطبي','Medical')),
    NavigationDestination(icon:const Icon(Icons.person_outline),label:context.tr('حسابي','Account')),
   ]),
  )));
 }
}
class _DepthObserver extends NavigatorObserver{
 _DepthObserver(this.onChanged);
 final ValueChanged<int> onChanged;
 final stack=<Route<dynamic>>[];
 @override void didPush(Route<dynamic> route,Route<dynamic>? previousRoute){stack.add(route);onChanged(stack.length);}
 @override void didPop(Route<dynamic> route,Route<dynamic>? previousRoute){stack.remove(route);onChanged(stack.length);}
 @override void didRemove(Route<dynamic> route,Route<dynamic>? previousRoute){stack.remove(route);onChanged(stack.length);}
 @override void didReplace({Route<dynamic>? newRoute,Route<dynamic>? oldRoute}){final i=oldRoute==null?-1:stack.indexOf(oldRoute);if(i>=0){if(newRoute!=null){stack[i]=newRoute;}else{stack.removeAt(i);}}else if(newRoute!=null){stack.add(newRoute);}onChanged(stack.length);}
}
