import 'package:flutter/material.dart';
import '../domain/models.dart';
import '../presentation/shared/scope.dart';
import '../presentation/shared/widgets.dart';
import '../presentation/shared/paged_records.dart';
import '../presentation/shared/forms.dart';

// Review rights are independent from commercial grant capabilities.
// API remains the final authority for warehouse scope and independent reviewer.
bool _has(BuildContext c,String p)=>c.app.access.permissions.contains(p);
typedef ReviewKind=(String kind,String ar,String en,String permission);
List<ReviewKind> reviewKinds(BuildContext c)=>[
 for(final item in const <ReviewKind>[
 ('StockCount','الجرد','Stock count','agent.operations.review'),
 ('CashShift','فروق الصندوق','Cash shift','agent.operations.review'),
 ('TransferException','فروق التحويل','Transfer exception','agent.operations.review'),
 ('PurchaseRequest','المشتريات','Purchase request','documents.create'),
 ('ReturnRequest','المرتجعات','Return request','documents.returns.create'),
 ('AuctionReview','المزادات','Auction','agent.operations.review'),
 ('Proposal','المقترحات','Proposal','agent.proposals.review'),
 ('TransferRequest','طلبات التغذية','Stock request','stock_transfers.create'),
 ])if(_has(c,item.$4)&&(item.$1=='Proposal'||item.$1=='TransferRequest'||_has(c,'agent.operations.review')))item,
];
class ConnectedReviews extends StatefulWidget{
 const ConnectedReviews({super.key});
 @override State<ConnectedReviews> createState()=>_ConnectedReviewsState();
}
class _ConnectedReviewsState extends State<ConnectedReviews>{
 String? kind;
 @override Widget build(BuildContext context){
  final app=context.app,warehouse=app.grant?.warehouse,options=reviewKinds(context);
  if(warehouse==null||options.isEmpty)return const Empty(icon:Icons.lock_outline);
  final selected=options.where((x)=>x.$1==kind).firstOrNull??options.first;
  final supply=selected.$1=='TransferRequest';
  return Column(children:[
   Padding(padding:const EdgeInsets.all(12),child:DropdownButtonFormField<String>(key:ValueKey(selected.$1),initialValue:selected.$1,isExpanded:true,decoration:InputDecoration(labelText:context.tr('نوع المراجعة','Review type')),items:[for(final x in options)DropdownMenuItem(value:x.$1,child:Text(context.tr(x.$2,x.$3)))],onChanged:(v)=>setState(()=>kind=v))),
   Expanded(child:PagedRecords(key:ValueKey('${app.scopeRevision}:${app.revision}:${selected.$1}'),load:(after)=>app.page(supply?'/api/agent/supply/review-queue':'/api/agent/operations/review-queue',afterId:after,query:supply?{'sourceWarehouseId':warehouse}:{'warehouseId':warehouse,'kind':selected.$1}),itemBuilder:(row)=>RecordTile(row,icon:Icons.fact_check_outlined,onTap:()=>_review(context,selected,row)))),
  ]);
 }
 Future<void> _review(BuildContext c,ReviewKind kind,Json row)async{
  final app=c.app,scope=app.scopeRevision;
  final own=numId(row['ownerId'])==app.repo.session?.userId;
  final status=str(row['status']),details=payload(row);
  if(kind.$1=='TransferRequest'&&status=='Approved'&&app.allows(Cap.transfer)){
   if(numId(row['otherWarehouseId'])!=app.grant?.warehouse)return;
   final yes=await showModalBottomSheet<bool>(context:c,useSafeArea:true,isScrollControlled:true,builder:(m)=>FractionallySizedBox(heightFactor:.72,child:Scaffold(appBar:AppBar(title:Text(c.tr('طلب التغذية المعتمد','Approved stock request'))),body:PageBody(children:[RecordDetails(details),FilledButton(onPressed:()=>Navigator.pop(m,true),child:Text(c.tr('تحديد الدفعات والصرف','Select batches & dispatch')))]))));
   if(yes==true&&c.mounted&&scope==app.scopeRevision&&_has(c,kind.$4))await openOperation(c,'dispatchSupply',id:numId(row['id']),seed:row);
   return;
  }
  final id=kind.$1=='AuctionReview'?numId(details['auctionId']??row['relatedId']):numId(row['id']);
  final endpoint=switch(kind.$1){
   'StockCount'=>'/api/agent/commerce/stock-counts/$id/review',
   'CashShift'=>'/api/agent/commerce/shifts/$id/review',
   'TransferException'=>'/api/agent/supply/exceptions/$id/review',
   'PurchaseRequest'=>'/api/agent/procurement/$id/review',
   'ReturnRequest'=>'/api/agent/returns/$id/review',
   'AuctionReview'=>'/api/agent/marketplace/auctions/$id/review',
   'Proposal'=>'/api/agent/marketplace/proposals/$id/review',
   _=>'/api/agent/supply/requests/$id/review',
  };
  final decision=await showModalBottomSheet<Json>(context:c,isScrollControlled:true,useSafeArea:true,builder:(_)=>FractionallySizedBox(heightFactor:.85,child:_ReviewEditor(kind:kind.$1,row:row,readOnly:own||id<=0||status!='Pending')));
  if(decision==null||!c.mounted||scope!=app.scopeRevision||!_has(c,kind.$4))return;
  // The irreversible action is confirmed explicitly; no optimistic status.
  if(!await confirm(c,c.tr('تأكيد إرسال قرار المراجعة؟','Submit this review decision?'))||!c.mounted||scope!=app.scopeRevision)return;
  try{
   final pending=await app.pending();if(!c.mounted||scope!=app.scopeRevision)return;
   if(pending.any((x)=>x['path']==endpoint)){toast(c,c.tr('توجد عملية غير مؤكدة لهذا السجل. راجع المزامنة أولًا.','An unconfirmed operation exists for this record. Check sync first.'));return;}
   await app.execute(endpoint,{'version':row['version'],...decision},title:c.tr('مراجعة إدارية','Administrative review'));if(c.mounted)toast(c,c.tr('تم تسجيل القرار','Decision recorded'));}
  catch(e){if(c.mounted)toast(c,failureText(c,e));}
 }
}
class _ReviewEditor extends StatefulWidget{
 const _ReviewEditor({required this.kind,required this.row,required this.readOnly});final String kind;final Json row;final bool readOnly;
 @override State<_ReviewEditor> createState()=>_ReviewEditorState();
}
class _ReviewEditorState extends State<_ReviewEditor>{
 final notes=TextEditingController(),refund=TextEditingController(text:'0');
 String status='Approved';bool received=false;
 @override void dispose(){notes.dispose();refund.dispose();super.dispose();}
 @override Widget build(BuildContext c){
  final named=['AuctionReview','Proposal'].contains(widget.kind),isReturn=widget.kind=='ReturnRequest',exception=widget.kind=='TransferException';
  final amount=double.tryParse(refund.text);
  return Scaffold(appBar:AppBar(title:Text(c.tr('تفاصيل المراجعة','Review details')),leading:IconButton(onPressed:()=>Navigator.pop(c),icon:const Icon(Icons.close))),body:PageBody(children:[
   Facts(widget.row,fields:['id','status','ownerId','warehouseId']),RecordDetails(payload(widget.row)),
   if(widget.readOnly)Notice(c.tr('هذا السجل غير متاح لاعتمادك.','This record is not available for your approval.')) else...[
    Heading(c.tr('القرار','Decision')),
    Wrap(spacing:8,children:[for(final item in [('Approved',c.tr('موافقة','Approve')),('Rejected',c.tr('رفض','Reject')),if(named)('NeedsChanges',c.tr('طلب تعديل','Request changes'))])ChoiceChip(label:Text(item.$2),selected:status==item.$1,onSelected:(_)=>setState(()=>status=item.$1))]),
    if((isReturn||exception)&&status=='Approved')SwitchListTile(value:received,onChanged:(v)=>setState(()=>received=v),title:Text(isReturn?c.tr('تم التحقق من استلام الأصناف','Items received'):c.tr('تأكيد عودة الكمية للمصدر','Return received at source'))),
    if(isReturn&&status=='Approved')TextField(controller:refund,keyboardType:const TextInputType.numberWithOptions(decimal:true),onChanged:(_)=>setState((){}),decoration:InputDecoration(labelText:c.tr('مبلغ الاسترداد','Refund amount'))),
    const SizedBox(height:12),TextField(controller:notes,onChanged:(_)=>setState((){}),maxLines:3,decoration:InputDecoration(labelText:c.tr('ملاحظات المراجعة','Review notes'))),
    const SizedBox(height:16),FilledButton(onPressed:notes.text.trim().isEmpty||(isReturn&&status=='Approved'&&(amount==null||!amount.isFinite||amount<0))?null:()=>Navigator.pop(c,{
      if(named)'status':status else 'approve':status=='Approved','notes':notes.text.trim(),
      if(isReturn)'itemsReceived':received,if(isReturn)'refundAmount':status=='Approved'?amount:0,
      if(exception)'returnReceived':received,
    }),child:Text(c.tr('إرسال القرار','Submit decision'))),
   ],
  ]));
 }
}
class HeldBatches extends StatelessWidget{
 const HeldBatches({super.key});
 @override Widget build(BuildContext c){
  final app=c.app;
  return PagedRecords(key:ValueKey(app.revision),load:(after)=>app.page('/api/agent/operations/batch-holds',afterId:after,query:app.scoped()),header:[
   FilledButton.icon(onPressed:()=>openOperation(c,'hold'),icon:const Icon(Icons.lock_outline),label:Text(c.tr('عزل دفعة','Quarantine batch'))),
   const SizedBox(height:12),
  ],itemBuilder:(row)=>RecordTile(row,icon:Icons.lock_outline,subtitle:str(payload(row)['reason']),onTap:()=>showModalBottomSheet<void>(context:c,isScrollControlled:true,useSafeArea:true,builder:(m)=>FractionallySizedBox(heightFactor:.72,child:Scaffold(appBar:AppBar(title:Text(c.tr('تفاصيل العزل','Hold details'))),body:PageBody(children:[
   Facts(row,fields:['id','status','relatedId','createdAt']),Facts(payload(row)),
   if(row['status']=='Active'&&numId(row['ownerId'])!=app.repo.session?.userId&&_has(c,'agent.operations.review'))FilledButton(onPressed:()async{
    final reason=TextEditingController();final scope=app.scopeRevision;
    final answer=await showDialog<String>(context:m,builder:(dialog)=>AlertDialog(title:Text(c.tr('سبب إلغاء العزل','Release reason')),content:TextField(controller:reason,maxLines:3),actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:Text(c.tr('إلغاء','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(dialog,reason.text.trim()),child:Text(c.tr('تأكيد','Confirm')))]));
    reason.dispose();if(answer==null||answer.isEmpty||!m.mounted||scope!=app.scopeRevision)return;
    try{final endpoint='/api/agent/operations/batch-holds/${row['id']}/release';final pending=await app.pending();if(!m.mounted||scope!=app.scopeRevision)return;if(pending.any((x)=>x['path']==endpoint)){toast(m,c.tr('راجع العملية المعلقة أولًا.','Check the pending operation first.'));return;}await app.execute(endpoint,{'version':row['version'],'reason':answer},title:c.tr('إلغاء العزل','Release batch'));if(m.mounted)Navigator.pop(m);}
    catch(e){if(m.mounted)toast(m,failureText(m,e));}
   },child:Text(c.tr('إلغاء العزل','Release batch'))),
  ]))))));
 }
}
class CommercialPolicySummary extends StatelessWidget{
 const CommercialPolicySummary({super.key});
 @override Widget build(BuildContext c)=>Resource(load:()=>c.app.read('/api/agent/commercial/checkout-options',query:c.app.scoped()),builder:(data,refresh)=>PageBody(children:[
  Notice(c.tr('الخيارات الفعلية لنطاق البيع الحالي. تغيير سياسة المؤسسة من اختصاص الإدارة المخولة.','Effective checkout options. Policy changes require authorized administration.')),
  const SizedBox(height:12),Facts(obj(data),fields:['cash','cashShiftOpen','bankTransfer','credit','maxDiscountPercent']),
 ]));
}
