import 'package:flutter/material.dart';
import '../domain/models.dart';
import '../domain/screens.dart';
import '../presentation/navigation.dart';
import '../presentation/shared/scope.dart';
import '../presentation/shared/forms.dart' show openOperation;
import '../presentation/features/clinical.dart' show CaseAttachments;
import '../presentation/features/business.dart' show CodeCard;
import 'workspace.dart';
import 'records.dart';

class RebuiltWorkflowPage extends StatelessWidget {
 const RebuiltWorkflowPage(this.route,{super.key,this.id});
 final String route;final int? id;
 static bool supports(String route,int? id)=>const {'N01','N03','N04','H04','N08'}.contains(route)||id!=null&&const {'I08','T13','N07','P03','A05','A06','A08','G03','G04','C02','C06','C07','C12','F02','F06','F10','F12','F13'}.contains(route);
 @override Widget build(BuildContext c)=>Scaffold(appBar:AppBar(title:Text(c.tr(screen(route).ar,screen(route).en))),body:RebuiltWorkflowBody(route,id:id));
}
class RebuiltWorkflowBody extends StatefulWidget{
 const RebuiltWorkflowBody(this.route,{super.key,this.id});
 final String route;final int? id;
 @override State<RebuiltWorkflowBody> createState()=>_WorkflowState();
}
class _WorkflowState extends State<RebuiltWorkflowBody>{
 Future<dynamic>? future;String signature='';bool busy=false;
 String get route=>widget.route;int get id=>widget.id??0;
 Future<dynamic> fetch(){
  final a=context.app;
  if(const {'N01','N03','N04'}.contains(route))return a.read('/api/agent/operations/cashbox',query:a.scoped());
  if(route=='A08')return a.read('/api/agent/marketplace/auctions/$id/fulfillment');
  if(route=='F12')return Future.wait([a.record('campaign',id,fresh:true),a.read('/api/agent/field/campaigns/$id/reconciliation')]);
  if(route=='C06'||route=='C07')return Future.wait([a.record('case',id,fresh:true),a.read('/api/vet/cases/$id/record')]);
  final kind=switch(route){'I08'=>'transfer','T13'=>'procurement','N07'=>'settlement','P03'=>'pickup','A05'||'A06'=>'auction','G03'||'G04'=>'proposal','C02'=>'case','C12'=>'prescription','F02'=>'task','F06'||'F13'=>'visit',_=>'task'};
  return a.record(kind,id,fresh:true);
 }
 @override void didChangeDependencies(){super.didChangeDependencies();final a=context.app;final sig='${a.scopeRevision}:${a.revision}';if(sig!=signature){signature=sig;if(!['H04','N08'].contains(route))future=fetch();}}
 Future<void> reload()async{if(!mounted)return;setState(()=>future=fetch());try{await future;}catch(_){}}
 Future<void> operation(String key,{int? recordId,Json seed=const {},Json initial=const {}})async{
  if(busy)return;setState(()=>busy=true);
  try{await openOperation(context,key,id:recordId??(id>0?id:null),seed:seed,initial:initial);if(mounted)await reload();}
  catch(e){if(mounted)message(context,errorMessage(context,e));}finally{if(mounted)setState(()=>busy=false);}
 }
 Widget panel(String ar,String en,IconData icon,List<Widget> children)=>Padding(padding:const EdgeInsets.only(bottom:10),child:SurfacePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[SectionLabel(context.tr(ar,en),icon),const SizedBox(height:8),...children])));
 Widget values(Json row,List<String> keys)=>ValueRows(row,fields:keys);
 Widget link(String target,String ar,String en,IconData icon,{int? recordId,Json? seed})=>permitted(context,target)?OutlinedButton.icon(onPressed:()=>context.open(target,id:recordId??(id>0?id:null),seed:seed),icon:Icon(icon),label:Text(context.tr(ar,en))):const SizedBox.shrink();
 Widget act(String key,String ar,String en,IconData icon,{int? recordId,Json seed=const {},Json initial=const {}})=>FilledButton.icon(onPressed:busy?null:()=>operation(key,recordId:recordId,seed:seed,initial:initial),icon:Icon(icon),label:Text(context.tr(ar,en)));
 Widget info(String ar,String en)=>Padding(padding:const EdgeInsets.symmetric(vertical:8),child:Text(context.tr(ar,en),style:Theme.of(context).textTheme.bodySmall));
 List<Widget> lineCards(List<Json> lines,List<String> fields)=>[for(final line in lines)Padding(padding:const EdgeInsets.only(bottom:8),child:SurfacePanel(child:values(line,fields)))];
 @override Widget build(BuildContext c){
  final a=c.app;
  if(!permitted(c,route))return Center(child:Text(c.tr('لا توجد صلاحية','Permission unavailable')));
  if(route=='H04')return RefreshIndicator(onRefresh:a.refreshAccess,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(10),children:[
   panel('الملف المهني والتراخيص','Professional profile & licenses',Icons.verified_user_outlined,[
    Center(child:RebuildPhoto(url:str(a.user['profileImageUrl']),size:72,icon:Icons.person_outline,round:true)),Center(child:Text(str(a.user['name']),style:Theme.of(c).textTheme.titleLarge)),
    ListTile(contentPadding:EdgeInsets.zero,title:Text(c.tr('الاعتماد البيطري','Veterinary approval')),trailing:RecordState(a.access.doctor?'Approved':'Pending')),
    ListTile(contentPadding:EdgeInsets.zero,title:Text(c.tr('ترخيص الصرف','Dispensing license')),trailing:RecordState(a.access.dispenser?'Approved':'Pending')),
    values(obj(a.profile['profile']),['licenseNumber','licenseExpiresAt','specialization','isAvailable']),
   ]),
   panel('التفويضات والصلاحيات','Delegations & permissions',Icons.security_outlined,[for(final g in a.access.grants)ListTile(contentPadding:EdgeInsets.zero,title:Text('${c.tr('المخزن','Warehouse')} #${g.warehouse}'),subtitle:Text(dateText(g.json['endsAt'])),trailing:RecordState(g.active?'Active':'Closed')),OutlinedButton(onPressed:()=>pickScope(c),child:Text(c.tr('عرض نطاق العمل','Work scope'))),FilledButton(onPressed:()async{await a.refreshAccess();},child:Text(c.tr('تحديث الصلاحيات','Refresh access')))]),
  ]));
  if(route=='N08')return ListView(padding:const EdgeInsets.all(10),children:[const ScopePanel(),const SizedBox(height:10),const RebuiltInsights(),const SizedBox(height:10),link('W-invoices','الفواتير وعروض الأسعار','Invoices & quotes',Icons.receipt_long_outlined),link('W-inventory','المخزون','Inventory',Icons.inventory_2_outlined),link('W-accounts','الحسابات والتسويات','Accounts & settlements',Icons.account_balance_outlined),link('W-pickup','طلبات الاستلام','Pickup orders',Icons.local_shipping_outlined)]);
  return FutureBuilder<dynamic>(future:future,builder:(c,s){
   if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
   if(s.hasError)return Center(child:TextButton(onPressed:reload,child:Text(errorMessage(c,s.error))));
   final raw=s.data,row=obj(raw),d=payload(row),state=str(row['status']);
   final children=<Widget>[];
   switch(route){
    case 'N01':case 'N03':case 'N04':
     final shifts=maps(row['shifts']),active=shifts.where((x)=>x['status']=='Active').firstOrNull;
     final chosen=route=='N04'?(id>0?shifts.where((x)=>numId(x['id'])==id).firstOrNull:active):active;
     children.addAll([
      panel('صندوق الفرع','Branch cashbox',Icons.account_balance_wallet_outlined,[Text(str(row['name'])),Text('${number(row['currentBalance'] is num?row['currentBalance'] as num:null)} ${str(row['currencyCode'])}',style:Theme.of(c).textTheme.headlineMedium),values(row,['openingBalance','currencyCode'])]),
      panel('الوردية النقدية','Cash shift',Icons.schedule,[if(chosen!=null)...[RecordState(str(chosen['status'])),values(payload(chosen),['opening','countedOpening','countedClosing','difference','notes'])]else info('لا توجد وردية مفتوحة','No open shift'),if(route!='N04'&&active==null)act('openShift','فتح وردية','Open shift',Icons.add),if(chosen?['status']=='Active')act('closeShift','مطابقة وإقفال الوردية','Reconcile & close',Icons.fact_check_outlined,recordId:numId(chosen!['id']),seed:chosen!)]),
      if(route!='N04')panel('الورديات السابقة','Previous shifts',Icons.history,[for(final shift in shifts)ListTile(contentPadding:EdgeInsets.zero,title:Text('#${shift['id']}'),subtitle:Text(dateText(shift['createdAt'])),trailing:RecordState(str(shift['status'])),onTap:()=>c.open('N04',id:numId(shift['id']))),link('N02','حركات الصندوق','Cash movements',Icons.swap_horiz)]),
     ]);break;
    case 'I08':case 'T13':
     final transfer=route=='I08',receivable=transfer?state=='Active'&&numId(row['otherWarehouseId'])==a.grant?.warehouse:state=='Approved'&&a.allows(Cap.cash);
     children.addAll([panel(transfer?'تفاصيل التحويل':'طلب الشراء',transfer?'Transfer details':'Purchase request',Icons.local_shipping_outlined,[RecordState(state),values(row,['warehouseId','otherWarehouseId','createdAt']),values(d,['supplierId','reason','notes','reviewNotes'])]),panel('الأصناف والكميات','Items & quantities',Icons.inventory_2_outlined,lineCards(maps(d['lines']),['productVariantId','batchNumber','quantity','sent','received','resolved','unitCost'])),if(receivable)...[act(transfer?'receiveTransfer':'receivePurchase',transfer?'استلام كلي أو جزئي':'استلام دفعات الشراء',transfer?'Receive full or partial':'Receive purchase batches',Icons.inventory_outlined,seed:row),if(transfer)act('transferException','تسجيل استثناء','Record exception',Icons.warning_amber_outlined,seed:row)]]);
     break;
    case 'N07':
     children.addAll([panel('المستحقات المالية','Outstanding balance',Icons.account_balance_outlined,[values(row,['documentNumber','customerName','totalAmount','paidAmount','remainingAmount','currency'])]),if(decimal(row['remainingAmount'])>0)act('settle','تسجيل السداد','Record settlement',Icons.payments_outlined,seed:row)else info('لا يوجد مبلغ متبقٍ للتسوية','No remaining amount')]);break;
    case 'P03':
     final m=obj(row['movement']),pending=state=='Draft',active=state=='Active';
     children.addAll([panel('الطلب والتحصيل','Order & collection',Icons.local_shipping_outlined,[RecordState(state),values(row,['orderId','paymentStatus','cashToCollect','currency','readyAt','completedAt'])]),panel('الحيازة والتجهيز','Custody & preparation',Icons.inventory_outlined,[values(m,['status','shelf','deadline']),if(pending&&m.isEmpty&&row['orderStatus']=='Processing')act('custody','توثيق الحيازة','Confirm custody',Icons.check,seed:row),if(active&&m['status']=='Active')act('shelf','تعديل الرف والمهلة','Update shelf & deadline',Icons.edit_outlined,seed:{...row,'version':m['version']}),if(pending&&m['status']=='Pending')FilledButton(onPressed:busy?null:()async{setState(()=>busy=true);try{final result=await openOperation(c,'driverCode',id:id,seed:{...row,'version':m['version']});if(result!=null&&c.mounted)await showDialog<void>(context:c,builder:(_)=>AlertDialog(content:CodeCard(result)));if(mounted)await reload();}finally{if(mounted)setState(()=>busy=false);}},child:Text(c.tr('إنشاء رمز للسائق','Driver handoff code')))]),panel('التسليم والاستثناءات','Handover & exceptions',Icons.verified_outlined,[if(row['canComplete']==true&&row['codeIssued']==true)act('handover','تأكيد التسليم والتحصيل','Confirm handover',Icons.qr_code_scanner,seed:row),if(row['canComplete']==true&&row['codeIssued']!=true)info('اطلب من العميل إصدار رمز صالح ثم حدّث الطلب.','Ask the customer for a valid code and refresh.'),if(active&&row['requiresCash']==true&&row['cashShiftReady']!=true)info('يتطلب التحصيل وردية نقدية مفتوحة.','Cash collection requires an open shift.'),if(active)act('pickupIssue','توثيق الاستثناء','Record exception',Icons.warning_amber_outlined,seed:row),OutlinedButton(onPressed:reload,child:Text(c.tr('تحديث حالة الطلب','Refresh order')))])]);break;
    case 'A05':case 'A06':
     final review=obj(row['review']);
     children.addAll([panel('تفاصيل المزاد','Auction details',Icons.gavel_outlined,[Text(titleOf(row),style:Theme.of(c).textTheme.titleLarge),RecordState(state),values(row,['description','terms','startAt','endAt','guaranteeAmount','currency'])]),panel('المعروض','Lots',Icons.inventory_2_outlined,lineCards(maps(row['items']),['productVariantId','animalId','startPrice','reservePrice','minBidIncrement','currentPrice'])),panel('المراجعة والنشر','Review & publish',Icons.fact_check_outlined,[RecordState(str(review['status'])),values(payload(review),['notes','reviewNotes']),if(['Draft','NeedsChanges','Rejected'].contains(review['status']))act('submitAuction','إرسال للمراجعة','Submit for review',Icons.send_outlined,seed:row),if(review['status']=='Approved')act('publishAuction','نشر المزاد المعتمد','Publish approved auction',Icons.publish,seed:row),if(['Scheduled','Active','Ended'].contains(state))...[link('A07','المزايدات','Bids',Icons.bar_chart),link('A08','الفائزون والتسليم','Winners & fulfillment',Icons.local_shipping_outlined),link('A09','رمز ومشاركة المزاد','Share auction',Icons.qr_code)],if(!['Ended','Cancelled'].contains(state))OutlinedButton(onPressed:busy?null:()=>operation('cancelAuction',seed:row),child:Text(c.tr('إلغاء المزاد','Cancel auction')))])]);break;
    case 'A08':
     children.addAll([if(rows(raw).isEmpty)info('لا توجد طلبات فائزين','No winner orders'),for(final winner in rows(raw))panel('طلب الفائز','Winner order',Icons.emoji_events_outlined,[values(winner,['orderId','orderStatus','paymentStatus','finalPrice']),if(winner['canPrepare']==true)act('prepare','تجهيز الطلب','Prepare order',Icons.inventory_outlined,recordId:numId(winner['orderId'])),if(winner['canHandover']==true)FilledButton(onPressed:busy?null:()async{final current=rows(await a.read('/api/agent/marketplace/auctions/$id/fulfillment')).where((r)=>r['orderId']==winner['orderId']).firstOrNull;if(!mounted)return;if(current?['codeIssued']!=true){message(c,c.tr('اطلب رمز تسليم صالح','Ask for a valid handover code'));return;}await operation('auctionHandover',recordId:numId(current!['orderId']),seed:current);},child:Text(c.tr('تسليم الطلب','Hand over order')))])]);break;
    case 'G03':case 'G04':
     children.addAll([panel('تفاصيل المقترح','Proposal details',Icons.lightbulb_outline,[RecordState(state),Text(titleOf(row),style:Theme.of(c).textTheme.titleLarge),values(d,['kind','description','supplierId','estimatedCost','currency','reviewNotes','linkedEntityId'])]),OutlinedButton.icon(onPressed:()=>Navigator.push(c,MaterialPageRoute<void>(builder:(_)=>Scaffold(appBar:AppBar(title:Text(c.tr('المرفقات','Attachments'))),body:CaseAttachments(recordId:id)))),icon:const Icon(Icons.attach_file),label:Text(c.tr('مرفقات المقترح','Proposal attachments'))),if(state=='NeedsChanges')act('reviseProposal','استكمال المقترح','Revise proposal',Icons.edit_outlined,seed:row,initial:d)]);break;
    case 'C02':
     final animal=obj(row['animal']);
     children.addAll([panel('بيانات الاستشارة','Consultation details',Icons.medical_services_outlined,[RecordState(str(d['status'])),Text(titleOf(animal),style:Theme.of(c).textTheme.titleLarge),values(d,['reason','priority','stage','followUpAt','updatedAt'])]),if(d['status']=='Assigned')...[act('accept','قبول الاستشارة','Accept consultation',Icons.check,seed:d),OutlinedButton(onPressed:busy?null:()=>operation('decline',seed:d),child:Text(c.tr('اعتذار','Decline')))]else panel('الملف السريري','Clinical record',Icons.folder_open_outlined,[link('C04','المحادثة','Chat',Icons.forum_outlined),link('C03','سجل المساعد المشترك','Shared AI history',Icons.auto_awesome_outlined),link('C06','ملف الحيوان','Animal record',Icons.pets_outlined),link('C05','المرفقات','Attachments',Icons.attach_file),link('C08','التقييم والملاحظات','Assessment & notes',Icons.edit_note),link('C09','المواعيد والزيارات','Appointments & visits',Icons.event_outlined),link('C10','إنشاء وصفة','New prescription',Icons.medication_outlined),link('C15','المتابعة','Follow-up',Icons.update),link('C16','إغلاق الحالة','Close case',Icons.task_alt)])]);break;
    case 'C06':case 'C07':
     final parts=raw as List,animal=obj(obj(parts[0])['animal']),record=obj(parts[1]);
     children.addAll([panel('بيانات الحيوان','Animal details',Icons.pets_outlined,[Text(titleOf(animal),style:Theme.of(c).textTheme.titleLarge),values(animal,['species','breed','gender','birthDate','weightKg','healthStatus'])]),panel('الفحوص والزيارات','Examinations & visits',Icons.medical_services_outlined,[for(final visit in maps(record['visits']))ListTile(contentPadding:EdgeInsets.zero,title:Text(titleOf(visit)),trailing:RecordState(str(visit['status'])),onTap:()=>c.open('F06',id:numId(visit['id']),seed:visit)),...lineCards(maps(record['inspections']),['healthStatus','findings','recommendations','weightKg','createdAt'])])]);break;
    case 'C12':
     children.addAll([panel('الوصفة الطبية','Prescription',Icons.medication_outlined,[RecordState(state),values(d,['diagnosis','warnings','validUntil'])]),panel('الأدوية والجرعات','Medicines & dosage',Icons.medication_liquid_outlined,lineCards(maps(d['lines']),['productVariantId','quantity','instructions','dispensedQuantity'])),if(a.allows(290)&&a.access.dispenser)link('C13','صرف الدواء','Dispense medicine',Icons.medical_services_outlined),link('C14','طلبات الوصفة','Prescription orders',Icons.receipt_long_outlined),if(row['ownerId']==a.repo.session?.userId&&state=='Approved')OutlinedButton(onPressed:busy?null:()=>operation('cancelPrescription',seed:row),child:Text(c.tr('إلغاء الوصفة','Cancel prescription')))]);break;
    case 'F02':
     children.addAll([panel('تفاصيل المهمة','Task details',Icons.assignment_outlined,[Text(titleOf(row),style:Theme.of(c).textTheme.titleLarge),RecordState(state),values(row,['description','priority','scheduledDate'])]),if(!['Completed','Cancelled','Rejected'].contains(state))act('taskState','تحديث حالة المهمة','Update task',Icons.update,seed:row),link('F04','الموقع والملاحة','Directions',Icons.near_me_outlined,seed:row),panel('الزيارات الميدانية','Field visits',Icons.location_on_outlined,[for(final v in maps(row['visits']))ListTile(contentPadding:EdgeInsets.zero,title:Text(titleOf(v)),trailing:RecordState(str(v['status'])),onTap:()=>c.open('F06',id:numId(v['id']),seed:v)),if(['Accepted','InProgress'].contains(state))act('createVisit','إضافة زيارة','Add visit',Icons.add_location_alt_outlined,seed:row)])]);break;
    case 'F06':case 'F13':
     children.addAll([panel('تفاصيل الزيارة','Visit details',Icons.location_on_outlined,[RecordState(state),values(row,['scheduledAt','startedAt','completedAt','diagnosis','findings','treatment','recommendations'])]),if(state=='Scheduled')link('F05','بدء الزيارة','Start visit',Icons.location_on_outlined),if(state=='Started')...[link('F08','فحص الحيوان','Examine animal',Icons.monitor_heart_outlined),act('visitState','إكمال تقرير الزيارة','Complete visit report',Icons.task_alt,seed:row)],link('F07','حيوانات الزيارة','Visit animals',Icons.pets_outlined),if(state=='Completed'&&row['taskStatus']=='InProgress')FilledButton(onPressed:busy?null:()async{final parent=await a.record('task',numId(row['taskId']),fresh:true);if(mounted)await operation('taskState',recordId:numId(parent['id']),seed:parent,initial:{'status':'Completed'});},child:Text(c.tr('مراجعة وإقفال المهمة','Review and close task')))]);break;
    case 'F10':case 'F12':
     final root=route=='F12'?obj((raw as List)[0]):row,campaign=obj(root['campaign']),detail=payload(campaign),rec=route=='F12'?obj((raw as List)[1]):<String,dynamic>{};
     children.addAll([panel('الحملة والتحصينات','Campaign & vaccinations',Icons.vaccines_outlined,[Text(titleOf(campaign),style:Theme.of(c).textTheme.titleLarge),RecordState(str(campaign['status'])),values(detail,['description','targetAnimals','startAt','endAt']),Text('${c.tr('الحيوانات الموثقة','Recorded animals')}: ${root['animals']??'—'}'),if(root['animals'] is num&&decimal(detail['targetAnimals'])>0)LinearProgressIndicator(value:(decimal(root['animals'])/decimal(detail['targetAnimals'])).clamp(0.0,1.0).toDouble())]),if(route=='F10')...[link('F11','تسجيل التحصين','Record vaccination',Icons.vaccines_outlined),link('F12','العهدة والتبريد والتسوية','Custody & reconciliation',Icons.thermostat_outlined),act('campaignState','حالة الحملة والتقرير','Campaign state & report',Icons.fact_check_outlined,seed:campaign)]else...[act('temperature','تسجيل حرارة الدفعة','Record temperature',Icons.thermostat_outlined,seed:campaign),act('vaccinate','توثيق الهدر أو المرتجع','Record waste or return',Icons.assignment_return_outlined,seed:campaign,initial:{'outcome':'waste'}),for(final entry in [('allocations','الدفعات المخصصة','Allocations'),('outcomes','النتائج','Outcomes'),('temperatures','الحرارة','Temperatures'),('stops','المحطات','Stops')])panel(entry.$2,entry.$3,Icons.list_alt,lineCards(maps(rec[entry.$1]).map(payload).toList(),['batchId','batchNumber','quantity','outcome','celsius','capturedAt','name','animalCount','notes']))]]);
     break;
   }
   return RefreshIndicator(onRefresh:reload,child:ListView(physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.all(10),children:[...children,if(busy)const LinearProgressIndicator()]));
  });
 }
}
