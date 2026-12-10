import 'package:flutter/material.dart';
import '../domain/models.dart';
import '../presentation/navigation.dart';
import '../presentation/shared/scope.dart';
import '../presentation/shared/widgets.dart';
import '../presentation/shared/paged_records.dart';
import 'connected_reviews.dart';

const connectedExtraRoutes={'B20-live','B17-live','B28-live','B-holds-live','B-reviews-live','B-policy-live'};
bool canOpenExtra(BuildContext c,String route)=>switch(route){
 'B20-live'=>c.app.allows(Cap.sell)||c.app.allows(Cap.cash),
 'B17-live'=>c.app.allows(Cap.inventory),
 'B28-live'=>c.app.allows(Cap.cash),
 'B-holds-live'=>c.app.allows(Cap.inventory),
 'B-reviews-live'=>c.app.grant!=null&&reviewKinds(c).isNotEmpty,
 'B-policy-live'=>c.app.allows(Cap.sell),
 _=>false,
};
class ConnectedExtraPage extends StatelessWidget{
 const ConnectedExtraPage(this.route,{super.key});final String route;
 @override Widget build(BuildContext context){
  final title=switch(route){
   'B20-live'=>context.tr('دليل العملاء','Customer directory'),
   'B17-live'=>context.tr('طلبات المرتجعات','Return requests'),
   'B-holds-live'=>context.tr('الدفعات المعزولة','Held batches'),
   'B-reviews-live'=>context.tr('المراجعات','Reviews'),
   'B-policy-live'=>context.tr('السياسة التجارية','Commercial policy'),
   _=>context.tr('مطالبات رد الأموال','Refund claims'),
  };
  return Scaffold(appBar:AppBar(title:Text(title)),body:!canOpenExtra(context,route)?Empty(icon:Icons.lock_outline,text:context.tr('لا توجد صلاحية في النطاق الحالي','No permission in current scope')):switch(route){
   'B20-live'=>const CustomerDirectory(),
   'B17-live'=>const ReturnRequests(),
   'B-holds-live'=>const HeldBatches(),
   'B-reviews-live'=>const ConnectedReviews(),
   'B-policy-live'=>const CommercialPolicySummary(),
   _=>const RefundClaims(),
  });
 }
}
class CustomerDirectory extends StatefulWidget{
 const CustomerDirectory({super.key});
 @override State<CustomerDirectory> createState()=>_CustomerDirectoryState();
}
class _CustomerDirectoryState extends State<CustomerDirectory>{
 final controller=TextEditingController();String search='';
 @override void dispose(){controller.dispose();super.dispose();}
 @override Widget build(BuildContext context){
  final app=context.app;
  return PagedRecords(key:ValueKey('${app.scopeRevision}:$search'),loadPage:(after)=>app.cursorPage('/api/agent/directory/customers',afterId:after,query:app.scoped({'search':search,if(!app.allows(Cap.sell))'purpose':'statement'})),
   header:[TextField(controller:controller,textInputAction:TextInputAction.search,onSubmitted:(s)=>setState(()=>search=s.trim()),decoration:InputDecoration(hintText:context.tr('اسم العميل أو وسيلة الاتصال الدقيقة','Name or exact contact'),suffixIcon:IconButton(icon:const Icon(Icons.search),onPressed:()=>setState(()=>search=controller.text.trim())))),const SizedBox(height:12)],
   itemBuilder:(row)=>RecordTile(row,icon:Icons.person_outline,onTap:()=>showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(c)=>SafeArea(child:Padding(padding:const EdgeInsets.all(18),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Text(titleOf(row),style:Theme.of(c).textTheme.titleLarge),Fact('id',row['id']),
    Text(context.tr('يعرض السيرفر الاسم والمعرف فقط في هذا الدليل.','This directory exposes name and ID only.')),
    if(app.allows(Cap.cash))FilledButton(onPressed:(){Navigator.pop(c);context.open('N05',seed:{'party':row,'supplier':false});},child:Text(context.tr('كشف الحساب','Statement'))),
   ]))))));
 }
}
class ReturnRequests extends StatelessWidget{
 const ReturnRequests({super.key});
 @override Widget build(BuildContext context){
  final app=context.app;
  return PagedRecords(key:ValueKey(app.revision),load:(after)=>app.page('/api/agent/returns',afterId:after,query:app.scoped()),header:[
   Wrap(spacing:8,runSpacing:8,children:[
    ActionChip(label:Text(context.tr('مرتجع مبيعات','Sales return')),onPressed:()=>context.open('T08')),
    ActionChip(label:Text(context.tr('مرتجع مشتريات','Purchase return')),onPressed:()=>context.open('T14')),
   ]),const SizedBox(height:12),
  ],itemBuilder:(row)=>RecordTile(row,icon:Icons.assignment_return_outlined,onTap:()=>showModalBottomSheet<void>(context:context,showDragHandle:true,isScrollControlled:true,builder:(c)=>SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.all(18),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Text(context.tr('طلب المرتجع','Return request'),style:Theme.of(c).textTheme.titleLarge),Facts(row,fields:['id','status','version']),
   Facts(payload(row)),
   if(numId(payload(row)['returnDocumentId'])>0)FilledButton(onPressed:(){Navigator.pop(c);context.open('T07',id:numId(payload(row)['returnDocumentId']));},child:Text(context.tr('المستند المرحل','Posted document'))),
  ]))))));
 }
}
class RefundClaims extends StatelessWidget{
 const RefundClaims({super.key});
 @override Widget build(BuildContext context){
  final app=context.app;
  return PagedRecords(key:ValueKey(app.revision),load:(after)=>app.page('/api/agent/finance/refunds',afterId:after,query:app.scoped()),header:[
   Notice(context.tr('ينشئ العميل المطالبة. يدفعها وكيل مخول فقط بعد التحقق من رصيد الصندوق والرمز إن كان الرد نقديًا.','The customer creates the claim; an authorized agent pays it subject to cashbox and code validation.')),const SizedBox(height:12),
  ],itemBuilder:(row)=>RecordTile(row,icon:Icons.payments_outlined,subtitle:'${row["amount"]??"—"} ${row["currency"]??""}',onTap:()=>Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>RefundClaimPage(row:row)))));
 }
}
class RefundClaimPage extends StatefulWidget{
 const RefundClaimPage({super.key,required this.row});final Json row;
 @override State<RefundClaimPage> createState()=>_RefundClaimPageState();
}
class _RefundClaimPageState extends State<RefundClaimPage>{
 final code=TextEditingController(),notes=TextEditingController();
 bool busy=false,closed=false,confirming=false;
 String? message;
 @override void dispose(){code.dispose();notes.dispose();super.dispose();}
 Future<void> pay(bool approve)async{
  if(busy||closed||confirming||!canOpenExtra(context,'B28-live'))return;
  confirming=true;
  try{await _pay(approve);}finally{confirming=false;}
 }
 Future<void> _pay(bool approve)async{
  final app=context.app,row=widget.row;
  final id=numId(row['id']),version=numId(row['version']);
  if(id<=0||version<=0||app.grantId==null)return;
  final path='/api/agent/finance/refunds/$id/pay';
  if((await app.pending()).any((r)=>r['path']==path)){
   if(mounted)setState(()=>message=context.tr('توجد محاولة غير محسومة، راجع المزامنة قبل أي إجراء.','An unresolved attempt exists; check sync first.'));
   return;
  }
  if(!mounted)return;
  final cash=str(row['method']).toLowerCase()=='cash';
  if(approve&&cash&&code.text.trim().isEmpty){setState(()=>message=context.tr('أدخل رمز الرد النقدي الصادر للعميل.','Enter the customer-issued cash refund code.'));return;}
  if(!await confirm(context,approve?context.tr('اعتماد رد مبلغ ${row["amount"]} ${row["currency"]}؟','Approve refund of ${row["amount"]} ${row["currency"]}?'):context.tr('رفض هذه المطالبة؟','Reject this claim?'))||!mounted)return;
  setState(()=>busy=true);
  try{
   final data=obj(await app.execute(path,app.scoped({'version':version,'approve':approve,'code':approve&&cash?code.text.trim():null,'notes':notes.text.trim()}),title:context.tr('رد أموال','Refund')));
   if(!mounted)return;
   setState((){closed=true;message=approve&&data['accepted']==true?context.tr('أكد السيرفر تنفيذ الرد.','Server confirmed refund.'):approve?context.tr('لم يؤكد السيرفر تنفيذ الرد. حدّث المطالبة قبل المحاولة.','Refund not confirmed. Refresh the claim before retrying.'):context.tr('تم إرسال قرار الرفض. حدّث القائمة للتحقق من الحالة.','Rejection submitted. Refresh the list to verify status.');});
  }catch(e){if(mounted)setState((){message=failureText(context,e);if(e is Failure&&e.uncertain)closed=true;});}
  finally{code.clear();if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext context){
  final r=widget.row;
  final cash=str(r['method']).toLowerCase()=='cash';
  return Scaffold(appBar:AppBar(title:Text(context.tr('مطالبة الرد','Refund claim'))),body:PageBody(children:[
   Facts(r,fields:['id','status','returnDocumentId','amount','currency','method','expiresAt']),
   if(message!=null)Notice(message!),
   if(!closed&&str(r['status']).toLowerCase()=='pending'&&canOpenExtra(context,'B28-live'))...[
    if(cash)TextField(controller:code,enabled:!busy,obscureText:true,enableSuggestions:false,autocorrect:false,decoration:InputDecoration(labelText:context.tr('رمز الرد النقدي','Cash refund code'))),
    const SizedBox(height:12),TextField(controller:notes,enabled:!busy,decoration:InputDecoration(labelText:context.tr('الملاحظات','Notes'))),
    const SizedBox(height:12),FilledButton(onPressed:busy?null:()=>pay(true),child:Text(context.tr('اعتماد الرد','Approve refund'))),
    OutlinedButton(onPressed:busy?null:()=>pay(false),child:Text(context.tr('رفض المطالبة','Reject claim'))),
   ],
   TextButton(onPressed:()=>context.open('H09'),child:Text(context.tr('المزامنة والطلبات غير المحسومة','Sync and unresolved requests'))),
  ]));
 }
}
