import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import '../presentation/features/home_insights_data.dart';

const _green=Color(0xff1f6e43), _blue=Color(0xff2a6f97), _amber=Color(0xffc9772b);
const _palette=[_green,_blue,_amber,Color(0xff7553a0),Color(0xff607d8b)];
String _n(num? v)=>v==null?'—':NumberFormat('#,##0.##','en').format(v);
String _tr(bool ar,String a,String e)=>ar?a:e;

/// All shapes encode returned values. No example trends or fabricated percentages.
class InsightVisualPage extends StatelessWidget {
 const InsightVisualPage({super.key,required this.kind,required this.snapshot,required this.arabic,required this.onDetails});
 final InsightKind kind; final InsightSnapshot snapshot; final bool arabic; final VoidCallback onDetails;
 @override Widget build(BuildContext context){
  final v=snapshot, overview=kind==InsightKind.overview;
  final values=<InsightValue>[
   if(v.headline!=null)InsightValue(v.headlineAr,v.headlineEn,v.headline,unitAr:v.currency??'',unitEn:v.currency??''),
   ...v.values.where((x)=>v.headline==null||x.en!=v.headlineEn),
  ].take(4).toList();
  if(values.isEmpty)return Center(child:Text(_tr(arabic,'لا توجد مؤشرات متاحة','No available metrics')));
  if(overview){
   final assigned=v.values.where((x)=>x.en=='New referrals').firstOrNull?.value;
   final active=v.values.where((x)=>x.en=='Active cases').firstOrNull?.value;
   final total=assigned!=null&&active!=null&&assigned.isFinite&&active.isFinite&&assigned>=0&&active>=0?assigned+active:null;
   return Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    for(final value in values)Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:_MetricCard(
     value:value,arabic:arabic,tint:switch(value.en){'Active cases'=>_blue,'Pending proposals'=>_amber,_=>_green},
     icon:switch(value.en){'New referrals'=>Icons.person_add_alt_1_outlined,'Active cases'=>Icons.monitor_heart_outlined,'Pending proposals'=>Icons.layers_outlined,_=>Icons.calendar_today_outlined},
     ratio:total!=null&&total>0&&const ['New referrals','Active cases'].contains(value.en)?value.value!/total:null,
     showGraphic:true,onTap:onDetails))),
   ]);
  }
  return Column(children:[
   Expanded(flex:4,child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    for(var i=0;i<values.length;i++)Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:_MetricCard(value:values[i],arabic:arabic,tint:_palette[i],icon:kind.icon,onTap:onDetails))),
   ])),
   const SizedBox(height:6),
   Expanded(flex:5,child:Material(color:Theme.of(context).colorScheme.surface,borderRadius:BorderRadius.circular(12),child:InkWell(borderRadius:BorderRadius.circular(12),onTap:onDetails,child:Padding(padding:const EdgeInsets.all(6),child:InsightDataChart(kind:kind,snapshot:v,arabic:arabic))))),
   Row(children:[Expanded(child:Text(v.period(arabic),maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.bodySmall)),TextButton(style:TextButton.styleFrom(minimumSize:const Size(0,28),padding:const EdgeInsets.symmetric(horizontal:6),tapTargetSize:MaterialTapTargetSize.shrinkWrap),onPressed:onDetails,child:Text(_tr(arabic,'التفاصيل','Details'),style:const TextStyle(fontSize:11)))]),
  ]);
 }
}

class _MetricCard extends StatelessWidget {
 const _MetricCard({required this.value,required this.arabic,required this.tint,required this.icon,required this.onTap,this.ratio,this.showGraphic=false});
 final InsightValue value;final bool arabic,showGraphic;final Color tint;final IconData icon;final VoidCallback onTap;final double? ratio;
 @override Widget build(BuildContext c){
  final scheme=Theme.of(c).colorScheme;
  final dark=Theme.of(c).brightness==Brightness.dark;
  final accent=dark?Color.lerp(tint,Colors.white,.45)!:tint;
  return Material(color:Color.alphaBlend(tint.withValues(alpha:dark ? .22 : .08),scheme.surface),borderRadius:BorderRadius.circular(13),elevation:1,shadowColor:const Color(0x16000000),child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(13),child:Padding(padding:const EdgeInsets.all(5),child:LayoutBuilder(builder:(context,box)=>Center(child:FittedBox(fit:BoxFit.scaleDown,child:SizedBox(width:box.maxWidth,child:Column(mainAxisSize:MainAxisSize.min,mainAxisAlignment:MainAxisAlignment.center,children:[
   Icon(icon,size:showGraphic?22:17,color:accent),
   const SizedBox(height:2),
   Text(value.label(arabic),textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:10,fontWeight:FontWeight.w700,color:scheme.onSurface)),
   FittedBox(fit:BoxFit.scaleDown,child:Text(_n(value.value),style:TextStyle(fontSize:22,fontWeight:FontWeight.w800,color:scheme.onSurface))),
   if(value.unit(arabic).isNotEmpty)Text(value.unit(arabic),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:10)),
   if(showGraphic)...[
    const SizedBox(height:4),
    if(ratio!=null)...[
     Semantics(label:_tr(arabic,'نسبة من الحالات المسندة والنشطة','Share of assigned and active cases'),value:'${(ratio!*100).round()}%',child:SizedBox(width:39,height:39,child:Stack(alignment:Alignment.center,children:[
      SizedBox.expand(child:CircularProgressIndicator(value:ratio,strokeWidth:5,backgroundColor:accent.withValues(alpha:.15),valueColor:AlwaysStoppedAnimation(accent),strokeCap:StrokeCap.round)),
      Text('${(ratio!*100).round()}%',style:const TextStyle(fontSize:10,fontWeight:FontWeight.w700)),
     ]))),
     Text(_tr(arabic,'المسندة والنشطة','Assigned + active'),textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:9)),
    ]else...[
     _CountMarks(value:value.value,color:accent),
     Text(_tr(arabic,'العدد الحالي','Current count'),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:9)),
    ],
   ],
  ]))))))));
 }
}

/// One mark per item, up to six, with a visible remainder. No denominator.
class _CountMarks extends StatelessWidget{
 const _CountMarks({required this.value,required this.color});
 final double? value;final Color color;
 @override Widget build(BuildContext c){
  if(value==null||!value!.isFinite||value!<0||value!%1!=0)return const SizedBox(height:39,child:Center(child:Text('—')));
  final n=value!.toInt(),shown=math.min(n,6);
  return SizedBox(height:39,child:Center(child:Wrap(alignment:WrapAlignment.center,spacing:3,runSpacing:3,children:[
   if(n==0)Icon(Icons.remove,size:18,color:color),
   for(var i=0;i<shown;i++)Container(width:8,height:8,decoration:BoxDecoration(color:color,borderRadius:BorderRadius.circular(3))),
   if(n>shown)Text('+${n-shown}',style:TextStyle(fontSize:10,fontWeight:FontWeight.w700,color:color)),
  ])));
 }
}

class InsightDataChart extends StatelessWidget {
 const InsightDataChart({super.key,required this.kind,required this.snapshot,required this.arabic});
 final InsightKind kind;final InsightSnapshot snapshot;final bool arabic;
 @override Widget build(BuildContext c){
  final v=snapshot,scheme=Theme.of(c).colorScheme;
  final series=v.series;
  if(series.isNotEmpty&&series.every((x)=>x.isFinite)&&v.secondary.every((x)=>x.isFinite)){
   final first=switch(kind){InsightKind.sales=>_tr(arabic,'المبيعات','Sales'),InsightKind.finance=>_tr(arabic,'التحصيل','Inflow'),_=>_tr(arabic,'الزيارات المكتملة','Completed visits')};
   final second=kind==InsightKind.finance?_tr(arabic,'الصرف','Outflow'):_tr(arabic,'المرتجعات','Returns');
   final all=[...series,...v.secondary];
   final low=all.fold<double>(0,math.min),high=all.fold<double>(0,math.max);
   return Column(key:const ValueKey('insight-time-chart'),crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Row(children:[Expanded(child:_Legend(color:_green,label:first)),if(v.secondary.isNotEmpty)Expanded(child:_Legend(color:_amber,label:second)),Text(v.currency??'',style:Theme.of(c).textTheme.bodySmall)]),
    Expanded(child:Row(textDirection:TextDirection.ltr,children:[
     SizedBox(width:36,child:Column(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text(_n(high),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:9)),if(low<0)Text(_n(low),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:9))else const Text('0',style:TextStyle(fontSize:9))])),
     Expanded(child:Semantics(label:_tr(arabic,'الرسم الزمني من السيرفر','Server time series'),child:CustomPaint(painter:_SeriesPainter(series,v.secondary,scheme.outline,kind==InsightKind.field),child:const SizedBox.expand()))),
    ])),
    if(v.days.isNotEmpty)Row(textDirection:TextDirection.ltr,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text(v.days.first,style:const TextStyle(fontSize:9)),if(v.days.length>1)Text(v.days.last,style:const TextStyle(fontSize:9))]),
   ]);
  }
  final parts=v.parts.where((x)=>x.value!=null&&x.value!.isFinite&&x.value!>=0).toList();
  if(parts.isNotEmpty){
   // Separate bars, not a pie: inventory categories may overlap.
   final max=parts.fold<double>(0,(m,x)=>math.max(m,x.value!));
   final shown=parts.take(4).toList();
   return Column(key:const ValueKey('insight-breakdown-chart'),crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Text(kind==InsightKind.clinic?_tr(arabic,'حالات أُنشئت خلال الفترة حسب حالتها الحالية','Cases created in period by current status'):_tr(arabic,'توزيع الأعداد','Count breakdown'),maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(c).textTheme.bodySmall),
    for(var i=0;i<shown.length;i++)Expanded(child:Row(children:[
     Expanded(flex:3,child:Text(shown[i].label(arabic),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:10))),
     Expanded(flex:4,child:ClipRRect(borderRadius:BorderRadius.circular(4),child:LinearProgressIndicator(value:max==0?0:shown[i].value!/max,minHeight:7,backgroundColor:scheme.outline.withValues(alpha:.20),valueColor:AlwaysStoppedAnimation(_palette[i])))),
     SizedBox(width:35,child:Text(_n(shown[i].value),textAlign:TextAlign.end,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:10,fontWeight:FontWeight.w700))),
    ])),
   ]);
  }
  return Center(child:Text(_tr(arabic,'لا تتوفر سلسلة زمنية لهذا المؤشر','No time series for this indicator'),textAlign:TextAlign.center,style:Theme.of(c).textTheme.bodySmall));
 }
}

class _Legend extends StatelessWidget{
 const _Legend({required this.color,required this.label});final Color color;final String label;
 @override Widget build(BuildContext c)=>Row(children:[Container(width:8,height:8,decoration:BoxDecoration(color:color,shape:BoxShape.circle)),const SizedBox(width:4),Expanded(child:Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:10)))]);
}

class _SeriesPainter extends CustomPainter{
 _SeriesPainter(this.primary,this.secondary,this.grid,this.bars);
 final List<double> primary,secondary;final Color grid;final bool bars;
 @override void paint(Canvas canvas,Size size){
  if(size.width<=0||size.height<=0)return;
  final all=[...primary,...secondary];
  final min=all.fold<double>(0,math.min),max=all.fold<double>(0,math.max),span=max-min;
  final h=math.max(1.0,size.height-8),w=math.max(1.0,size.width-8);
  double y(double v)=>4+(span==0?h:(max-v)/span*h);
  for(var i=0;i<=3;i++){
   final dy=4+h*i/3;canvas.drawLine(Offset(4,dy),Offset(4+w,dy),Paint()..color=grid.withValues(alpha:.35)..strokeWidth=.7);
  }
  final zero=y(0);
  canvas.drawLine(Offset(4,zero),Offset(4+w,zero),Paint()..color=grid..strokeWidth=.8);
  final count=math.max(primary.length,secondary.length);
  double x(int i)=>4+(count==1?w/2:w*i/(count-1));
  if(bars){
   final width=w/math.max(1,count)*.55;
   for(var i=0;i<primary.length;i++){
    final xx=4+w*(i+.5)/count,yy=y(primary[i]);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(xx-width/2,math.min(yy,zero),xx+width/2,math.max(yy,zero)),const Radius.circular(2)),Paint()..color=_green);
   }
   return;
  }
  void line(List<double> values,Color color,bool shade){
   if(values.isEmpty)return;
   final path=Path()..moveTo(x(0),y(values.first));
   for(var i=1;i<values.length;i++)path.lineTo(x(i),y(values[i]));
   if(shade&&values.length>1){
    final fill=Path.from(path)..lineTo(x(values.length-1),zero)..lineTo(x(0),zero)..close();
    canvas.drawPath(fill,Paint()..shader=LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[color.withValues(alpha:.24),color.withValues(alpha:.02)]).createShader(Offset.zero&size));
   }
   canvas.drawPath(path,Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=1.8..strokeJoin=StrokeJoin.round);
   if(values.length<=14)for(var i=0;i<values.length;i++)canvas.drawCircle(Offset(x(i),y(values[i])),2.2,Paint()..color=color);
  }
  line(primary,_green,true);line(secondary,_amber,false);
 }
 @override bool shouldRepaint(covariant _SeriesPainter old)=>old.primary!=primary||old.secondary!=secondary||old.grid!=grid||old.bars!=bars;
}
