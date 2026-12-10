import 'dart:async';
import 'package:flutter/material.dart';
import '../domain/models.dart';
import '../domain/screens.dart';
import '../presentation/navigation.dart';
import '../presentation/shared/scope.dart';
import '../presentation/shared/widgets.dart';
import '../presentation/shell.dart';
import '../presentation/features/home_insights_carousel.dart';
import 'brand_art.dart';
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
  nav.push(MaterialPageRoute<void>(settings:RouteSettings(name:signature),builder:(_)=>grouped?ConnectedWorkspace(route):extra?ConnectedExtraPage(route):ScreenPage(route,id:id,seed:seed??{},compact:true)));
 }
 Widget root(int i)=>i==4?const ScreenPage('H08',compact:true):ConnectedHub(section:i);
 @override Widget build(BuildContext context){
  final app=context.app;
  if(app.bootstrap.isEmpty)return Scaffold(body:BotanicalCanvas(child:SafeArea(child:Center(child:Padding(padding:const EdgeInsets.all(22),child:Column(mainAxisSize:MainAxisSize.min,children:[
   Image.asset(BlueprintArt.logo,width:76,height:76),const SizedBox(height:20),
   if(app.accessError==null)...[const CircularProgressIndicator(),const SizedBox(height:12),Text(context.tr('جاري التحقق من الحساب والتفويضات','Verifying account and delegations'))]
   else...[Notice(failureText(context,app.accessError!),error:true),const SizedBox(height:12),BusyButton(label:context.tr('إعادة الاتصال','Reconnect'),run:app.refreshAccess)],
   TextButton(onPressed:app.logout,child:Text(context.tr('تسجيل الخروج','Sign out'))),
  ]))))));
  if(scope!=app.scopeRevision){
   scope=app.scopeRevision;
   // Discard stale protected routes on any change to delegation or authority.
   for(var i=0;i<5;i++){keys[i]=GlobalKey<NavigatorState>();observers[i]=_observer(i);depth[i]=1;}
   visited..clear()..add(tab);
  }
  return NavScope(open:open,child:PopScope(canPop:false,onPopInvokedWithResult:(didPop,result)async{
   if(didPop)return;
   if(await keys[tab].currentState?.maybePop()==true)return;
   if(mounted&&tab!=0)select(0);
  },child:Scaffold(
   body:IndexedStack(index:tab,children:[for(var i=0;i<5;i++)if(visited.contains(i))Navigator(key:keys[i],observers:[observers[i]],onGenerateRoute:(_)=>MaterialPageRoute<void>(settings:RouteSettings(name:'section:$i'),builder:(_)=>root(i)))else const SizedBox.shrink()]),
   bottomNavigationBar:depth[tab]>1?null:NavigationBar(selectedIndex:tab,onDestinationSelected:select,destinations:[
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
class _HubLink{
 const _HubLink(this.id,this.ar,this.en,this.icon,{this.mask=0});
 final String id,ar,en;final IconData icon;final int mask;
}
class ConnectedHub extends StatelessWidget{
 const ConnectedHub({super.key,required this.section});
 final int section;
 static const branchSales=[
  _HubLink('T02','نقطة البيع','Point of sale',Icons.point_of_sale_outlined,mask:Cap.sell|Cap.cash),
  _HubLink('W-invoices','الفواتير وعروض الأسعار','Invoices & quotes',Icons.receipt_long_outlined),
  _HubLink('W-returns','المرتجعات والاستردادات','Returns & refunds',Icons.assignment_return_outlined),
  _HubLink('B20-live','دليل العملاء','Customers',Icons.people_outline),
 ];
 static const branchStock=[
  _HubLink('W-inventory','المخزون','Inventory',Icons.inventory_2_outlined),
  _HubLink('I05','تنبيهات المخزون','Stock alerts',Icons.warning_amber),
  _HubLink('W-transfers','التغذية والتحويلات','Stock requests & transfers',Icons.swap_horiz),
  _HubLink('W-count','الجرد والفروقات','Stock count & differences',Icons.fact_check_outlined),
  _HubLink('W-purchase','المشتريات والموردون','Purchases & suppliers',Icons.add_shopping_cart_outlined),
  _HubLink('T14','مرتجع شراء','Purchase returns',Icons.assignment_return_outlined),
 ];
 static const branchFinance=[
  _HubLink('W-cash','الصناديق والورديات','Cashboxes & shifts',Icons.account_balance_wallet_outlined),
  _HubLink('W-accounts','الحسابات والتسويات','Accounts & settlements',Icons.account_balance_outlined),
  _HubLink('B28-live','مطالبات الرد','Refund claims',Icons.payments_outlined),
 ];
 static const branchServices=[
  _HubLink('W-pickup','نقاط الاستلام والطلبات','Pickup points & orders',Icons.location_on_outlined),
  _HubLink('G01','المقترحات','Proposals',Icons.lightbulb_outline),
  _HubLink('N08','تقارير الفرع','Branch reports',Icons.bar_chart_rounded),
 ];
 static const auction=[
  _HubLink('A01','مزادات الوكيل','Agent auctions',Icons.gavel_outlined),
  _HubLink('A02','إنشاء مزاد','New auction',Icons.add_circle_outline),
 ];
 static const clinic=[
  _HubLink('C01','الاستشارات والإحالات','Consultations',Icons.forum_outlined),
  _HubLink('C12','الوصفات الطبية','Prescriptions',Icons.medication_outlined),
  _HubLink('C13','صرف الأدوية','Dispensing',Icons.medical_services_outlined),
  _HubLink('C14','طلبات الوصفات','Prescription orders',Icons.receipt_long_outlined),
 ];
 static const field=[
  _HubLink('F01','المهام الميدانية','Field tasks',Icons.assignment_outlined),
  _HubLink('F03','تقويم الزيارات','Calendar',Icons.calendar_month_outlined),
  _HubLink('F05','الزيارات','Visits',Icons.location_on_outlined),
  _HubLink('F09','الحملات','Campaigns',Icons.vaccines_outlined),
 ];
 bool allowed(BuildContext c,_HubLink l)=>connectedWorkspaces.containsKey(l.id)?canOpenWorkspace(c,l.id):connectedExtraRoutes.contains(l.id)?canOpenExtra(c,l.id):c.app.canOpen(screen(l.id))&&(l.mask==0||c.app.allows(l.mask));
 Widget group(BuildContext c,String title,List<_HubLink> links){
  final items=links.where((l)=>allowed(c,l)).toList();
  if(items.isEmpty)return const SizedBox.shrink();
  return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Padding(padding:const EdgeInsets.only(top:19,bottom:9),child:Text(title,style:Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800))),
   LayoutBuilder(builder:(c,b)=>Wrap(spacing:10,runSpacing:10,children:[for(final l in items)SizedBox(width:(b.maxWidth-10)/2,child:Card(child:InkWell(borderRadius:BorderRadius.circular(16),onTap:()=>c.open(l.id),child:Padding(padding:const EdgeInsets.all(13),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Icon(l.icon,color:Theme.of(c).colorScheme.primary,size:30),const SizedBox(height:8),Text(c.tr(l.ar,l.en),style:Theme.of(c).textTheme.titleSmall?.copyWith(fontWeight:FontWeight.w700)),
   ])))))])),
  ]);
 }
 Widget scopeCard(BuildContext c)=>Card(child:ListTile(leading:const Icon(Icons.warehouse_outlined),title:Text(c.tr('نطاق العمل','Work scope')),subtitle:Text(c.app.grant==null?c.tr('لا يوجد تفويض نشط','No active delegation'):'${c.tr("المخزن","Warehouse")} #${c.app.grant!.warehouse} · ${c.tr("الصندوق","Cashbox")} ${c.app.grant!.cashbox??"—"}'),trailing:const Icon(Icons.expand_more),onTap:()=>chooseScope(c)));
 Future<void> chooseScope(BuildContext c)async{
  final app=c.app;
  int? selected=app.grantId;
  final id=await showModalBottomSheet<int>(context:c,showDragHandle:true,isScrollControlled:true,useSafeArea:true,builder:(m)=>StatefulBuilder(builder:(m,update){
   final grants=app.access.grants.where((g)=>g.active).toList();
   final active=grants.where((g)=>g.id==selected).firstOrNull;
   return SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.all(18),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Text(c.tr('اختيار نطاق العمل والتفويض','Choose work scope'),style:Theme.of(m).textTheme.titleLarge),
    const SizedBox(height:12),
    for(final g in grants)Padding(padding:const EdgeInsets.only(bottom:8),child:Card(child:RadioListTile<int>(value:g.id,groupValue:selected,onChanged:(v)=>update(()=>selected=v),title:Text('${c.tr("المخزن","Warehouse")} #${g.warehouse}'),subtitle:Text('${c.tr("المؤسسة","Store")} #${g.store} · ${c.tr("الصندوق","Cashbox")} ${g.cashbox??"—"}')))),
    if(active!=null)...[
     Heading(c.tr('الصلاحيات الممنوحة','Granted capabilities')),
     Wrap(spacing:6,runSpacing:6,children:[for(final item in [(Cap.inventory,'المخزون','Inventory'),(Cap.sell,'البيع','Sales'),(Cap.purchase,'الشراء','Purchase'),(Cap.transfer,'التحويل','Transfer'),(Cap.count,'الجرد','Stock count'),(Cap.cash,'الصندوق','Cash'),(Cap.pickup,'الاستلام','Pickup'),(Cap.auction,'المزادات','Auctions'),(Cap.dispense,'الصرف','Dispense'),(Cap.credit,'الائتمان','Credit'),(Cap.discount,'الخصم','Discount')])if(active.allows(item.$1))Chip(avatar:const Icon(Icons.check,size:15),label:Text(c.tr(item.$2,item.$3)))]),
     if(active.json['endsAt']!=null)Fact(c.tr('انتهاء التفويض','Expires'),active.json['endsAt']),
     const SizedBox(height:12),
    ],
    if(grants.isEmpty)Text(c.tr('لا يوجد تفويض نشط','No active delegation')),
    FilledButton(onPressed:active==null?null:()=>Navigator.pop(m,selected),child:Text(c.tr('تأكيد الاختيار','Confirm selection'))),
   ])));
  }));
  if(id==null||id==app.grantId||!c.mounted)return;
  if(app.basket.isNotEmpty||app.auctionDraft.isNotEmpty){
   final ok=await confirm(c,c.tr('تغيير النطاق يمسح السلة ومسودة المزاد. هل تريد المتابعة؟','Changing scope clears the cart and auction draft. Continue?'));if(!ok||!c.mounted)return;
  }
  app.selectGrant(id);
 }
 @override Widget build(BuildContext context){
  final c=context,app=c.app;
  final title=[c.tr('الرئيسية','Home'),c.tr('إدارة الفرع','Branch management'),c.tr('المزادات','Auctions'),c.tr('العيادة والميدان','Clinic & field')][section];
  final color=[const Color(0xff1f6e43),const Color(0xff1f6e43),const Color(0xffc9772b),const Color(0xff2a6f97)][section];
  final art=[BlueprintArt.home,BlueprintArt.commerce,BlueprintArt.auction,BlueprintArt.clinical][section];
  return Scaffold(appBar:AppBar(title:Row(mainAxisSize:MainAxisSize.min,children:[Image.asset(BlueprintArt.logo,width:30,height:30),const SizedBox(width:8),Flexible(child:Text(c.tr('مزرعتي','Mazraa'),style:const TextStyle(fontWeight:FontWeight.w800)))]),actions:[IconButton(onPressed:()=>c.open('H07'),icon:const Icon(Icons.notifications_outlined)),IconButton(onPressed:()=>c.open('H04'),icon:const Icon(Icons.verified_user_outlined))]),
   body:SafeArea(top:false,child:RefreshIndicator(onRefresh:()async{try{await app.refreshAccess();}catch(e){if(c.mounted)toast(c,failureText(c,e));}},child:ListView(padding:const EdgeInsets.all(16),physics:const AlwaysScrollableScrollPhysics(),children:[
    WorkspaceHero(asset:art,title:title,subtitle:section==0?str(app.user['name']):c.tr('الخدمات حسب التفويض الفعلي','Services within authorized access'),accent:color,eyebrow:c.tr('مزرعتي','MAZRAA')),
    const SizedBox(height:12),
    if(app.accessError!=null)Notice(failureText(c,app.accessError!),error:true),
    if(section!=3)scopeCard(c),
    if(section==0||section==1)...[
     const SizedBox(height:12),const HomeInsightsCarousel(),
    ],
    if(section==0)...[
     group(c,c.tr('الإجراءات السريعة','Quick actions'),[branchSales.first,auction.last,clinic.first,field.first]),
     group(c,c.tr('إدارة الأعمال','Business tools'),[branchStock.first,branchFinance.first,branchServices.first,branchServices.last]),
    ],
    if(section==1)...[
     group(c,c.tr('المبيعات والعملاء','Sales & customers'),branchSales),
     group(c,c.tr('المخزون والتوريد','Inventory & supply'),branchStock),
     group(c,c.tr('المالية والصناديق','Finance & cashboxes'),branchFinance),
     group(c,c.tr('خدمات الفرع','Branch services'),branchServices),
     if(app.grant==null)Notice(c.tr('اختر تفويضًا نشطًا لعرض خدمات الفرع.','Select an active delegation to access branch services.')),
    ],
    if(section==2)...[
     group(c,c.tr('إدارة المزادات','Auction management'),auction),
     if(!app.allows(Cap.auction))Notice(c.tr('لا يوجد تفويض مزادات في النطاق الحالي.','No auction delegation in the current scope.')),
    ],
    if(section==3)...[
     group(c,c.tr('العيادة','Clinic'),clinic),
     group(c,c.tr('الميدان','Field'),field),
     if(!app.access.doctor&&!app.access.dispenser)Notice(c.tr('الخدمات الطبية تحتاج إلى اعتماد وترخيص صالحين.','Clinical services require valid approval and licensing.')),
    ],
    const SizedBox(height:20),
   ]))));
 }
}
