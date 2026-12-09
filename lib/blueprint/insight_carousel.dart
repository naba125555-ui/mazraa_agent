import 'package:flutter/material.dart';
import 'metric_chart.dart';

enum InsightChartType { line, bars, ring, grouped, area, horizontal, steps, calendar }
class InsightDefinition {
  const InsightDefinition(this.ar,this.en,this.arMetrics,this.enMetrics,this.chart,this.route,this.color);
  final String ar,en,route;
  final List<String> arMetrics,enMetrics;
  final InsightChartType chart;
  final Color color;
}
const insights=<InsightDefinition>[
  InsightDefinition('المبيعات','Sales',['إجمالي المبيعات','عدد الفواتير','المتوسط'],['Total sales','Invoices','Average'],InsightChartType.line,'B36',Color(0xff155a37)),
  InsightDefinition('الحالات والاستشارات','Consultations',['المحالة','النشطة','المغلقة'],['Referred','Active','Closed'],InsightChartType.ring,'V02',Color(0xff287c88)),
  InsightDefinition('النشاط الميداني','Field activity',['المهام','الزيارات','المكتملة'],['Tasks','Visits','Completed'],InsightChartType.calendar,'V23',Color(0xff287c88)),
  InsightDefinition('صحة المخزون','Stock health',['متاح','ناقص','معزول'],['Available','Low stock','Held'],InsightChartType.horizontal,'B06',Color(0xff155a37)),
  InsightDefinition('حركة الصندوق','Cash movement',['الرصيد','الوارد','الصادر'],['Balance','Inflow','Outflow'],InsightChartType.grouped,'B23',Color(0xff155a37)),
  InsightDefinition('طلبات الاستلام','Pickup orders',['واردة','جاهزة','مكتملة'],['Incoming','Ready','Completed'],InsightChartType.steps,'B29',Color(0xff155a37)),
  InsightDefinition('المزادات','Auctions',['مجدولة','نشطة','منتهية'],['Scheduled','Live','Ended'],InsightChartType.bars,'A10',Color(0xffc76532)),
  InsightDefinition('المشتريات والتغذية','Purchasing & supply',['الطلبات','المصروفة','المستلمة'],['Requests','Dispatched','Received'],InsightChartType.area,'B13',Color(0xff155a37)),
];

/// A complete snapshot is supplied by the integration layer. No implicit zero.
class InsightSnapshot {
  const InsightSnapshot({required this.metrics,required this.categories,required this.series,this.periodLabel='',this.summary=''});
  final List<String?> metrics;
  final List<String> categories;
  final List<MetricSeries> series;
  final String periodLabel,summary;
}
class InsightCarousel extends StatefulWidget {
  const InsightCarousel({super.key,required this.english,required this.onOpen,required this.onPeriod,this.snapshots=const {}});
  final bool english;
  final ValueChanged<String> onOpen;
  final VoidCallback onPeriod;
  final Map<int,InsightSnapshot> snapshots;
  @override State<InsightCarousel> createState()=>_InsightCarouselState();
}
class _InsightCarouselState extends State<InsightCarousel>{
  final controller=PageController();
  int index=0;
  @override void dispose(){controller.dispose();super.dispose();}
  String tr(String ar,String en)=>widget.english?en:ar;
  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    return Card(child:Padding(padding:const EdgeInsets.all(13),child:Column(children:[
      Row(children:[
        Expanded(child:Text(tr('لوحة الإحصائيات','Activity insights'),style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800))),
        ActionChip(avatar:const Icon(Icons.date_range_outlined,size:16),label:Text(tr('الفترة','Period')),onPressed:widget.onPeriod),
      ]),
      const SizedBox(height:8),
      SizedBox(height:352+(MediaQuery.textScalerOf(context).scale(14)-14).clamp(0.0,70.0).toDouble()*3,child:PageView.builder(controller:controller,itemCount:insights.length,onPageChanged:(v)=>setState(()=>index=v),itemBuilder:(c,i){
        final item=insights[i];
        final snapshot=widget.snapshots[i];
        final labels=widget.english?item.enMetrics:item.arMetrics;
        final accent=theme.brightness==Brightness.dark?theme.colorScheme.primary:item.color;
        return Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(widget.english?item.en:item.ar,style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800)),
          const SizedBox(height:9),
          Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            for(var j=0;j<labels.length;j++)Expanded(child:Container(margin:EdgeInsetsDirectional.only(end:j==labels.length-1?0:6),padding:const EdgeInsets.all(9),decoration:BoxDecoration(color:theme.colorScheme.surfaceContainerLow,borderRadius:BorderRadius.circular(12)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(snapshot!=null&&j<snapshot.metrics.length?snapshot.metrics[j]??'—':'—',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:22,fontWeight:FontWeight.w800)),
              Text(labels[j],maxLines:2,overflow:TextOverflow.ellipsis,style:theme.textTheme.labelSmall),
            ]))),
          ]),
          const SizedBox(height:10),
          Expanded(child:snapshot==null?EmptyInsightChart(type:item.chart,accent:accent,label:tr('بانتظار بيانات الفترة','Awaiting period data')):MetricChart(visual:MetricVisual.values[item.chart.index],categories:snapshot.categories,series:snapshot.series,emptyLabel:tr('لا قيم متاحة','No available values'),english:widget.english)),
          if(snapshot!=null&&snapshot.summary.isNotEmpty)Padding(padding:const EdgeInsets.only(top:6),child:Text(snapshot.summary,maxLines:2,overflow:TextOverflow.ellipsis,style:theme.textTheme.bodySmall)),
          TextButton.icon(onPressed:()=>widget.onOpen(item.route),icon:const Icon(Icons.arrow_forward_rounded,size:18),label:Text(tr('عرض التفاصيل','View details'))),
        ]));
      })),
      Row(mainAxisAlignment:MainAxisAlignment.center,children:[
        IconButton(tooltip:tr('السابق','Previous'),onPressed:index==0?null:()=>controller.previousPage(duration:const Duration(milliseconds:220),curve:Curves.easeOut),icon:const Icon(Icons.chevron_left)),
        for(var i=0;i<insights.length;i++)AnimatedContainer(duration:const Duration(milliseconds:200),margin:const EdgeInsets.symmetric(horizontal:2),width:i==index?15:6,height:6,decoration:BoxDecoration(color:i==index?theme.colorScheme.primary:theme.colorScheme.outlineVariant,borderRadius:BorderRadius.circular(5))),
        IconButton(tooltip:tr('التالي','Next'),onPressed:index==insights.length-1?null:()=>controller.nextPage(duration:const Duration(milliseconds:220),curve:Curves.easeOut),icon:const Icon(Icons.chevron_right)),
      ]),
      Text(widget.snapshots[index]?.periodLabel.isNotEmpty==true?widget.snapshots[index]!.periodLabel:tr('بانتظار البيانات المصرح بها','Awaiting authorized data'),style:theme.textTheme.labelSmall,textAlign:TextAlign.center),
    ])));
  }
}

/// Empty chart scaffolds only. Nothing here resembles an actual metric series.
class EmptyInsightChart extends StatelessWidget {
  const EmptyInsightChart({super.key,required this.type,required this.accent,required this.label});
  final InsightChartType type;
  final Color accent;
  final String label;
  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    return Container(decoration:BoxDecoration(color:theme.colorScheme.surfaceContainerLowest,borderRadius:BorderRadius.circular(12),border:Border.all(color:theme.colorScheme.outlineVariant)),child:Stack(fit:StackFit.expand,children:[
      CustomPaint(painter:_EmptyChartPainter(type,theme.colorScheme.outlineVariant.withAlpha(105))),
      Center(child:Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:6),decoration:BoxDecoration(color:theme.colorScheme.surface.withAlpha(242),borderRadius:BorderRadius.circular(8)),child:Text(label,textAlign:TextAlign.center,style:theme.textTheme.labelSmall?.copyWith(color:theme.colorScheme.onSurfaceVariant)))),
    ]));
  }
}
class _EmptyChartPainter extends CustomPainter {
  const _EmptyChartPainter(this.type,this.grid);
  final InsightChartType type;
  final Color grid;
  @override void paint(Canvas canvas,Size size){
    if(size.width<20||size.height<20)return;
    final pen=Paint()..color=grid..strokeWidth=1..style=PaintingStyle.stroke;
    final rect=Rect.fromLTRB(14,9,size.width-14,size.height-12);
    if(type==InsightChartType.ring){
      canvas.drawCircle(rect.center,rect.shortestSide*.37,pen..strokeWidth=9);return;
    }
    if(type==InsightChartType.calendar){
      final cell=(rect.width-12)/7;
      final h=(rect.height-8)/3;
      for(var y=0;y<3;y++)for(var x=0;x<7;x++)canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(rect.left+x*cell,rect.top+y*h,cell-3,h-3),const Radius.circular(3)),pen);
      return;
    }
    if(type==InsightChartType.horizontal){
      for(var i=0;i<3;i++)canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(rect.left+6,rect.top+i*rect.height/3,rect.width-12,rect.height/3-7),const Radius.circular(3)),pen);
      return;
    }
    if(type==InsightChartType.steps){
      final w=rect.width/4;
      for(var i=0;i<4;i++)canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(rect.left+w*i+2,rect.center.dy-13,w-4,26),const Radius.circular(4)),pen);
      return;
    }
    canvas.drawLine(rect.bottomLeft,rect.bottomRight,pen);
    for(var i=0;i<4;i++){final y=rect.top+rect.height*i/4;canvas.drawLine(Offset(rect.left,y),Offset(rect.right,y),pen);}
    for(var i=0;i<6;i++){final x=rect.left+rect.width*i/5;canvas.drawLine(Offset(x,rect.bottom),Offset(x,rect.bottom+3),pen);}
  }
  @override bool shouldRepaint(covariant _EmptyChartPainter old)=>old.type!=type||old.grid!=grid;
}
