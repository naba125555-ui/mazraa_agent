import 'package:flutter/material.dart';
import 'brand_art.dart';

class VisitCalendarPreview extends StatefulWidget {
 const VisitCalendarPreview({super.key,required this.english,required this.onSchedule,required this.onVisit});
 final bool english;
 final VoidCallback onSchedule,onVisit;
 @override State<VisitCalendarPreview> createState()=>_VisitCalendarPreviewState();
}
class _VisitCalendarPreviewState extends State<VisitCalendarPreview>{
 DateTime selected=DateTime.now();
 int mode=1;
 String tr(String a,String b)=>widget.english?b:a;
 String date(DateTime d)=>MaterialLocalizations.of(context).formatMediumDate(d);
 DateTime get weekStart=>DateTime(selected.year,selected.month,selected.day-(selected.weekday-1));
 void advance(int delta){
  setState((){
   selected=mode==2?DateTime(selected.year,selected.month+delta,1):DateTime(selected.year,selected.month,selected.day+delta*(mode==1?7:1));
  });
 }
 @override Widget build(BuildContext context){
  final colors=Theme.of(context).colorScheme;
  return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   SegmentedButton<int>(segments:[
    ButtonSegment(value:0,label:Text(tr('يوم','Day'))),
    ButtonSegment(value:1,label:Text(tr('أسبوع','Week'))),
    ButtonSegment(value:2,label:Text(tr('شهر','Month'))),
   ],selected:{mode},onSelectionChanged:(v)=>setState(()=>mode=v.first)),
   const SizedBox(height:12),
   Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
    Row(children:[IconButton(onPressed:()=>advance(-1),icon:const Icon(Icons.arrow_back),tooltip:tr('السابق','Previous')),Expanded(child:Text(mode==1?'${date(weekStart)} – ${date(weekStart.add(const Duration(days:6)))}':date(selected),textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700))),IconButton(onPressed:()=>advance(1),icon:const Icon(Icons.arrow_forward),tooltip:tr('التالي','Next'))]),
    if(mode==2)CalendarDatePicker(key:ValueKey('${selected.year}/${selected.month}'),initialDate:selected,firstDate:DateTime(2000),lastDate:DateTime(2100),onDateChanged:(d)=>setState(()=>selected=d))
    else if(mode==1)Row(children:[for(var i=0;i<7;i++)Expanded(child:Padding(padding:const EdgeInsets.all(2),child:InkWell(borderRadius:BorderRadius.circular(12),onTap:()=>setState(()=>selected=weekStart.add(Duration(days:i))),child:Container(padding:const EdgeInsets.symmetric(vertical:11),decoration:BoxDecoration(borderRadius:BorderRadius.circular(12),color:weekStart.add(Duration(days:i)).day==selected.day?colors.primaryContainer:colors.surfaceContainerLow),child:Column(children:[Text(MaterialLocalizations.of(context).narrowWeekdays[(weekStart.add(Duration(days:i)).weekday)%7],style:Theme.of(context).textTheme.labelSmall),Text('${weekStart.add(Duration(days:i)).day}'),const SizedBox(height:6),const Text('—')])))))]),
    const SizedBox(height:8),Align(alignment:AlignmentDirectional.centerStart,child:Text(date(selected),style:Theme.of(context).textTheme.titleMedium)),
   ]))),
   const SizedBox(height:12),
   Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Text(tr('جدول اليوم المحدد','Selected day agenda'),style:Theme.of(context).textTheme.titleMedium),
    const SizedBox(height:12),for(final h in [8,10,12,14,16])Row(children:[SizedBox(width:70,child:Text(MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay(hour:h,minute:0)))),Expanded(child:Container(height:35,decoration:BoxDecoration(border:Border(bottom:BorderSide(color:colors.outlineVariant)))))]),
    const SizedBox(height:8),Text(tr('لا زيارات محملة؛ الساعات للتخطيط البصري فقط.','No visits loaded; time slots are a layout preview only.')),
   ]))),
   const SizedBox(height:12),FilledButton.icon(onPressed:widget.onSchedule,icon:const Icon(Icons.event_available_outlined),label:Text(tr('معاينة جدولة زيارة','Preview scheduling a visit'))),
   TextButton(onPressed:widget.onVisit,child:Text(tr('معاينة تفاصيل الزيارة','Preview visit details'))),
  ]);
 }
}

class MediaViewerPreview extends StatefulWidget {
 const MediaViewerPreview({super.key,required this.english,required this.onPick});
 final bool english;
 final VoidCallback onPick;
 @override State<MediaViewerPreview> createState()=>_MediaViewerPreviewState();
}
class _MediaViewerPreviewState extends State<MediaViewerPreview>{
 final controller=TransformationController();
 bool sample=false;
 @override void dispose(){controller.dispose();super.dispose();}
 String tr(String a,String b)=>widget.english?b:a;
 @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Text(tr('لا يوجد مرفق مصرح محدد','No authorized attachment selected'),style:Theme.of(context).textTheme.titleMedium),
   const SizedBox(height:6),Text(tr('الصور وPDF الخاصة بالسجل تتطلب تحققًا من الوصول.','Record images and PDFs require access verification.')),
   const SizedBox(height:12),OutlinedButton.icon(onPressed:widget.onPick,icon:const Icon(Icons.attach_file),label:Text(tr('معاينة اختيار المرفق','Preview attachment selection'))),
   TextButton(onPressed:()=>setState(()=>sample=!sample),child:Text(sample?tr('إخفاء عينة الهوية','Hide brand sample'):tr('معاينة التكبير بأصل الهوية','Preview zoom with brand artwork'))),
   if(sample)...[
    Text(tr('صورة عامة من أصول التطبيق وليست مرفقًا طبيًا أو تجاريًا.','Public app artwork, not a clinical or commercial attachment.')),
    const SizedBox(height:8),
    ClipRRect(borderRadius:BorderRadius.circular(16),child:SizedBox(height:230,child:InteractiveViewer(transformationController:controller,minScale:1,maxScale:4,child:Image.asset(BlueprintArt.auction,fit:BoxFit.contain)))),
    Row(mainAxisAlignment:MainAxisAlignment.center,children:[IconButton(tooltip:tr('إعادة التكبير','Reset zoom'),onPressed:()=>controller.value=Matrix4.identity(),icon:const Icon(Icons.restart_alt)),const Icon(Icons.zoom_in_outlined)]),
   ],
  ]))),
 ]);
}
