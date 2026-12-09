import 'package:flutter/material.dart';
import 'insight_carousel.dart';
import 'metric_chart.dart';

class ReportCategory {
 const ReportCategory(this.ar,this.en,this.metricsAr,this.metricsEn,this.visual,this.destination);
 final String ar,en,destination;
 final List<String> metricsAr,metricsEn;
 final MetricVisual visual;
}
const reportCategories=<String,List<ReportCategory>>{
 'B36':[
  ReportCategory('المبيعات','Sales',['إجمالي المبيعات','عدد الفواتير','المرتجعات'],['Sales total','Invoices','Returns'],MetricVisual.line,'B04'),
  ReportCategory('المشتريات','Purchases',['طلبات الشراء','المستلم','المتبقي'],['Purchase requests','Received','Remaining'],MetricVisual.grouped,'B13'),
  ReportCategory('المخزون','Inventory',['المتاح','المحجوز','قرب الانتهاء'],['Available','Reserved','Near expiry'],MetricVisual.horizontal,'B06'),
  ReportCategory('المالية','Finance',['الوارد','الصادر','الرصيد'],['Inflow','Outflow','Balance'],MetricVisual.grouped,'B23'),
  ReportCategory('الاستلام','Pickup',['الواردة','الجاهزة','المكتملة'],['Incoming','Ready','Completed'],MetricVisual.steps,'B29'),
  ReportCategory('المقترحات','Proposals',['المقترحات','قيد المراجعة','معتمدة'],['Proposals','Under review','Approved'],MetricVisual.bars,'B33'),
 ],
 'A10':[
  ReportCategory('حالات المزادات','Auction states',['مجدولة','نشطة','منتهية'],['Scheduled','Live','Ended'],MetricVisual.ring,'A02'),
  ReportCategory('المعروضات','Lots',['المعروضات','المباعة','غير المباعة'],['Lots','Sold','Unsold'],MetricVisual.bars,'A02'),
  ReportCategory('السداد والتسليم','Payment & handover',['بانتظار السداد','مدفوعة','مكتملة'],['Awaiting payment','Paid','Completed'],MetricVisual.steps,'A08'),
 ],
 'V23':[
  ReportCategory('الاستشارات','Consultations',['محالة','نشطة','مغلقة'],['Referred','Active','Closed'],MetricVisual.ring,'V02'),
  ReportCategory('الوصفات','Prescriptions',['الحالية','صرف جزئي','مصروفة'],['Current','Partial','Dispensed'],MetricVisual.bars,'V10'),
  ReportCategory('المهام','Tasks',['مسندة','قيد التنفيذ','مكتملة'],['Assigned','In progress','Completed'],MetricVisual.horizontal,'V13'),
  ReportCategory('الزيارات','Visits',['المواعيد','الزيارات','المكتملة'],['Appointments','Visits','Completed'],MetricVisual.calendar,'V15'),
  ReportCategory('الحملات','Campaigns',['الحملات','المحطات','النتائج'],['Campaigns','Stops','Outcomes'],MetricVisual.bars,'V19'),
 ],
};
class ReportWorkspace extends StatefulWidget {
 const ReportWorkspace({super.key,required this.id,required this.english,required this.onSheet,required this.onOpen,this.snapshots=const {}});
 final String id;
 final bool english;
 final ValueChanged<String> onSheet,onOpen;
 final Map<int,InsightSnapshot> snapshots;
 @override State<ReportWorkspace> createState()=>_ReportWorkspaceState();
}
class _ReportWorkspaceState extends State<ReportWorkspace>{
 int selected=0;
 String tr(String a,String b)=>widget.english?b:a;
 @override Widget build(BuildContext context){
  final definitions=reportCategories[widget.id]!;
  final d=definitions[selected],data=widget.snapshots[selected];
  final labels=widget.english?d.metricsEn:d.metricsAr;
  final theme=Theme.of(context);
  return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[for(var i=0;i<definitions.length;i++)Padding(padding:const EdgeInsetsDirectional.only(end:6),child:ChoiceChip(label:Text(widget.english?definitions[i].en:definitions[i].ar),selected:selected==i,onSelected:(_)=>setState(()=>selected=i)))])),
   const SizedBox(height:12),
   Wrap(spacing:6,runSpacing:6,children:[
    ActionChip(avatar:const Icon(Icons.date_range_outlined,size:17),label:Text(tr('الفترة','Period')),onPressed:()=>widget.onSheet('BS03')),
    if(widget.id!='V23')ActionChip(avatar:const Icon(Icons.warehouse_outlined,size:17),label:Text(tr('النطاق','Scope')),onPressed:()=>widget.onSheet('BS02')),
    if(widget.id=='B36')ActionChip(avatar:const Icon(Icons.tune,size:17),label:Text(tr('تصفية','Filter')),onPressed:()=>widget.onSheet('BS05')),
    ActionChip(avatar:const Icon(Icons.info_outline,size:17),label:Text(tr('تعريف المؤشر','Metric definition')),onPressed:()=>widget.onSheet('BS46')),
   ]),
   const SizedBox(height:12),
   Text(widget.english?d.en:d.ar,style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800)),
   Text(data?.periodLabel.isNotEmpty==true?data!.periodLabel:tr('لم تُحمّل الفترة','Period not loaded'),style:theme.textTheme.labelMedium),
   const SizedBox(height:12),
   if(widget.id=='B36')Text(tr('المبالغ حسب العملة والنطاق؛ لا تُجمع العملات المختلفة.','Amounts are scoped by currency; different currencies are not aggregated.'),style:theme.textTheme.labelSmall),
   for(var i=0;i<labels.length;i++)Padding(padding:const EdgeInsets.only(bottom:8),child:Card(child:ListTile(title:Text(labels[i]),trailing:Text(data!=null&&i<data.metrics.length?data.metrics[i]??'—':'—',style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800))))),
   SizedBox(height:230,child:MetricChart(visual:d.visual,categories:data?.categories??const [],series:data?.series??const [],emptyLabel:tr('بانتظار بيانات التقرير المصرح بها','Awaiting authorized report data'),english:widget.english)),
   if(data?.summary.isNotEmpty==true)Padding(padding:const EdgeInsets.only(top:10),child:Text(data!.summary)),
   const SizedBox(height:12),
   FilledButton.icon(onPressed:()=>widget.onOpen(d.destination),icon:const Icon(Icons.list_alt_outlined),label:Text(tr('فتح السجلات المرتبطة','Open related records'))),
   Text(tr('في المعاينة تُفتح الوجهة فقط؛ نقل الفلتر الفعلي يتطلب الربط بالسيرفر.','Preview opens the destination only; actual filter transfer requires integration.'),style:theme.textTheme.labelSmall),
  ]);
 }
}
