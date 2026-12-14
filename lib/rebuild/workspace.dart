import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../application/agent_app.dart';
import '../domain/models.dart';
import '../domain/api_origin.dart';
import '../domain/screens.dart';
import '../presentation/navigation.dart';
import '../presentation/shared/scope.dart';
import '../presentation/features/home_insights_data.dart';
import 'insight_visuals.dart';
import '../blueprint/connected_workspaces.dart';
import '../blueprint/connected_extensions.dart';

// Clean-room presentation layer. No legacy card, banner, home or notification widgets.
const green=Color(0xff1f6e43), amber=Color(0xffc9772b), blue=Color(0xff2a6f97);
String label(BuildContext c,String ar,String en)=>c.tr(ar,en);
String number(num? n)=>n==null?'—':NumberFormat('#,##0.##','en').format(n);
String dateText(Object? raw){final d=DateTime.tryParse(str(raw));return d==null?'—':DateFormat('yyyy/MM/dd HH:mm').format(d.toLocal());}
String errorMessage(BuildContext c,Object? e)=>e is Failure?switch(e.status){
 401=>c.tr('انتهت الجلسة','Session expired'),
 403=>c.tr('غير متاح ضمن الصلاحيات الحالية','Unavailable in this scope'),
 409=>c.tr('تغيرت البيانات. حدّثها قبل المتابعة.','Data changed. Refresh first.'),
 _=>e.uncertain?c.tr('النتيجة غير مؤكدة. راجع المزامنة.','Result unconfirmed. Check sync.'):c.tr('تعذر إتمام الطلب','Request failed'),
}:c.tr('تعذر الاتصال. حاول مجددًا.','Connection failed. Try again.');
void message(BuildContext c,String text)=>ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(text)));
bool permitted(BuildContext c,String route)=>connectedWorkspaces.containsKey(route)?canOpenWorkspace(c,route):connectedExtraRoutes.contains(route)?canOpenExtra(c,route):c.app.canOpen(screen(route));
class WorkAction{
 const WorkAction(this.route,this.ar,this.en,this.icon,this.tint);
 final String route,ar,en;final IconData icon;final Color tint;
}
const branchActions=<WorkAction>[
 WorkAction('T02','نقطة البيع','Point of sale',Icons.point_of_sale_outlined,green),
 WorkAction('W-invoices','الفواتير وعروض الأسعار','Invoices & quotations',Icons.receipt_long_outlined,green),
 WorkAction('W-inventory','المخزون','Inventory',Icons.inventory_2_outlined,blue),
 WorkAction('W-transfers','التغذية والتحويلات','Supply & transfers',Icons.swap_horiz,green),
 WorkAction('W-count','الجرد','Stock count',Icons.fact_check_outlined,green),
 WorkAction('W-purchase','المشتريات','Purchasing',Icons.shopping_cart_outlined,amber),
 WorkAction('W-returns','المرتجعات','Returns',Icons.assignment_return_outlined,amber),
 WorkAction('W-cash','الصندوق','Cashbox',Icons.account_balance_wallet_outlined,amber),
 WorkAction('W-accounts','الحسابات والتسويات','Accounts & settlements',Icons.account_balance_outlined,green),
 WorkAction('W-pickup','طلبات الاستلام','Pickup orders',Icons.local_shipping_outlined,blue),
 WorkAction('G01','المقترحات','Proposals',Icons.lightbulb_outline,amber),
 WorkAction('W-reviews','المراجعات والسياسات','Reviews & policies',Icons.rule_outlined,green),
 WorkAction('N08','التقارير','Reports',Icons.bar_chart_outlined,blue),
 WorkAction('B20-live','دليل العملاء','Customers',Icons.people_outline,blue),
];
const auctionActions=<WorkAction>[
 WorkAction('A01','مزاداتي','My auctions',Icons.gavel_outlined,amber),
 WorkAction('A02','إنشاء مزاد','Create auction',Icons.add_circle_outline,amber),
];
const medicalActions=<WorkAction>[
 WorkAction('C01','الاستشارات','Consultations',Icons.medical_services_outlined,blue),
 WorkAction('W-prescriptions','الوصفات والصرف','Prescriptions & dispensing',Icons.medication_outlined,blue),
 WorkAction('W-field','المهام الميدانية','Field tasks',Icons.assignment_outlined,green),
 WorkAction('F09','الحملات والتحصينات','Campaigns',Icons.vaccines_outlined,blue),
];
const syncAction=WorkAction('H09','المزامنة','Sync',Icons.sync,blue);
class SurfacePanel extends StatelessWidget{
 const SurfacePanel({super.key,required this.child,this.padding=const EdgeInsets.all(12)});
 final Widget child;final EdgeInsetsGeometry padding;
 @override Widget build(BuildContext c){
  final colors=Theme.of(c).colorScheme;
  // Own the Material surface so descendant ListTile/InkWell widgets paint
  // highlights and ripples above the background rather than beneath a decoration.
  return Material(
   color:colors.surface,
   surfaceTintColor:Colors.transparent,
   elevation:1,
   shadowColor:const Color(0x16000000),
   shape:RoundedRectangleBorder(
    borderRadius:BorderRadius.circular(16),
    side:BorderSide(color:colors.outline),
   ),
   clipBehavior:Clip.antiAlias,
   child:Padding(padding:padding,child:child),
  );
 }
}
class SectionLabel extends StatelessWidget{
 const SectionLabel(this.title,this.icon,{super.key,this.action});
 final String title;final IconData icon;final Widget? action;
 @override Widget build(BuildContext c)=>Row(children:[Icon(icon,size:19),const SizedBox(width:6),Expanded(child:Text(title,style:Theme.of(c).textTheme.titleMedium)),if(action!=null)action!]);
}
class AccountHeader extends StatefulWidget{
 const AccountHeader({super.key,this.back=false});
 final bool back;
 @override State<AccountHeader> createState()=>_AccountHeaderState();
}
class _AccountHeaderState extends State<AccountHeader>{
 bool busy=false;
 @override Widget build(BuildContext c){
  final app=c.app,profile=obj(app.profile['profile']);
  final name=str(app.user['name']??obj(app.profile['user'])['name']);
  final available=profile['isAvailable']==true;
  return DecoratedBox(decoration:const BoxDecoration(gradient:LinearGradient(
   begin:Alignment.topRight,end:Alignment.bottomLeft,colors:[Color(0xff11533a),green])),
   child:SafeArea(bottom:false,child:Padding(padding:const EdgeInsetsDirectional.fromSTEB(12,7,12,12),child:Column(children:[
   Row(mainAxisAlignment:MainAxisAlignment.center,children:[
    Image.asset('assets/branding/mazraa.png',width:28,height:28,fit:BoxFit.contain),
    const SizedBox(width:7),
    Flexible(child:Text(c.tr('مزرعتي — الطبيب والوكيل','Mazraa — Doctor & Agent'),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:16,fontWeight:FontWeight.w700))),
   ]),
   const SizedBox(height:8),
   Row(children:[
   if(widget.back)IconButton(onPressed:()=>Navigator.maybePop(c),icon:const Icon(Icons.arrow_back,color:Colors.white)),
   RebuildPhoto(url:str(app.user['profileImageUrl']??obj(app.profile['user'])['profileImageUrl']),size:52,icon:Icons.person_outline,round:true),
   const SizedBox(width:8),
   Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(name.isEmpty?c.tr('حسابي','My account'):name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800,fontSize:15)),
    Text(app.access.doctor?(app.grant!=null?c.tr('طبيب بيطري · وكيل','Veterinarian · Agent'):c.tr('طبيب بيطري','Veterinarian')):c.tr('وكيل','Agent'),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white70,fontSize:11)),
   ])),
   if(app.access.doctor)Container(padding:const EdgeInsets.symmetric(horizontal:7,vertical:2),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(10)),child:Row(mainAxisSize:MainAxisSize.min,children:[
    Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(c.tr('الاستشارات','Consultations'),style:const TextStyle(fontSize:10,color:Colors.black87,fontWeight:FontWeight.w700)),Text(available?c.tr('متاح الآن','Available'):c.tr('غير متاح','Unavailable'),style:const TextStyle(fontSize:10,color:green))]),
    SizedBox(width:44,height:36,child:Transform.scale(scale:.75,child:Switch(value:available,onChanged:busy?null:(v)async{
     final epoch=app.repo.epoch;setState(()=>busy=true);
     try{await app.repo.write('PATCH','/api/agent/availability',{'available':v});if(app.repo.epoch==epoch)await app.refreshAccess();}
     catch(e){if(mounted)message(c,errorMessage(c,e));}finally{if(mounted)setState(()=>busy=false);}
    }))),
   ])),
   if(!widget.back)IconButton(tooltip:c.tr('الإشعارات','Notifications'),onPressed:()=>c.open('H07'),icon:const Icon(Icons.notifications_outlined,color:Colors.white)),
  ]),]))));
 }
}
Future<void> pickScope(BuildContext c)async{
 final app=c.app,epoch=app.repo.epoch;int? selected=app.grantId;
 final result=await showModalBottomSheet<int>(context:c,isScrollControlled:true,useSafeArea:true,builder:(m)=>StatefulBuilder(builder:(m,update){
  final grants=app.access.grants.where((g)=>g.active).toList();
  final chosen=grants.where((g)=>g.id==selected).firstOrNull;
  return FractionallySizedBox(heightFactor:.85,child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
   SectionLabel(c.tr('تغيير نطاق العمل','Change work scope'),Icons.layers_outlined,action:IconButton(onPressed:()=>Navigator.pop(m),icon:const Icon(Icons.close))),
   Text(c.tr('اختر تفويضًا صالحًا يحدد المؤسسة والمخزن والصندوق معًا.','Choose an authorized store, warehouse and cashbox together.')),
   const SizedBox(height:12),
   Expanded(child:ListView(children:[
    for(final g in grants)Padding(padding:const EdgeInsets.only(bottom:8),child:SurfacePanel(child:RadioListTile<int>(value:g.id,groupValue:selected,onChanged:(v)=>update(()=>selected=v),title:Text('${c.tr('المخزن','Warehouse')} #${g.warehouse}'),subtitle:Text('${c.tr('المؤسسة','Store')} #${g.store} · ${c.tr('الصندوق','Cashbox')} ${g.cashbox??'—'}')))),
    if(grants.isEmpty)Center(child:Text(c.tr('لا يوجد تفويض نشط','No active delegation'))),
    if(chosen!=null)...[
     SectionLabel(c.tr('الصلاحيات الممنوحة','Granted permissions'),Icons.verified_user_outlined),
     Wrap(spacing:5,runSpacing:4,children:[for(final item in [(Cap.inventory,'المخزون','Inventory'),(Cap.sell,'البيع','Sales'),(Cap.purchase,'الشراء','Purchases'),(Cap.transfer,'التحويل','Transfer'),(Cap.count,'الجرد','Count'),(Cap.cash,'الصندوق','Cash'),(Cap.pickup,'الاستلام','Pickup'),(Cap.auction,'المزادات','Auctions'),(Cap.dispense,'الصرف','Dispense'),(Cap.credit,'الائتمان','Credit'),(Cap.discount,'الخصم','Discount')])if(chosen.allows(item.$1))Chip(label:Text(c.tr(item.$2,item.$3)),avatar:const Icon(Icons.check,size:14))]),
    ],
   ])),
   if(app.basket.isNotEmpty||app.auctionDraft.isNotEmpty)Padding(padding:const EdgeInsets.all(8),child:Text(c.tr('تنبيه: تغيير النطاق يمسح سلة البيع ومسودة المزاد.','Changing scope clears the sale cart and auction draft.'),style:const TextStyle(color:amber))),
   Row(children:[Expanded(child:OutlinedButton(onPressed:()=>Navigator.pop(m),child:Text(c.tr('إلغاء','Cancel')))),const SizedBox(width:8),Expanded(flex:2,child:FilledButton(onPressed:chosen==null?null:()=>Navigator.pop(m,chosen.id),child:Text(c.tr('تأكيد النطاق','Confirm scope'))))]),
  ])));
 }));
 if(result!=null&&c.mounted&&epoch==app.repo.epoch)app.selectGrant(result);
}
class ScopePanel extends StatelessWidget{
 const ScopePanel({super.key,this.sale=false});
 final bool sale;
 @override Widget build(BuildContext c){
  final g=c.app.grant;
  return SurfacePanel(padding:const EdgeInsets.all(10),child:Column(children:[
   SectionLabel(sale?c.tr('نقطة البيع','Point of sale'):c.tr('نطاق العمل الحالي','Current work scope'),sale?Icons.point_of_sale_outlined:Icons.layers_outlined,action:OutlinedButton.icon(style:OutlinedButton.styleFrom(minimumSize:const Size(0,36),padding:const EdgeInsets.symmetric(horizontal:8)),onPressed:()=>pickScope(c),icon:const Icon(Icons.swap_horiz,size:16),label:Text(c.tr('تغيير النطاق','Change')))),
   const Divider(height:14),
   if(g==null)Text(c.tr('لا يوجد تفويض نشط','No active delegation'))else Row(children:[
    for(final item in [(c.tr('المؤسسة','Store'),str(g.json['storeName']).isEmpty?'#${g.store}':str(g.json['storeName']),Icons.business_outlined),(c.tr('المخزن','Warehouse'),str(g.json['warehouseName']).isEmpty?'#${g.warehouse}':str(g.json['warehouseName']),Icons.warehouse_outlined),(c.tr('الصندوق','Cashbox'),str(g.json['cashBoxName']).isEmpty?(g.cashbox==null?'—':'#${g.cashbox}'):str(g.json['cashBoxName']),Icons.account_balance_wallet_outlined)])
    Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:Column(children:[
     Row(mainAxisAlignment:MainAxisAlignment.center,children:[
      Container(padding:const EdgeInsets.all(4),decoration:BoxDecoration(color:Theme.of(c).colorScheme.primaryContainer,borderRadius:BorderRadius.circular(8)),child:Icon(item.$3,size:17,color:Theme.of(c).colorScheme.primary)),
      const SizedBox(width:4),Flexible(child:Text(item.$1,maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(c).textTheme.bodySmall)),
     ]),
     const SizedBox(height:4),
     Text(item.$2,textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:Theme.of(c).textTheme.titleMedium)]))),
   ]),
  ]));
 }
}
class ActionGrid extends StatelessWidget{
 const ActionGrid(this.actions,{super.key,this.columns=4,this.onOpen});
 final List<WorkAction> actions;final int columns;final void Function(String)? onOpen;
 @override Widget build(BuildContext c){
  final items=actions.where((a)=>permitted(c,a.route)).toList();
  return LayoutBuilder(builder:(c,b){
   final n=b.maxWidth<340?math.min(columns,3):columns;
   return Wrap(spacing:6,runSpacing:6,children:[for(final a in items)SizedBox(width:(b.maxWidth-(n-1)*6)/n,child:Material(color:Theme.of(c).colorScheme.surface,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10),side:BorderSide(color:Theme.of(c).colorScheme.outline)),child:InkWell(borderRadius:BorderRadius.circular(10),onTap:()=>onOpen!=null?onOpen!(a.route):c.open(a.route),child:Padding(padding:const EdgeInsets.symmetric(vertical:11,horizontal:3),child:Column(children:[Icon(a.icon,color:a.tint,size:25),const SizedBox(height:5),Text(c.tr(a.ar,a.en),textAlign:TextAlign.center,maxLines:3,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700))])))))]);
  });
 }
}
class RebuiltWorkspace extends StatelessWidget{
 const RebuiltWorkspace({super.key,required this.section});final int section;
 @override Widget build(BuildContext c){
  final app=c.app;
  return Scaffold(body:Column(children:[
   const AccountHeader(),
   Expanded(child:RefreshIndicator(onRefresh:()async{try{await app.refreshAccess();}catch(e){if(c.mounted)message(c,errorMessage(c,e));}},child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(10),children:[
    if(section==0)...[
     const ScopePanel(),const SizedBox(height:8),const RebuiltInsights(),const SizedBox(height:8),
     const FollowUpPanel(),const SizedBox(height:8),
     SurfacePanel(child:Column(children:[SectionLabel(c.tr('الإجراءات السريعة','Quick actions'),Icons.bolt_outlined,action:TextButton(onPressed:()=>showModalBottomSheet<void>(context:c,isScrollControlled:true,useSafeArea:true,builder:(m)=>FractionallySizedBox(heightFactor:.75,child:ListView(padding:const EdgeInsets.all(12),children:[SectionLabel(c.tr('جميع الإجراءات السريعة','All quick actions'),Icons.bolt_outlined),const SizedBox(height:12),ActionGrid([...branchActions,...auctionActions,...medicalActions,syncAction],columns:3,onOpen:(route){Navigator.pop(m);c.open(route);})]))),child:Text(c.tr('الكل','All')))),ActionGrid([branchActions[0],auctionActions[1],branchActions[2],medicalActions[0],medicalActions[2],branchActions[7],branchActions[9],branchActions[12]])])),
     const SizedBox(height:10),const SyncStrip(),
    ]else if(section==1)...[
     const ScopePanel(),const SizedBox(height:10),
     if(app.grant==null)SurfacePanel(child:Column(children:[const Icon(Icons.lock_outline,size:48,color:green),Text(c.tr('اختر تفويضًا نشطًا لعرض خدمات الفرع.','Select an active delegation to access branch services.'),textAlign:TextAlign.center),FilledButton(onPressed:()=>pickScope(c),child:Text(c.tr('اختيار نطاق العمل','Choose scope')))]))
     else...[
      const RebuiltInsights(branch:true),const SizedBox(height:8),
      SurfacePanel(child:Column(children:[SectionLabel(c.tr('عمليات الفرع','Branch operations'),Icons.storefront_outlined),const SizedBox(height:8),const ActionGrid(branchActions,columns:4)])),
     ],
    ]else if(section==2)...[
     const ScopePanel(),const SizedBox(height:10),SurfacePanel(child:Column(children:[SectionLabel(c.tr('إدارة المزادات','Auctions'),Icons.gavel_outlined),const SizedBox(height:12),const ActionGrid(auctionActions,columns:2),if(!app.allows(Cap.auction))Text(c.tr('لا يوجد تفويض مزادات في النطاق الحالي.','No auction authorization in this scope.'))])),
    ]else if(section==3)...[
     SurfacePanel(child:Column(children:[SectionLabel(c.tr('العيادة والميدان','Clinic & field'),Icons.medical_services_outlined),const SizedBox(height:10),const ActionGrid(medicalActions,columns:2),if(!app.access.doctor&&!app.access.dispenser)Text(c.tr('الخدمات الطبية تتطلب اعتمادًا وترخيصًا صالحين.','Medical services require valid authorization.'))])),
    ]else ...[
     SurfacePanel(child:Column(children:[SectionLabel(c.tr('حسابي','Account'),Icons.person_outline),const SizedBox(height:10),Text(str(app.user['name']),style:Theme.of(c).textTheme.titleLarge),Text(str(app.user['email'])),const Divider(),for(final item in [('H04','الملف المهني والتراخيص','Professional profile',Icons.verified_user_outlined),('H06','التفويضات ونطاق العمل','Work scopes',Icons.layers_outlined),('H11','الأمان والحساب','Security',Icons.security_outlined),('H10','الدعم والمساعدة','Support',Icons.help_outline),('H09','المزامنة','Sync',Icons.sync),('H08','تعديل الحساب والتفضيلات','Account preferences',Icons.settings_outlined)])ListTile(leading:Icon(item.$4,color:green),title:Text(c.tr(item.$2,item.$3)),trailing:const Icon(Icons.chevron_right),onTap:()=>item.$1=='H06'?pickScope(c):c.open(item.$1))])),
     const SizedBox(height:10),OutlinedButton.icon(onPressed:()async{final yes=await showDialog<bool>(context:c,builder:(m)=>AlertDialog(title:Text(c.tr('تسجيل الخروج','Sign out')),content:Text(c.tr('سيتم مسح المسودات السريرية المحلية.','Local clinical drafts will be cleared.')),actions:[TextButton(onPressed:()=>Navigator.pop(m,false),child:Text(c.tr('إلغاء','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(m,true),child:Text(c.tr('تأكيد','Confirm')))]));if(yes==true&&c.mounted)await app.logout();},icon:const Icon(Icons.logout),label:Text(c.tr('تسجيل الخروج','Sign out'))),
    ],
    const SizedBox(height:12),
   ]))),
  ]));
 }
}
class RebuiltInsights extends StatefulWidget{
 const RebuiltInsights({super.key,this.branch=false});
 final bool branch;
 @override State<RebuiltInsights> createState()=>_RebuiltInsightsState();
}
class _RebuiltInsightsState extends State<RebuiltInsights>{
 final controller=PageController();final tabScroll=ScrollController();final tabKeys=<InsightKind,GlobalKey>{};int index=0;String signature='';final cache=<InsightKind,Future<InsightSnapshot>>{};DateTimeRange? period;
 @override void dispose(){controller.dispose();tabScroll.dispose();super.dispose();}
 void reveal(InsightKind kind){WidgetsBinding.instance.addPostFrameCallback((_){final render=tabKeys[kind]?.currentContext?.findRenderObject();if(mounted&&tabScroll.hasClients&&render!=null)tabScroll.position.ensureVisible(render,alignment:.5,duration:const Duration(milliseconds:180),curve:Curves.easeOut);});}
 Future<InsightSnapshot> load(AgentApp app,InsightKind kind)=>cache.putIfAbsent(kind,()=>HomeInsightsData.load(app,kind,fromUtc:period?.start,beforeUtc:period?.end));
 Future<void> choosePeriod(BuildContext c)async{
  final now=DateTime.now().toUtc(),today=DateTime.utc(now.year,now.month,now.day),end=today.add(const Duration(days:1));
  final choice=await showModalBottomSheet<int>(context:c,useSafeArea:true,builder:(m)=>Padding(padding:const EdgeInsets.all(16),child:Column(mainAxisSize:MainAxisSize.min,children:[
   SectionLabel(c.tr('اختيار الفترة','Select period'),Icons.calendar_today_outlined),
   for(final item in [(1,c.tr('اليوم','Today')),(7,c.tr('آخر 7 أيام','Last 7 days')),(30,c.tr('آخر 30 يومًا','Last 30 days')),(0,c.tr('مخصص','Custom'))])ListTile(title:Text(item.$2),onTap:()=>Navigator.pop(m,item.$1)),
   Text(c.tr('التقارير الزمنية تستخدم UTC، حتى 93 يومًا.','Reporting uses UTC, up to 93 days.')),
  ])));
  if(choice==null||!c.mounted)return;
  DateTimeRange range;
  if(choice==0){
   final picked=await showDateRangePicker(context:c,firstDate:DateTime(2000),lastDate:DateTime(today.year,today.month,today.day));
   if(picked==null||!c.mounted)return;
   final a=DateTime.utc(picked.start.year,picked.start.month,picked.start.day),b=DateTime.utc(picked.end.year,picked.end.month,picked.end.day).add(const Duration(days:1));
   if(b.difference(a).inDays>93){message(c,c.tr('الحد الأقصى 93 يومًا.','Maximum 93 days.'));return;}
   range=DateTimeRange(start:a,end:b);
  }else{range=DateTimeRange(start:end.subtract(Duration(days:choice)),end:end);}
  setState((){period=range;cache.clear();});
 }
 @override Widget build(BuildContext c){
  final app=c.app,available=HomeInsightsData.available(c.app);
  final kinds=widget.branch?[for(final k in [InsightKind.inventory,InsightKind.sales,InsightKind.finance,InsightKind.pickup,InsightKind.purchasing])if(available.contains(k))k]:available;
  final sig='${app.scopeRevision}:${app.revision}:${app.refreshTick}:${app.language}';
  if(sig!=signature){signature=sig;cache.clear();}
  if(index>=kinds.length){index=0;WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&controller.hasClients)controller.jumpToPage(0);});}
  if(kinds.isEmpty)return const SizedBox.shrink();
  final scheme=Theme.of(c).colorScheme, dark=Theme.of(c).brightness==Brightness.dark;
  final selected=kinds[index];
  final scale=MediaQuery.textScalerOf(c).scale(1).clamp(1.0,1.6).toDouble();
  return SurfacePanel(padding:const EdgeInsets.all(9),child:Column(children:[
   if(widget.branch)...[SectionLabel(c.tr('مؤشرات الفرع','Branch indicators'),Icons.storefront_outlined),const SizedBox(height:6)],
   SizedBox(height:40,child:SingleChildScrollView(controller:tabScroll,scrollDirection:Axis.horizontal,child:Row(children:[
    for(var i=0;i<kinds.length;i++)Padding(key:tabKeys.putIfAbsent(kinds[i],GlobalKey.new),padding:const EdgeInsetsDirectional.only(end:5),child:ChoiceChip(
     avatar:Icon(kinds[i].icon,size:16,color:i==index?Colors.white:scheme.primary),
     label:Text(kinds[i].title(app.ar),style:TextStyle(fontSize:11,fontWeight:FontWeight.w700,color:i==index?Colors.white:scheme.onSurface)),
     selectedColor:green,backgroundColor:scheme.surface,selected:i==index,onSelected:(_){if(controller.hasClients)controller.jumpToPage(i);},showCheckmark:false)),
   ]))),
   const SizedBox(height:6),
   DecoratedBox(decoration:BoxDecoration(
    borderRadius:BorderRadius.circular(16),
    gradient:LinearGradient(begin:Alignment.topRight,end:Alignment.bottomLeft,colors:dark?[const Color(0xff254737),scheme.surface]:[const Color(0xffe5f2e9),scheme.surface,scheme.surface])),
    child:Padding(padding:const EdgeInsets.all(8),child:Column(children:[
     Row(children:[
      Icon(selected.icon,color:scheme.primary,size:23),const SizedBox(width:6),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       Text(selected.title(app.ar),style:Theme.of(c).textTheme.titleMedium),
       Text(selected.subtitle(app.ar),maxLines:2,overflow:TextOverflow.ellipsis,style:Theme.of(c).textTheme.bodySmall),
      ])),
      if(const [InsightKind.clinic,InsightKind.sales,InsightKind.field,InsightKind.finance,InsightKind.sync].contains(selected))
       OutlinedButton.icon(style:OutlinedButton.styleFrom(backgroundColor:scheme.surface,minimumSize:const Size(0,36),padding:const EdgeInsets.symmetric(horizontal:8)),onPressed:()=>choosePeriod(c),icon:const Icon(Icons.calendar_today_outlined,size:15),label:Text(period==null?c.tr('الفترة','Period'):'${period!.duration.inDays} ${c.tr('يوم','d')}',style:const TextStyle(fontSize:11)))
      else Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:5),decoration:BoxDecoration(color:scheme.surface,borderRadius:BorderRadius.circular(10)),child:Text(c.tr('الحالة الحالية','Current'),style:Theme.of(c).textTheme.bodySmall)),
     ]),
     const SizedBox(height:8),
     SizedBox(height:(selected==InsightKind.overview?150:218)*scale,child:PageView.builder(controller:controller,itemCount:kinds.length,onPageChanged:(i){setState(()=>index=i);reveal(kinds[i]);},itemBuilder:(c,i){
      if(i!=index)return const SizedBox.shrink();
      return FutureBuilder<InsightSnapshot>(future:load(app,kinds[i]),builder:(c,s){
       if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
       if(s.hasError)return Center(child:TextButton.icon(onPressed:()=>setState(()=>cache.remove(kinds[i])),icon:const Icon(Icons.refresh),label:Text(c.tr('إعادة المحاولة','Retry'))));
       return InsightVisualPage(kind:kinds[i],snapshot:s.data!,arabic:app.ar,onDetails:()=>showDetails(c,kinds[i],s.data!));
      });
     })),
    ]))),
   const SizedBox(height:7),Row(mainAxisAlignment:MainAxisAlignment.center,children:[for(var i=0;i<kinds.length;i++)AnimatedContainer(duration:const Duration(milliseconds:160),width:i==index?15:5,height:5,margin:const EdgeInsets.symmetric(horizontal:2),decoration:BoxDecoration(color:i==index?green:scheme.outline,borderRadius:BorderRadius.circular(4)))]),
  ]));
 }
 void showDetails(BuildContext c,InsightKind k,InsightSnapshot v)=>showModalBottomSheet<void>(context:c,useSafeArea:true,isScrollControlled:true,builder:(m)=>FractionallySizedBox(heightFactor:.82,child:ListView(padding:const EdgeInsets.all(14),children:[
  SectionLabel(k.title(c.app.ar),k.icon),Text(v.period(c.app.ar)),const SizedBox(height:10),
  if(v.headline!=null)Text('${number(v.headline)} ${v.currency??''}',style:Theme.of(m).textTheme.headlineMedium),
  for(final a in v.values)ListTile(title:Text(a.label(c.app.ar)),trailing:Text('${number(a.value)} ${a.unit(c.app.ar)}')),
  for(final part in v.parts.where((p)=>!v.values.any((x)=>x.en==p.en&&x.value==p.value)))ListTile(dense:true,title:Text(part.label(c.app.ar)),trailing:Text(number(part.value))),
  if(v.series.isNotEmpty||v.parts.isNotEmpty)SizedBox(height:160,child:InsightDataChart(kind:k,snapshot:v,arabic:c.app.ar)),
  if(v.days.isNotEmpty)for(var i=0;i<v.series.length;i++)ListTile(dense:true,title:Text(i<v.days.length?v.days[i]:'${i+1}'),trailing:Text('${number(v.series[i])} ${v.currency??''}${i<v.secondary.length?' · ${number(v.secondary[i])}':''}')),
  if(v.note(c.app.ar).isNotEmpty)Text(v.note(c.app.ar)),
  if(k!=InsightKind.overview)FilledButton(onPressed:(){Navigator.pop(m);c.open(k.route);},child:Text(k.action(c.app.ar))),
 ])));
}
class MetricTile extends StatelessWidget{
 const MetricTile({super.key,required this.value,required this.icon,required this.tint,required this.onTap});
 final InsightValue value;final IconData icon;final Color tint;final VoidCallback onTap;
 @override Widget build(BuildContext c)=>Material(color:tint.withValues(alpha:.10),borderRadius:BorderRadius.circular(10),child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(10),child:Padding(padding:const EdgeInsets.all(5),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
  Icon(icon,color:tint,size:18),const SizedBox(height:2),Text(value.label(c.app.ar),textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:10,fontWeight:FontWeight.w600)),
  const SizedBox(height:2),FittedBox(fit:BoxFit.scaleDown,child:Text(number(value.value),style:const TextStyle(fontSize:20,fontWeight:FontWeight.w800))),if(value.unit(c.app.ar).isNotEmpty)Text(value.unit(c.app.ar),style:const TextStyle(fontSize:10)),
 ]))));
}
class MetricBars extends StatelessWidget{
 const MetricBars(this.values,{super.key});final List<double> values;
 @override Widget build(BuildContext c){final maxValue=values.fold<double>(0,(m,x)=>math.max(m,x.abs()));return LayoutBuilder(builder:(c,b)=>Row(crossAxisAlignment:CrossAxisAlignment.end,children:[for(final v in values)Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:1),child:Container(height:maxValue==0?0:(v.abs()/maxValue)*b.maxHeight,decoration:BoxDecoration(color:green.withValues(alpha:.65),borderRadius:const BorderRadius.vertical(top:Radius.circular(3))))))]));}
}
class FollowUpPanel extends StatelessWidget{
 const FollowUpPanel({super.key});
 @override Widget build(BuildContext c){
  final app=c.app,summary=app.summary;
  final entries=[
   if(app.access.doctor)('C01','إحالات جديدة','New referrals',Icons.medical_services_outlined,summary['caseOffers'],blue),
   if(app.access.doctor)('C01','حالات نشطة','Active cases',Icons.forum_outlined,summary['activeCases'],green),
   if(app.allows(Cap.inventory))('G01','مقترحات بانتظار المراجعة','Pending proposals',Icons.lightbulb_outline,summary['pendingProposals'],amber),
   if(app.allows(Cap.cash))('W-cash','ورديات مفتوحة','Open shifts',Icons.account_balance_wallet_outlined,summary['openShifts'],green),
  ];
  return SurfacePanel(padding:const EdgeInsets.all(10),child:Column(children:[SectionLabel(c.tr('تحتاج إلى متابعة','Needs attention'),Icons.checklist_rounded),
   Text(c.tr('ملخص أعمال الحساب','Account-wide work summary'),style:Theme.of(c).textTheme.bodySmall),
   const SizedBox(height:4),
   for(var i=0;i<entries.length;i++)...[
    if(i>0)const Divider(height:1),
    InkWell(borderRadius:BorderRadius.circular(8),onTap:()=>c.open(entries[i].$1),child:Padding(padding:const EdgeInsets.symmetric(vertical:5,horizontal:2),child:Row(children:[
     Container(padding:const EdgeInsets.all(6),decoration:BoxDecoration(color:entries[i].$6.withValues(alpha:.12),borderRadius:BorderRadius.circular(9)),child:Icon(entries[i].$4,color:entries[i].$6,size:19)),
     const SizedBox(width:8),
     Expanded(child:Text(c.tr(entries[i].$2,entries[i].$3),style:Theme.of(c).textTheme.bodyMedium)),
     Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:3),decoration:BoxDecoration(color:Theme.of(c).colorScheme.primaryContainer,borderRadius:BorderRadius.circular(20)),child:Text(entries[i].$5==null?'—':str(entries[i].$5),style:Theme.of(c).textTheme.titleMedium)),
     const SizedBox(width:4),const Icon(Icons.chevron_right,size:17),
    ]))),
   ],
   if(entries.isEmpty)Text(c.tr('لا توجد خدمات متابعة مخولة','No authorized follow-up services')),
  ]));
 }
}
class SyncStrip extends StatelessWidget{
 const SyncStrip({super.key});
 @override Widget build(BuildContext c)=>SurfacePanel(child:InkWell(onTap:()=>c.open('H09'),child:Row(children:[
  const Icon(Icons.sync,size:19,color:green),const SizedBox(width:6),Expanded(child:Text(c.tr('المزامنة والحالة','Sync & status'),style:Theme.of(c).textTheme.titleMedium)),
  FutureBuilder<List<Json>>(future:c.app.pending(),builder:(c,s)=>Text('${c.tr('معلقة','Pending')}: ${s.hasData?s.data!.length:'—'}')),const Icon(Icons.chevron_right),
 ])));
}
String? notificationRoute(String t){
 if(t.startsWith('vet.case.')||t=='vet.message'||t=='vet.record.updated'||t=='vet.appointment')return 'C02';
 if(t.startsWith('vet.prescription'))return 'C12';
 if(t.startsWith('agent.campaign.'))return 'F10';
 if(t.startsWith('agent.task.'))return 'F02';
 if(t.contains('pickup'))return 'P03';
 if(t.contains('auction'))return 'A06';
 if(t.contains('proposal'))return 'G03';
 if(t.contains('transfer'))return 'I08';
 return null;
}
class RebuiltNotifications extends StatefulWidget{
 const RebuiltNotifications({super.key});
 @override State<RebuiltNotifications> createState()=>_RebuiltNotificationsState();
}
class _RebuiltNotificationsState extends State<RebuiltNotifications>{
 Future<dynamic>? future;String filter='all';bool busy=false;
 Future<void> reload()async{setState(()=>future=context.app.read('/api/notifications',query:{'pageSize':100}));try{await future;}catch(_){}}
 @override Widget build(BuildContext c){
  future??=c.app.read('/api/notifications',query:{'pageSize':100});
  return Scaffold(body:Column(children:[const AccountHeader(back:true),Expanded(child:FutureBuilder<dynamic>(future:future,builder:(c,s){
   if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
   if(s.hasError)return Center(child:TextButton(onPressed:reload,child:Text(c.tr('إعادة المحاولة','Retry'))));
   final all=rows(s.data),unread=all.where((n)=>n['isRead']!=true).length;
   final list=all.where((n)=>filter=='all'||n['isRead']!=true).toList();
   return RefreshIndicator(onRefresh:reload,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(10),children:[
    SurfacePanel(child:Column(children:[
     SectionLabel(c.tr('الإشعارات','Notifications'),Icons.notifications_outlined,action:Text('${c.tr('غير مقروءة','Unread')}: $unread')),
     Row(children:[ChoiceChip(label:Text(c.tr('الكل','All')),selected:filter=='all',onSelected:(_)=>setState(()=>filter='all')),const SizedBox(width:8),ChoiceChip(label:Text(c.tr('غير المقروءة','Unread')),selected:filter=='unread',onSelected:(_)=>setState(()=>filter='unread'))]),
     OutlinedButton.icon(onPressed:busy||unread==0?null:()async{setState(()=>busy=true);try{await c.app.repo.write('POST','/api/notifications/mark-all-read',{});if(mounted)await reload();}catch(e){if(mounted)message(c,errorMessage(c,e));}finally{if(mounted)setState(()=>busy=false);}},icon:const Icon(Icons.done_all),label:Text(c.tr('تحديد الكل كمقروء','Mark all read'))),
    ])),
    if(list.isEmpty)Padding(padding:const EdgeInsets.all(40),child:Center(child:Text(c.tr('لا توجد إشعارات','No notifications')))),
    for(final n in list)Padding(padding:const EdgeInsets.only(top:6),child:SurfacePanel(padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),child:ListTile(dense:true,contentPadding:EdgeInsets.zero,leading:CircleAvatar(backgroundColor:green.withValues(alpha:.1),child:const Icon(Icons.notifications_none,color:green)),title:Text(str(n['title']),style:Theme.of(c).textTheme.titleMedium),subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(str(n['body'])),Text(dateText(n['createdAt']),style:Theme.of(c).textTheme.bodySmall)]),trailing:n['isRead']==true?null:const Icon(Icons.circle,color:green,size:9),onTap:busy?null:()async{
     setState(()=>busy=true);
     try{if(n['isRead']!=true)await c.app.repo.write('POST','/api/notifications/mark-read',[n['id']]);if(!mounted)return;await reload();
      Json details=obj(n['data']);if(n['dataJson'] is String){try{details=obj(jsonDecode(n['dataJson']));}catch(_){}}
      final route=notificationRoute(str(n['eventType']??details['eventType'])),id=numId(n['entityId']??details['entityId']);
      if(c.mounted&&route!=null&&id>0&&permitted(c,route))c.open(route,id:id);
     }catch(e){if(mounted)message(c,errorMessage(c,e));}finally{if(mounted)setState(()=>busy=false);}
    }))),
   ]));
  }))]));
 }
}
class RebuiltSync extends StatefulWidget{
 const RebuiltSync({super.key});
 @override State<RebuiltSync> createState()=>_RebuiltSyncState();
}
class _RebuiltSyncState extends State<RebuiltSync>{
 Future<List<List<Json>>>? future;bool busy=false;
 Future<List<List<Json>>> load()=>Future.wait([context.app.notes(),context.app.pending()]);
 @override Widget build(BuildContext c){
  future??=load();final app=c.app;
  return Scaffold(body:Column(children:[const AccountHeader(back:true),Expanded(child:FutureBuilder<List<List<Json>>>(future:future,builder:(c,s){
   if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
   if(s.hasError)return Center(child:TextButton(onPressed:()=>setState(()=>future=load()),child:Text(c.tr('إعادة المحاولة','Retry'))));
   final notes=s.data![0],pending=s.data![1];
   Future<void> run(Future<void> Function() action)async{
    if(busy)return;setState(()=>busy=true);try{await action();}catch(e){if(mounted)message(c,errorMessage(c,e));}finally{if(mounted)setState((){busy=false;future=load();});}
   }
   return ListView(padding:const EdgeInsets.all(10),children:[
    SurfacePanel(child:Column(children:[
     SectionLabel(c.tr('العمليات غير المحسومة والمزامنة','Unconfirmed operations & sync'),Icons.sync),
     const SizedBox(height:6),Text(c.tr('المسودات المحلية والتحقق من العمليات المرسلة','Local drafts and verification of submitted operations'),style:Theme.of(c).textTheme.bodySmall),
     const SizedBox(height:12),Row(children:[
      for(final item in [(c.tr('مسودات محلية','Local drafts'),notes.length,Icons.edit_note,green),(c.tr('بانتظار التأكيد','Unconfirmed'),pending.length,Icons.fact_check_outlined,amber)])
       Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:item.$4.withValues(alpha:.09),borderRadius:BorderRadius.circular(12)),child:Column(children:[Icon(item.$3,color:item.$4),const SizedBox(height:4),Text('${item.$2}',style:Theme.of(c).textTheme.headlineSmall),Text(item.$1,textAlign:TextAlign.center,style:Theme.of(c).textTheme.bodySmall)])))),
     ]),
     const SizedBox(height:8),
     OutlinedButton.icon(onPressed:busy?null:()=>run(app.refreshAccess),icon:const Icon(Icons.refresh),label:Text(c.tr('تحديث حالة الاتصال والبيانات','Refresh access and data'))),
    ])),
    const SizedBox(height:10),SurfacePanel(child:Column(children:[SectionLabel(c.tr('المسودات السريرية المحلية','Local clinical drafts'),Icons.description_outlined),for(final n in notes)ListTile(title:Text('#${n['caseId']}'),subtitle:Text(str(n['body'])),trailing:TextButton(onPressed:busy?null:()=>run(()async{final yes=await showDialog<bool>(context:c,builder:(m)=>AlertDialog(title:Text(c.tr('حذف المسودة؟','Delete draft?')),actions:[TextButton(onPressed:()=>Navigator.pop(m,false),child:Text(c.tr('إلغاء','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(m,true),child:Text(c.tr('حذف','Delete')))]));if(yes==true)await app.deleteNote(str(n['requestId']));}),child:Text(c.tr('حذف','Delete')))),if(notes.isNotEmpty&&app.access.doctor)FilledButton(onPressed:busy?null:()=>run(app.syncNotes),child:Text(c.tr('مزامنة المسودات','Sync drafts')))])),
    const SizedBox(height:10),SurfacePanel(child:Column(children:[SectionLabel(c.tr('عمليات بانتظار التأكيد','Unconfirmed operations'),Icons.fact_check_outlined),for(final op in pending)Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[ListTile(title:Text(str(op['title'])),subtitle:Text(dateText(op['createdAt']))),Row(children:[Expanded(child:OutlinedButton(onPressed:busy?null:()=>run(()async{final result=await app.commandStatus(str(op['id']));if(c.mounted)await showDialog<void>(context:c,builder:(m)=>AlertDialog(title:Text(c.tr('نتيجة العملية','Operation result')),content:SelectableText(jsonEncode(result)),actions:[TextButton(onPressed:()=>Navigator.pop(m),child:Text(c.tr('إغلاق','Close')))]));}),child:Text(c.tr('فحص النتيجة','Check result')))),const SizedBox(width:6),Expanded(child:OutlinedButton(onPressed:busy?null:()=>run(()async{await app.retry(op);}),child:Text(c.tr('إعادة نفس العملية','Retry same operation'))))])]),if(pending.isEmpty)Text(c.tr('لا توجد عمليات معلقة','No unconfirmed operations'))])),
   ]);
  }))]));
 }
}

class RebuildPhoto extends StatelessWidget{
 const RebuildPhoto({super.key,required this.url,this.size=64,this.icon=Icons.inventory_2_outlined,this.round=false});
 final String url;final double size;final IconData icon;final bool round;
 @override Widget build(BuildContext c){
  final base=Uri.parse(apiBaseUrl),uri=base.resolve(url);
  final fallback=Container(width:size,height:size,color:const Color(0xffe5f1e8),child:Icon(icon,color:green,size:size*.55));
  return ClipRRect(borderRadius:BorderRadius.circular(round?size/2:10),child:url.isEmpty||uri.scheme!='https'||uri.origin!=base.origin?fallback:Image.network(uri.toString(),width:size,height:size,fit:BoxFit.cover,errorBuilder:(_,__,___)=>fallback));
 }
}
