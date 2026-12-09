import 'package:flutter/material.dart';
import 'catalog.dart';

enum PreviewState { unloaded, loading, content, empty, error, offline, forbidden, stale, submitting, success, failed, conflict, expired, uncertain }
extension PreviewStateLabels on PreviewState {
 String label(bool en)=>switch(this){
  PreviewState.unloaded=>en?'Not connected':'غير متصل',
  PreviewState.loading=>en?'Loading':'التحميل',
  PreviewState.content=>en?'Content layout':'هيكل المحتوى',
  PreviewState.empty=>en?'Empty':'فارغ',
  PreviewState.error=>en?'Read error':'فشل التحميل',
  PreviewState.offline=>en?'Offline':'انقطاع الاتصال',
  PreviewState.forbidden=>en?'No permission':'لا صلاحية',
  PreviewState.stale=>en?'Stale data':'بيانات قديمة',
  PreviewState.submitting=>en?'Submitting':'تنفيذ العملية',
  PreviewState.success=>en?'Success layout':'تصميم النجاح',
  PreviewState.failed=>en?'Validation error':'فشل التحقق',
  PreviewState.conflict=>en?'Conflict':'تعارض البيانات',
  PreviewState.expired=>en?'Session expired':'انتهاء الجلسة',
  PreviewState.uncertain=>en?'Verifying outcome':'جاري التحقق من النتيجة',
 };
}
class PreviewStateMenu extends StatelessWidget{
 const PreviewStateMenu({super.key,required this.state,required this.english,required this.onChanged,required this.write});
 final PreviewState state;
 final bool english,write;
 final ValueChanged<PreviewState> onChanged;
 @override Widget build(BuildContext context)=>PopupMenuButton<PreviewState>(
  tooltip:english?'Preview interface states':'معاينة حالات الواجهة',
  icon:const Icon(Icons.visibility_outlined),
  initialValue:state,onSelected:onChanged,
  itemBuilder:(c)=>[
   for(final s in PreviewState.values.where((s)=>write||!const [PreviewState.submitting,PreviewState.success,PreviewState.failed,PreviewState.conflict,PreviewState.uncertain].contains(s)))
    PopupMenuItem(value:s,child:Text(s.label(english))),
  ],
 );
}

/// All selected states are explicitly visual previews, never server outcomes.
class PreviewStateBody extends StatelessWidget {
 const PreviewStateBody({super.key,required this.state,required this.english,required this.onReset,required this.onResolve,required this.onSignIn,required this.child});
 final PreviewState state;
 final bool english;
 final VoidCallback onReset,onResolve,onSignIn;
 final Widget child;
 String tr(String ar,String en)=>english?en:ar;
 @override Widget build(BuildContext context){
  final theme=Theme.of(context);
  if(state==PreviewState.unloaded)return child;
  final icon=switch(state){
   PreviewState.loading||PreviewState.submitting=>Icons.hourglass_top,
   PreviewState.error||PreviewState.failed=>Icons.error_outline,
   PreviewState.offline=>Icons.wifi_off,
   PreviewState.forbidden=>Icons.lock_outline,
   PreviewState.stale=>Icons.history,
   PreviewState.conflict=>Icons.sync_problem,
   PreviewState.expired=>Icons.lock_clock,
   PreviewState.success=>Icons.check_circle_outline,
   PreviewState.uncertain=>Icons.pending_actions,
   PreviewState.content=>Icons.view_quilt_outlined,
   _=>Icons.inbox_outlined,
  };
  final description=switch(state){
   PreviewState.loading=>tr('تظهر هياكل التحميل قبل وصول الاستجابة.','Skeletons appear while waiting for a response.'),
   PreviewState.empty=>tr('استجابة ناجحة بلا سجلات. لا تستخدم هذه الحالة عند فشل الطلب.','Successful response with no records, not a failed request.'),
   PreviewState.error=>tr('تعذر تحميل البيانات. أعد المحاولة دون تغيير السجل.','Unable to load. Retry without changing the record.'),
   PreviewState.offline=>tr('لا اتصال. يمنع تنفيذ عمليات مالية أو مخزون دون تحقق.','Offline. No unverified financial or inventory writes.'),
   PreviewState.forbidden=>tr('لا تُعرض بيانات السجل أو الإجراءات غير المصرح بها.','Restricted records and actions are not shown.'),
   PreviewState.stale=>tr('البيانات تحتاج تحديثًا؛ لا تعتمد الأرصدة القديمة لإجراء جديد.','Refresh before relying on balances for another action.'),
   PreviewState.submitting=>tr('الزر معطل أثناء تنفيذ الطلب لمنع الضغط المكرر.','The action is disabled while a request is being submitted.'),
   PreviewState.success=>tr('هذا نموذج بصري للنجاح فقط. لم تُنفذ أي عملية.','Success layout only. No operation was executed.'),
   PreviewState.failed=>tr('تحقق من الحقول المشار إليها قبل إعادة المحاولة.','Review highlighted inputs before retrying.'),
   PreviewState.conflict=>tr('تغير السجل. راجع النسخة الجديدة قبل اتخاذ قرار.','The record changed. Review the new version before proceeding.'),
   PreviewState.expired=>tr('انتهت الجلسة؛ يجب التحقق من الدخول مجددًا.','Session expired; sign in again before access.'),
   PreviewState.uncertain=>tr('لا تكرر العملية؛ تحقق من نتيجة الطلب الأصلي أولًا.','Do not repeat the operation; resolve the original request first.'),
   _=>tr('مواضع الحقول دون اختلاق قيم أو سجلات.','Field placement without invented records or values.'),
  };
  final alert=Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Row(children:[Icon(icon,color:theme.colorScheme.primary,size:29),const SizedBox(width:12),Expanded(child:Text(state.label(english),style:theme.textTheme.titleLarge))]),
   const SizedBox(height:10),Text(description),
   const SizedBox(height:8),Text(tr('معاينة حالة تصميمية · ليست نتيجة سيرفر','Visual state preview · not a server result'),style:theme.textTheme.labelSmall),
   const SizedBox(height:14),
   if(state==PreviewState.submitting)const LinearProgressIndicator(),
   if(state==PreviewState.failed)TextField(readOnly:true,decoration:InputDecoration(labelText:tr('الحقل المطلوب','Required field'),errorText:tr('راجع القيمة','Review value'))),
   if(state==PreviewState.loading)for(var i=0;i<4;i++)Padding(padding:const EdgeInsets.only(bottom:10),child:Container(height:i==0?65:36,decoration:BoxDecoration(color:theme.colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(10)))),
   if(state==PreviewState.uncertain)OutlinedButton.icon(onPressed:onResolve,icon:const Icon(Icons.sync),label:Text(tr('فتح الطلبات غير المحسومة','Open unresolved requests'))),
   if(state==PreviewState.expired)OutlinedButton.icon(onPressed:onSignIn,icon:const Icon(Icons.login),label:Text(tr('معاينة العودة لتسجيل الدخول','Preview sign-in return'))),
   const SizedBox(height:10),OutlinedButton(onPressed:onReset,child:Text(tr('العودة للمعاينة الأساسية','Return to base preview'))),
  ])));
  // No protected data or mutating UI remains visible in error/restricted states.
  return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[alert,if(state==PreviewState.content||state==PreviewState.stale)...[const SizedBox(height:12),if(state==PreviewState.stale)IgnorePointer(child:child)else child]]);
 }
}

class ContextAction {
 const ContextAction(this.id,this.ar,this.en,this.icon,{this.enabled=true});
 final String id,ar,en;
 final IconData icon;
 final bool enabled;
}
/// M01–M05: unavailable record-dependent actions remain disabled in preview.
List<ContextAction> contextActions(BlueprintPage page){
 final result=<ContextAction>[
  const ContextAction('M01-copy','نسخ معرف السجل','Copy record ID',Icons.copy_outlined,enabled:false),
  for(final id in page.links.where((id)=>id!=page.id&&id!='G03'&&id!='G13'&&id!='G14'))ContextAction('>$id',blueprintById[id]!.ar,blueprintById[id]!.en,Icons.open_in_new),
 ];
 if(page.id=='G15'||page.id=='V04'||page.id=='V05'){
  result.addAll(const [
   ContextAction('M02-view','معاينة المرفق المصرح','View authorized attachment',Icons.visibility_outlined,enabled:false),
   ContextAction('M02-save','حفظ المرفق المسموح','Save permitted attachment',Icons.file_download_outlined,enabled:false),
  ]);
 }
 if(page.id=='B04D'){
  result.addAll(const [
   ContextAction('M03-share','مشاركة الإيصال','Share receipt',Icons.share_outlined,enabled:false),
   ContextAction('M03-print','طباعة الإيصال','Print receipt',Icons.print_outlined,enabled:false),
  ]);
 }
 if(page.id=='V04'||page.id=='V05')result.add(const ContextAction('M04-copy','نسخ الرسالة المسموح بها','Copy permitted message',Icons.content_copy,enabled:false));
 if(const ['V14','V16','V17','V20'].contains(page.id))result.add(const ContextAction('M05-map','فتح الموقع في الخرائط','Open location in maps',Icons.map_outlined,enabled:false));
 return result;
}
class RecordContextMenu extends StatelessWidget{
 const RecordContextMenu({super.key,required this.page,required this.english,required this.onOpen});
 final BlueprintPage page;
 final bool english;
 final ValueChanged<String> onOpen;
 @override Widget build(BuildContext context)=>PopupMenuButton<String>(
  tooltip:english?'Record actions':'إجراءات السجل',
  onSelected:(id){if(id.startsWith('>'))onOpen(id.substring(1));},
  itemBuilder:(c)=>[
   for(final action in contextActions(page))PopupMenuItem<String>(value:action.id,enabled:action.enabled,child:Row(children:[Icon(action.icon,size:18),const SizedBox(width:10),Flexible(child:Text(english?action.en:action.ar))])),
  ],
 );
}
