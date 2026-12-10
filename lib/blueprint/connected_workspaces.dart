import 'package:flutter/material.dart';
import '../domain/screens.dart';
import '../presentation/features/business.dart';
import '../presentation/shared/scope.dart';
import '../presentation/shared/widgets.dart';
import 'connected_extensions.dart';

// Shared route groups retain real operation widgets and their server contracts.
typedef WorkspaceTab = (String route,String ar,String en);
typedef WorkspaceSpec = (String ar,String en,List<WorkspaceTab> tabs);
const connectedWorkspaces=<String,WorkspaceSpec>{
 'W-inventory':('المخزون','Inventory',[('I01','الأرصدة','Stock'),('I03','الدفعات','Batches'),('I04','الحركات','Movements')]),
 'W-invoices':('الفواتير وعروض الأسعار','Invoices & quotes',[('T06','الفواتير','Invoices'),('T09','عروض الأسعار','Quotes')]),
 'W-returns':('المرتجعات والاستردادات','Returns & refunds',[('B17-live','طلبات المرتجع','Returns'),('B28-live','الاستردادات','Refunds')]),
 'W-transfers':('التغذية والتحويلات','Stock requests & transfers',[('I07','طلبات التغذية','Requests'),('I06','التحويلات','Transfers')]),
 'W-count':('الجرد والفروقات','Stock count & differences',[('I09','جرد جديد','New count'),('I10','السجل والفروقات','Differences')]),
 'W-purchase':('المشتريات والموردون','Purchases & suppliers',[('T13','طلبات الشراء','Requests'),('T11','الفواتير','Invoices'),('T10','الموردون','Suppliers'),('T12','طلب جديد','New request')]),
 'W-cash':('الصناديق والورديات','Cashboxes & shifts',[('N01','الصندوق والوردية','Cashbox & shift'),('N02','الحركات','Movements')]),
 'W-accounts':('الحسابات والتسويات','Accounts & settlements',[('N07','المستحقات','Due'),('N05','كشف الحساب','Statements'),('N06','القيود','Journal')]),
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
   body:SafeArea(top:false,bottom:false,child:TabBarView(children:[for(final t in tabs)switch(t.$1){
    'B17-live'=>const ReturnRequests(),
    'B28-live'=>const RefundClaims(),
    _=>BusinessPage(t.$1),
   }])),
  ));
 }
}
