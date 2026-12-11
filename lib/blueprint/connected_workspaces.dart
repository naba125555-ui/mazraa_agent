import 'package:flutter/material.dart';
import '../domain/screens.dart';
import '../presentation/features/business.dart';
import '../presentation/features/clinical.dart';
import '../presentation/features/field.dart';
import '../presentation/shared/forms.dart';
import 'connected_reviews.dart';
import '../rebuild/records.dart';
import '../rebuild/details.dart';
import '../presentation/shared/scope.dart';
import '../presentation/shared/widgets.dart';
import 'connected_extensions.dart';

// Shared route groups retain real operation widgets and their server contracts.
typedef WorkspaceTab = (String route,String ar,String en);
typedef WorkspaceSpec = (String ar,String en,List<WorkspaceTab> tabs);
const connectedWorkspaces=<String,WorkspaceSpec>{
 'W-inventory':('المخزون','Inventory',[('I01','الأرصدة','Stock'),('I03','الدفعات','Batches'),('I04','الحركات','Movements'),('I05','التنبيهات','Alerts'),('B-holds-live','الدفعات المعزولة','Held batches')]),
 'W-invoices':('الفواتير وعروض الأسعار','Invoices & quotes',[('T06','الفواتير','Invoices'),('T09','عروض الأسعار','Quotes')]),
 'W-returns':('المرتجعات والاستردادات','Returns & refunds',[('B17-live','طلبات المرتجع','Returns'),('B28-live','الاستردادات','Refunds'),('T08','مرتجع بيع','Sales return'),('T14','مرتجع شراء','Purchase return')]),
 'W-transfers':('التغذية والتحويلات','Stock requests & transfers',[('I07','طلبات التغذية','Requests'),('I06','التحويلات','Transfers')]),
 'W-count':('الجرد والفروقات','Stock count & differences',[('I09','جرد جديد','New count'),('I10','السجل والفروقات','Differences')]),
 'W-purchase':('المشتريات والموردون','Purchases & suppliers',[('T13','طلبات الشراء','Requests'),('T11','الفواتير','Invoices'),('T10','الموردون','Suppliers'),('T12','طلب جديد','New request')]),
 'W-cash':('الصناديق والورديات','Cashboxes & shifts',[('N01','الصندوق والوردية','Cashbox & shift'),('N02','الحركات','Movements')]),
 'W-accounts':('الحسابات والتسويات','Accounts & settlements',[('N07','المستحقات','Due'),('N05','كشف الحساب','Statements'),('N06','القيود','Journal')]),
 'W-prescriptions':('الوصفات والصرف','Prescriptions & dispensing',[('C12','الوصفات','Prescriptions'),('C13','الصرف','Dispensing'),('C14','طلبات الوصفات','Orders')]),
 'W-field':('المهام والزيارات','Tasks & visits',[('F01','المهام','Tasks'),('F03','المواعيد','Calendar'),('F05','الزيارات','Visits')]),
 'W-reviews':('المراجعات والسياسات','Reviews & policies',[('B-reviews-live','المراجعات','Reviews'),('B-policy-live','السياسة التجارية','Commercial policy')]),
 'W-pickup':('نقاط الاستلام والطلبات','Pickup points & orders',[('P02','الطلبات','Orders'),('P01','النقاط','Points')]),
};
bool _allowed(BuildContext c,String route)=>connectedExtraRoutes.contains(route)?canOpenExtra(c,route):c.app.canOpen(screen(route));
bool canOpenWorkspace(BuildContext c,String id)=>connectedWorkspaces[id]?.$3.any((t)=>_allowed(c,t.$1))??false;
class ConnectedWorkspace extends StatelessWidget {
 const ConnectedWorkspace(this.id,{super.key});final String id;
 @override Widget build(BuildContext context){
  final spec=connectedWorkspaces[id]!;
  final tabs=spec.$3.where((t)=>_allowed(context,t.$1)).toList();
  final title=context.tr(spec.$1,spec.$2);
  if(tabs.isEmpty)return Scaffold(appBar:AppBar(title:Text(title)),body:const Empty(icon:Icons.lock_outline));
  return DefaultTabController(key:ValueKey(tabs.map((t)=>t.$1).join(',')),length:tabs.length,child:Scaffold(
   appBar:AppBar(title:Text(title),bottom:tabs.length<2?null:TabBar(isScrollable:true,tabAlignment:TabAlignment.start,tabs:[for(final t in tabs)Tab(text:context.tr(t.$2,t.$3))])),
   body:SafeArea(top:false,bottom:false,child:TabBarView(children:[for(final t in tabs)if(RebuiltWorkflowPage.supports(t.$1,null))RebuiltWorkflowBody(t.$1) else if(RebuiltRecords.supports(t.$1))RebuiltRecords(t.$1) else switch(t.$1){
    'B17-live'=>const ReturnRequests(),
    'B28-live'=>const RefundClaims(),
    'B-holds-live'=>const HeldBatches(),
    'B-reviews-live'=>const ConnectedReviews(),
    'B-policy-live'=>const CommercialPolicySummary(),
    'I09'=>const _OperationLauncher('stockCount','جرد جديد','New count'),
    'T12'=>const _OperationLauncher('procurement','طلب شراء جديد','New purchase request'),
    _=>t.$1.startsWith('C')?ClinicalPage(t.$1):t.$1.startsWith('F')?FieldPage(t.$1):BusinessPage(t.$1),
   }])),
  ));
 }
}

class _OperationLauncher extends StatelessWidget{
 const _OperationLauncher(this.operation,this.ar,this.en);final String operation,ar,en;
 @override Widget build(BuildContext context)=>PageBody(children:[
  Card(child:ListTile(leading:const Icon(Icons.playlist_add_check_outlined),title:Text(context.tr(ar,en)),subtitle:Text(context.tr('أدخل البيانات ثم راجعها قبل الإرسال','Enter details and review before submitting')))),
  const SizedBox(height:12),FilledButton.icon(onPressed:()=>openOperation(context,operation),icon:const Icon(Icons.add),label:Text(context.tr(ar,en))),
 ]);
}
