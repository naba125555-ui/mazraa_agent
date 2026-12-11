import 'dart:async';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../application/agent_app.dart';
import '../domain/models.dart';
import '../domain/screens.dart';
import '../presentation/navigation.dart';
import '../presentation/shared/scope.dart';
import '../presentation/shared/forms.dart' show openOperation;
import 'workspace.dart';

class RecordSource{
 const RecordSource(this.path,this.target,this.icon,{this.scope=true,this.size=50,this.query=const {},this.collection,this.cursor='afterId',this.statuses=const [],this.directory=false});
 final String path,target,cursor;final IconData icon;final bool scope,directory;final int size;final Json query;final String? collection;final List<String> statuses;
}
const sources=<String,RecordSource>{
 'I01':RecordSource('/api/agent/commerce/inventory','I02',Icons.inventory_2_outlined,size:100),
 'I03':RecordSource('/api/agent/commerce/inventory','I03',Icons.layers_outlined,size:100),
 'I04':RecordSource('/api/agent/commerce/inventory','I04',Icons.swap_horiz,size:100),
 'I06':RecordSource('/api/agent/commerce/transfers','I08',Icons.swap_horiz,statuses:['Active','Completed']),
 'I07':RecordSource('/api/agent/supply/requests','',Icons.local_shipping_outlined,statuses:['Pending','Approved','Completed','Rejected']),
 'T06':RecordSource('/api/agent/commerce/documents','T07',Icons.receipt_long_outlined,query:{'type':'SalesInvoice'}),
 'T11':RecordSource('/api/agent/commerce/documents','T07',Icons.receipt_long_outlined,query:{'type':'PurchaseInvoice'}),
 'T08':RecordSource('/api/agent/commerce/documents','T08',Icons.assignment_return_outlined,query:{'type':'SalesInvoice'}),
 'T14':RecordSource('/api/agent/commerce/documents','T14',Icons.assignment_return_outlined,query:{'type':'PurchaseInvoice'}),
 'T09':RecordSource('/api/agent/commercial/quotes','',Icons.request_quote_outlined,statuses:['Pending','Completed','Cancelled']),
 'T10':RecordSource('/api/agent/directory/suppliers','',Icons.people_outline,directory:true),
 'T13':RecordSource('/api/agent/procurement','T13',Icons.shopping_cart_outlined,statuses:['Pending','Approved','Completed','Rejected']),
 'N02':RecordSource('/api/agent/operations/cashbox','',Icons.payments_outlined,collection:'transactions',cursor:'afterTransactionId',size:100),
 'N06':RecordSource('/api/agent/finance/journals','',Icons.menu_book_outlined),
 'N07':RecordSource('/api/agent/finance/settlements','N07',Icons.account_balance_outlined),
 'P01':RecordSource('/api/agent/pickup/points','P02',Icons.location_on_outlined),
 'P02':RecordSource('/api/agent/pickup/requests','P03',Icons.local_shipping_outlined,statuses:['Pending','Active','Completed','NeedsChanges']),
 'G01':RecordSource('/api/agent/marketplace/proposals','G03',Icons.lightbulb_outline,statuses:['Pending','Approved','Rejected','NeedsChanges']),
 'A01':RecordSource('/api/agent/marketplace/auctions','A05',Icons.gavel_outlined,collection:'auctions',statuses:['Draft','Scheduled','Active','Ended','Cancelled']),
 'C01':RecordSource('/api/vet/cases','C02',Icons.medical_services_outlined,scope:false,statuses:['Assigned','Active','Closed']),
 'C12':RecordSource('/api/vet/prescriptions','C12',Icons.medication_outlined,scope:false),
 'C13':RecordSource('/api/vet/prescriptions','C13',Icons.medication_outlined,scope:false),
 'C14':RecordSource('/api/vet/prescription-orders','',Icons.receipt_long_outlined),
 'F01':RecordSource('/api/agent/field/tasks','F02',Icons.assignment_outlined,scope:false,statuses:['Assigned','Accepted','InProgress','Completed']),
 'F09':RecordSource('/api/agent/field/campaigns','F10',Icons.vaccines_outlined,scope:false,statuses:['Pending','Active','Completed']),
 'F05':RecordSource('/api/agent/field/visits','F05',Icons.location_on_outlined,scope:false,statuses:['Scheduled','Started']),
 'B20-live':RecordSource('/api/agent/directory/customers','',Icons.person_outline,directory:true),
 'B17-live':RecordSource('/api/agent/returns','',Icons.assignment_return_outlined,statuses:['Pending','Approved','Rejected','Completed']),
};
String statusText(BuildContext c,String s)=>switch(s){
 'Assigned'=>c.tr('مسندة','Assigned'),'Active'=>c.tr('نشط','Active'),'Closed'=>c.tr('مغلق','Closed'),'Pending'=>c.tr('بانتظار المراجعة','Pending'),'Approved'=>c.tr('معتمد','Approved'),'Completed'=>c.tr('مكتمل','Completed'),'Rejected'=>c.tr('مرفوض','Rejected'),'NeedsChanges'=>c.tr('يحتاج تعديلًا','Needs changes'),'Cancelled'=>c.tr('ملغى','Cancelled'),'Draft'=>c.tr('مسودة','Draft'),'Scheduled'=>c.tr('مجدول','Scheduled'),'Ended'=>c.tr('منتهٍ','Ended'),'Accepted'=>c.tr('مقبول','Accepted'),'InProgress'=>c.tr('قيد التنفيذ','In progress'),'Started'=>c.tr('بدأت','Started'),_=>s,
};
String rowStatus(Json row)=>str(row['status']??obj(row['auction'])['status']);
String recordLabel(BuildContext c,String key)=>switch(key){
 'id'=>c.tr('الرقم','ID'),'status'=>c.tr('الحالة','Status'),'reason'=>c.tr('السبب','Reason'),'description'=>c.tr('الوصف','Description'),'notes'=>c.tr('الملاحظات','Notes'),'reviewNotes'=>c.tr('ملاحظات المراجعة','Review notes'),'warehouseId'=>c.tr('المخزن المصدر','Source warehouse'),'otherWarehouseId'=>c.tr('المخزن الآخر','Other warehouse'),'productVariantId'=>c.tr('عنصر المنتج','Product variant'),'quantity'=>c.tr('الكمية','Quantity'),'batchNumber'=>c.tr('رقم الدفعة','Batch number'),'expiryDate'=>c.tr('تاريخ الصلاحية','Expiry date'),'createdAt'=>c.tr('تاريخ الإنشاء','Created at'),'updatedAt'=>c.tr('آخر تحديث','Updated at'),'documentNumber'=>c.tr('رقم الفاتورة','Invoice no.'),'customerName'=>c.tr('العميل','Customer'),'totalAmount'||'total'=>c.tr('الإجمالي','Total'),'paidAmount'=>c.tr('المدفوع','Paid'),'remainingAmount'=>c.tr('المتبقي','Remaining'),'currency'=>c.tr('العملة','Currency'),'unitPrice'=>c.tr('سعر الوحدة','Unit price'),'discount'=>c.tr('الخصم','Discount'),'tax'=>c.tr('الضريبة','Tax'),'availableQuantity'=>c.tr('المتاح','Available'),'quantityOnHand'=>c.tr('الرصيد','On hand'),'reservedQuantity'=>c.tr('المحجوز','Reserved'),'amount'=>c.tr('المبلغ','Amount'),'direction'=>c.tr('الاتجاه','Direction'),'referenceId'=>c.tr('المرجع','Reference'),'transactionType'=>c.tr('نوع الحركة','Transaction type'),'scheduledAt'||'scheduledDate'=>c.tr('الموعد','Scheduled'),'supplierId'=>c.tr('المورد','Supplier'),'expiresAt'=>c.tr('صالح حتى','Expires'),'address'=>c.tr('العنوان','Address'),'deadline'=>c.tr('مهلة الاستلام','Deadline'),'transferId'=>c.tr('التحويل','Transfer'),'originalDocumentId'=>c.tr('الفاتورة الأصلية','Original document'),'returnDocumentId'=>c.tr('فاتورة المرتجع','Return document'),_=>key,
};
class ValueRows extends StatelessWidget{
 const ValueRows(this.row,{super.key,required this.fields});final Json row;final List<String> fields;
 @override Widget build(BuildContext c)=>Column(children:[for(final key in fields)if(row[key]!=null&&row[key] is! Map&&row[key] is! List)Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(children:[Expanded(child:Text(recordLabel(c,key),style:Theme.of(c).textTheme.bodySmall)),Expanded(child:Text(key=='status'?statusText(c,str(row[key])):key.endsWith('At')||key.endsWith('Date')?dateText(row[key]):row[key] is num?number(row[key] as num):str(row[key]),textAlign:TextAlign.end,style:Theme.of(c).textTheme.bodyMedium))]))]);
}
class RecordState extends StatelessWidget{
 const RecordState(this.state,{super.key});final String state;
 @override Widget build(BuildContext c){
  final color=['Rejected','Cancelled'].contains(state)?Theme.of(c).colorScheme.error:['Pending','NeedsChanges','Assigned'].contains(state)?amber:green;
  return Container(padding:const EdgeInsets.symmetric(vertical:4,horizontal:7),decoration:BoxDecoration(color:color.withValues(alpha:.12),borderRadius:BorderRadius.circular(7)),child:Text(statusText(c,state),maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:Theme.of(c).brightness==Brightness.dark?Theme.of(c).colorScheme.onSurface:color,fontSize:11,fontWeight:FontWeight.w600)));
 }
}
class RebuiltRecordPage extends StatelessWidget{
 const RebuiltRecordPage(this.route,{super.key,this.id});final String route;final int? id;
 static bool supports(String route,int? id)=>RebuiltRecords.supports(route)&&(id==null||route=='P02')||id!=null&&const {'I02','T07','C03'}.contains(route);
 @override Widget build(BuildContext c){
  final title=route=='B20-live'?c.tr('دليل العملاء','Customer directory'):route=='B17-live'?c.tr('طلبات المرتجعات','Return requests'):c.tr(screen(route).ar,screen(route).en);
  return Scaffold(appBar:AppBar(title:Text(title)),body:!permitted(c,route)?Center(child:Text(c.tr('لا توجد صلاحية','Permission unavailable'))):id!=null&&const {'I02','T07','C03'}.contains(route)?RebuiltDetail(route,id!):RebuiltRecords(route,pointId:route=='P02'?id:null));
 }
}
class RebuiltRecords extends StatefulWidget{
 const RebuiltRecords(this.route,{super.key,this.pointId});final String route;final int? pointId;
 static bool supports(String route)=>sources.containsKey(route);
 @override State<RebuiltRecords> createState()=>_RecordsState();
}
class _RecordsState extends State<RebuiltRecords>{
 final all=<Json>[];final scroll=ScrollController(),query=TextEditingController();Timer? debounce;int? next=0,revision,scope;int generation=0;String term='',filter='';String visitAction='start';bool busy=false;Object? error;
 RecordSource get spec=>sources[widget.route]!;
 @override void initState(){super.initState();scroll.addListener(()=>{if(scroll.hasClients&&scroll.position.extentAfter<260&&next!=null&&!busy&&error==null)load()});}
 @override void didChangeDependencies(){super.didChangeDependencies();final a=context.app;if(revision!=a.revision||scope!=a.scopeRevision){revision=a.revision;scope=a.scopeRevision;reset();}}
 @override void dispose(){debounce?.cancel();query.dispose();scroll.dispose();super.dispose();}
 void reset(){generation++;all.clear();next=0;busy=false;error=null;WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)load();});}
 Future<void> load()async{
  if(busy||next==null)return;final a=context.app,g=generation,after=next!;
  setState(()=>{busy=true,error=null});
  try{
   final params=<String,dynamic>{...spec.query,if(widget.route=='F05')'action':visitAction,if(spec.scope)'delegationId':a.grantId,spec.cursor:after,if(widget.pointId!=null)'pointId':widget.pointId,if(spec.directory&&term.isNotEmpty)'search':term,if(widget.route=='B20-live'&&!a.allows(Cap.sell))'purpose':'statement'};
   final raw=await a.read(spec.path,query:params),map=obj(raw);
   var page=spec.collection==null?rows(raw):maps(map[spec.collection]);
   if(widget.route=='N06')page=[for(final x in page){...x,'id':x['journalEntryId']}];
   if(!mounted||g!=generation||scope!=a.scopeRevision)return;
   final supplied=map.containsKey('hasMore')||map.containsKey('nextAfterId');
   final last=page.fold<int>(after,(v,row)=>numId(row['id'])>v?numId(row['id']):v);
   final int? cursor=supplied?(map['hasMore']==true&&numId(map['nextAfterId'])>after?numId(map['nextAfterId']):null):(page.length>=spec.size&&last>after?last:null);
   setState((){final ids=all.map((v)=>numId(v['id'])).toSet();all.addAll(page.where((row)=>numId(row['id'])>0&&ids.add(numId(row['id']))));next=cursor;busy=false;});
  }catch(e){if(mounted&&g==generation)setState(()=>{error=e,busy=false});}
 }
 void open(Json row){
  final c=context,id=numId(row['id']);
  if(widget.route=='C14'){openOperation(c,'releasePrescription',id:numId(payload(row)['orderId']),seed:row);return;}
  if(spec.target.isNotEmpty&&id>0){c.open(widget.route=='F05'&&visitAction=='resume'?'F06':spec.target,id:id,seed:row);return;}
  showModalBottomSheet<void>(context:c,useSafeArea:true,isScrollControlled:true,builder:(m)=>FractionallySizedBox(heightFactor:.78,child:ListView(padding:const EdgeInsets.all(14),children:[
   SectionLabel(titleOf(row),spec.icon),if(rowStatus(row).isNotEmpty)Align(alignment:AlignmentDirectional.centerStart,child:RecordState(rowStatus(row))),const SizedBox(height:10),
   SurfacePanel(child:ValueRows(row,fields:const ['id','createdAt','updatedAt','warehouseId','otherWarehouseId','amount','direction','transactionType','referenceId','address'])),
   const SizedBox(height:8),
   SurfacePanel(child:ValueRows(payload(row),fields:const ['reason','reviewNotes','notes','customerName','total','currency','expiresAt','transferId','originalDocumentId','returnDocumentId','supplierId'])),
   for(final line in maps(payload(row)['lines']))Padding(padding:const EdgeInsets.only(top:8),child:SurfacePanel(child:ValueRows(line,fields:const ['productVariantId','batchNumber','quantity','unitPrice','total']))),
   if(widget.route=='I07'&&numId(payload(row)['transferId'])>0)FilledButton(onPressed:(){Navigator.pop(m);c.open('I08',id:numId(payload(row)['transferId']));},child:Text(c.tr('عرض التحويل','View transfer'))),
   if(widget.route=='B17-live'&&numId(payload(row)['returnDocumentId'])>0)FilledButton(onPressed:(){Navigator.pop(m);c.open('T07',id:numId(payload(row)['returnDocumentId']));},child:Text(c.tr('عرض فاتورة المرتجع','View return invoice'))),
   if(widget.route=='B20-live'&&c.app.allows(Cap.cash))FilledButton(onPressed:(){Navigator.pop(m);c.open('N05',seed:{'party':row,'supplier':false});},child:Text(c.tr('كشف الحساب','Statement'))),
   if(widget.route=='T09')...[
    OutlinedButton.icon(onPressed:()=>SharePlus.instance.share(ShareParams(text:'${c.tr('عرض سعر','Quotation')} #$id\n${payload(row)['customerName']??''}\n${payload(row)['total']} ${payload(row)['currency']}')),icon:const Icon(Icons.share_outlined),label:Text(c.tr('مشاركة العرض','Share quotation'))),
    if(c.app.allows(Cap.sell|Cap.cash)&&row['status']=='Pending'&&(DateTime.tryParse(str(payload(row)['expiresAt']))?.isAfter(DateTime.now().toUtc())??false))FilledButton(onPressed:(){Navigator.pop(m);c.open('T05',id:id,seed:{'existingQuote':row});},child:Text(c.tr('بيع هذا العرض','Sell quotation'))),
   ],
   if(widget.route=='N06')...[
    for(final line in maps(row['lines']))Padding(padding:const EdgeInsets.only(top:8),child:SurfacePanel(child:ValueRows(line,fields:line.keys.where((k)=>!k.toLowerCase().contains('token')).toList()))),
   ],
  ])));
 }
 Widget actions(BuildContext c){
  final a=<Widget>[];
  switch(widget.route){
   case 'I07':a.addAll([FilledButton.icon(onPressed:()=>openOperation(c,'supply'),icon:const Icon(Icons.add),label:Text(c.tr('طلب تغذية','Stock request'))),OutlinedButton.icon(onPressed:()=>openOperation(c,'transfer'),icon:const Icon(Icons.swap_horiz),label:Text(c.tr('تحويل مباشر','Direct transfer')))]);break;
   case 'A01':a.add(FilledButton.icon(onPressed:()=>c.open('A02'),icon:const Icon(Icons.add),label:Text(c.tr('إنشاء مزاد','Create auction'))));break;
   case 'G01':a.add(FilledButton.icon(onPressed:()=>c.open('G02'),icon:const Icon(Icons.add),label:Text(c.tr('اقتراح جديد','New proposal'))));break;
   case 'T09':a.add(FilledButton.icon(onPressed:()=>openOperation(c,'quote'),icon:const Icon(Icons.add),label:Text(c.tr('عرض سعر جديد','New quotation'))));break;
   case 'T06':if(c.app.allows(Cap.sell))a.add(FilledButton.icon(onPressed:()=>c.open('T02'),icon:const Icon(Icons.point_of_sale),label:Text(c.tr('بيع جديد','New sale'))));break;
   case 'T13':if(c.app.allows(Cap.purchase))a.add(FilledButton.icon(onPressed:()=>c.open('T12'),icon:const Icon(Icons.add),label:Text(c.tr('طلب شراء','Purchase request'))));break;
   case 'B17-live':a.addAll([OutlinedButton(onPressed:()=>c.open('T08'),child:Text(c.tr('مرتجع بيع','Sales return'))),OutlinedButton(onPressed:()=>c.open('T14'),child:Text(c.tr('مرتجع شراء','Purchase return')))]);break;
   case 'C01':a.add(OutlinedButton(onPressed:()=>c.open('W-prescriptions'),child:Text(c.tr('الوصفات والصرف','Prescriptions & dispensing'))));break;
   case 'F01':a.addAll([OutlinedButton(onPressed:()=>c.open('F03'),child:Text(c.tr('التقويم','Calendar'))),OutlinedButton(onPressed:()=>c.open('F09'),child:Text(c.tr('الحملات','Campaigns')))]);break;
  }
  return a.isEmpty?const SizedBox.shrink():Padding(padding:const EdgeInsets.only(bottom:8),child:Wrap(spacing:6,runSpacing:6,children:a));
 }
 @override Widget build(BuildContext c){
  final visible=all.where((x)=>(!['T08','T14'].contains(widget.route)||x['isPosted']==true)&&(filter.isEmpty||rowStatus(x)==filter)&&(spec.directory||term.isEmpty||'${titleOf(x)} ${x['id']} ${payload(x)['customerName']??''}'.toLowerCase().contains(term.toLowerCase()))).toList();
  return Column(children:[
   Padding(padding:const EdgeInsets.fromLTRB(10,8,10,0),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    actions(c),
    if(widget.route=='F05')Padding(padding:const EdgeInsets.only(bottom:8),child:SegmentedButton<String>(segments:[ButtonSegment(value:'start',label:Text(c.tr('بدء زيارة','Start'))),ButtonSegment(value:'resume',label:Text(c.tr('استكمال زيارة','Resume')))],selected:{visitAction},onSelectionChanged:(v)=>setState((){visitAction=v.single;filter='';reset();}))),
    TextField(controller:query,decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:spec.directory?c.tr('بحث في الدليل','Search directory'):c.tr('بحث في السجلات المحمّلة','Search loaded records'),suffixIcon:IconButton(onPressed:()=>setState((){query.clear();term='';if(spec.directory)reset();}),icon:const Icon(Icons.close))),onChanged:(v){debounce?.cancel();debounce=Timer(const Duration(milliseconds:250),(){if(mounted)setState((){term=v.trim();if(spec.directory)reset();});});}),
    if(spec.statuses.isNotEmpty)SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[for(final s in ['',...spec.statuses])Padding(padding:const EdgeInsetsDirectional.only(end:6),child:ChoiceChip(label:Text(s.isEmpty?c.tr('الكل','All'):statusText(c,s)),selected:filter==s,onSelected:(_)=>setState(()=>filter=s)))])),
   ])),
   Expanded(child:RefreshIndicator(onRefresh:()async{setState(reset);},child:ListView.builder(controller:scroll,physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(10),itemCount:visible.length+1,itemBuilder:(c,i){
    if(i==visible.length)return Padding(padding:const EdgeInsets.all(12),child:busy?const Center(child:CircularProgressIndicator()):error!=null?Center(child:TextButton(onPressed:load,child:Text(errorMessage(c,error)))):next!=null?Center(child:TextButton(onPressed:load,child:Text(c.tr('تحميل المزيد من السجلات','Load more records')))):visible.isEmpty?Center(child:Text(c.tr('لا توجد سجلات مطابقة','No matching records'))):const SizedBox.shrink());
    final row=visible[i];
    return Padding(padding:const EdgeInsets.only(bottom:8),child:RecordCard(route:widget.route,row:row,icon:spec.icon,onTap:()=>open(row)));
   }))),
  ]);
 }
}
class RecordCard extends StatelessWidget{
 const RecordCard({super.key,required this.route,required this.row,required this.icon,required this.onTap});
 final String route;final Json row;final IconData icon;final VoidCallback onTap;
 @override Widget build(BuildContext c){
  final d=payload(row),state=rowStatus(row);
  final isStock=route.startsWith('I0')&&['I01','I03','I04'].contains(route);
  final amount=row['totalAmount']??d['total']??row['remainingAmount']??row['amount'];
  Widget tile(Json variant){
   final name=variant.isEmpty?(route=='C01'&&state=='Assigned'?c.tr('إحالة جديدة','New referral'):titleOf(row)):titleOf(variant);
   final image=str(variant['variantImageUrl']??variant['imageUrl']??variant['productImageUrl']);
   return Material(color:Theme.of(c).colorScheme.surface,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12),side:BorderSide(color:Theme.of(c).colorScheme.outline)),child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(12),child:Padding(padding:const EdgeInsets.all(11),child:Row(children:[
    RebuildPhoto(url:image,size:44,icon:icon),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Text(name,style:Theme.of(c).textTheme.titleMedium,maxLines:2,overflow:TextOverflow.ellipsis),
     if(isStock)Text('${c.tr('المتاح','Available')}: ${row['availableQuantity']??'—'}',style:Theme.of(c).textTheme.bodySmall)
     else if(amount!=null)Text('${str(amount)} ${str(row['currency']??d['currency'])}',style:Theme.of(c).textTheme.bodySmall)
     else Text(str(d['reason']??d['description']??row['address']??row['scheduledDate']??'#${row['id']}'),maxLines:2,overflow:TextOverflow.ellipsis,style:Theme.of(c).textTheme.bodySmall),
    ])),if(state.isNotEmpty)Flexible(flex:0,child:RecordState(state)),const SizedBox(width:4),const Icon(Icons.chevron_right,size:18),
   ]))));
  }
  if(isStock&&numId(row['productVariantId'])>0)return FutureBuilder<Json>(future:c.app.variant(numId(row['productVariantId'])),builder:(c,s)=>tile(s.data??{}));
  return tile({});
 }
}
class RebuiltDetail extends StatefulWidget{
 const RebuiltDetail(this.route,this.id,{super.key});final String route;final int id;
 @override State<RebuiltDetail> createState()=>_DetailState();
}
class _DetailState extends State<RebuiltDetail>{
 Future<dynamic>? future;int? revision;
 Future<dynamic> load(){
  final a=context.app,id=widget.id;
  if(widget.route=='C03')return a.all('/api/vet/cases/$id/shared-ai');
  return a.record(widget.route=='I02'?'stock':'document',id,fresh:true);
 }
 @override void didChangeDependencies(){super.didChangeDependencies();if(revision!=context.app.revision){revision=context.app.revision;future=load();}}
 @override Widget build(BuildContext c)=>FutureBuilder<dynamic>(future:future,builder:(c,s){
  if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
  if(s.hasError)return Center(child:TextButton(onPressed:()=>setState(()=>future=load()),child:Text(errorMessage(c,s.error))));
  final row=obj(s.data),a=c.app;
  return RefreshIndicator(onRefresh:()async{setState(()=>future=load());try{await future;}catch(_){}},child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(10),children:[
   if(widget.route=='C03')...[
    SurfacePanel(child:Text(c.tr('السجل الذي وافق العميل على مشاركته فقط.','Only history authorized for sharing by the customer.'))),
    for(final m in rows(s.data))Padding(padding:const EdgeInsets.only(top:8),child:SurfacePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(m['role']=='assistant'?c.tr('المساعد الذكي','AI assistant'):c.tr('العميل','Customer'),style:Theme.of(c).textTheme.titleMedium),const SizedBox(height:6),SelectableText(str(m['content'])),Text(dateText(m['createdAt']),style:Theme.of(c).textTheme.bodySmall)]))),
   ]else if(widget.route=='I02')...[
    SurfacePanel(child:Column(children:[
     FutureBuilder<Json>(future:a.variant(numId(row['productVariantId'])),builder:(c,s)=>Row(children:[RebuildPhoto(url:str(s.data?['imageUrl']??s.data?['productImageUrl']),size:60),const SizedBox(width:10),Expanded(child:Text(s.hasData?titleOf(s.data!):titleOf(row),style:Theme.of(c).textTheme.titleLarge))])),
     ValueRows(row,fields:const ['quantityOnHand','availableQuantity','reservedQuantity']),
    ])),
    const SizedBox(height:10),SurfacePanel(child:Column(children:[
     SectionLabel(c.tr('الدفعات والصلاحية','Batches & expiry'),Icons.layers_outlined),
     for(final batch in maps(row['batches']))ListTile(contentPadding:EdgeInsets.zero,title:Text(str(batch['batchNumber'])),subtitle:Text(dateText(batch['expiryDate'])),trailing:Text(str(batch['quantity']))),
     OutlinedButton(onPressed:()=>c.open('I03',id:widget.id),child:Text(c.tr('تفاصيل الدفعات والعزل','Batch details & quarantine'))),
     OutlinedButton(onPressed:()=>c.open('I04',id:widget.id),child:Text(c.tr('سجل الحركات','Stock movements'))),
    ])),
   ]else...[
    SurfacePanel(child:Column(children:[SectionLabel(str(row['documentNumber']),Icons.receipt_long_outlined),RecordState(row['isPosted']==true?'Completed':'Draft'),ValueRows(row,fields:const ['customerName','totalAmount','paidAmount','remainingAmount','currency'])])),
    const SizedBox(height:10),SurfacePanel(child:Column(children:[SectionLabel(c.tr('أصناف الفاتورة','Invoice items'),Icons.inventory_2_outlined),for(final line in maps(row['items']))ListTile(contentPadding:EdgeInsets.zero,title:Text(titleOf(line)),subtitle:Text('${line['quantity']} × ${line['unitPrice']}'),trailing:Text(str(line['total'])))])),
    const SizedBox(height:10),OutlinedButton.icon(onPressed:()=>SharePlus.instance.share(ShareParams(text:'${row['documentNumber']}\n${row['customerName']??''}\n${c.tr('الإجمالي','Total')}: ${row['totalAmount']} ${row['currency']}\n${c.tr('المدفوع','Paid')}: ${row['paidAmount']}')),icon:const Icon(Icons.share_outlined),label:Text(c.tr('مشاركة الإيصال','Share receipt'))),
    if(row['isPosted']==true&&['SalesInvoice','PurchaseInvoice'].contains(row['type']))...[
     if(a.allows(Cap.inventory))FilledButton(onPressed:()=>c.open(row['type']=='SalesInvoice'?'T08':'T14',id:widget.id),child:Text(c.tr('طلب مرتجع','Request return'))),
     if(a.allows(Cap.cash)&&decimal(row['remainingAmount'])>0)OutlinedButton(onPressed:()=>c.open('N07',id:widget.id),child:Text(c.tr('تسوية المستحق','Settle balance'))),
    ],
   ],
  ]));
 });
}
