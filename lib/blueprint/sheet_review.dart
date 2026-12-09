import 'package:flutter/material.dart';
import 'overlays.dart';

/// Format checks for local design drafts, not business or server validation.
/// No actual quantity, monetary, date, or clinical limit is inferred.
String? validateSheetDraft(String id,Map<String,String> values,bool english){
 String tr(String a,String b)=>english?b:a;
 String v(String f)=>(values['$id/$f']??'').trim();
 String digits(String s){
  const ar='٠١٢٣٤٥٦٧٨٩',fa='۰۱۲۳۴۵۶۷۸۹';
  for(var i=0;i<10;i++){s=s.replaceAll(ar[i],'$i').replaceAll(fa[i],'$i');}
  return s.replaceAll('٫','.');
 }
 double? number(String f)=>double.tryParse(digits(v(f)));
 for(final f in const ['الكمية','الكمية المستلمة','الكمية المقبولة','المبلغ','التكلفة','سعر البداية','الحد الأدنى','زيادة المزايدة','الضمان','العد الفعلي','الفعلي','مدة الصلاحية','نسبة الخصم']){
  if(!blueprintSheets[id]!.fields.contains(f)||v(f).isEmpty)continue;
  final n=number(f);
  if(n==null||!n.isFinite||n<0)return tr('تحقق من صيغة القيمة العددية؛ لا تقبل قيمة سالبة هنا.','Use a valid non-negative number here.');
  if(f=='نسبة الخصم'&&n>100)return tr('النسبة بين 0 و100؛ الحد المسموح يحدده السيرفر.','Percentage must be 0–100; server policy sets the permitted limit.');
 }
 if(id=='BS51'||id=='BS03'){
  final first=v(id=='BS51'?'البداية':'من تاريخ');
  final last=v(id=='BS51'?'النهاية':'إلى تاريخ');
  if(first.isNotEmpty&&last.isNotEmpty){
   final a=DateTime.tryParse(first),b=DateTime.tryParse(last);
   if(a==null||b==null||b.isBefore(a)||(id=='BS51'&&a==b))return tr('راجع ترتيب البداية والنهاية.','Check the start and end order.');
  }
 }
 if(id=='BS67'){
  for(final f in ['خط العرض','خط الطول']){
   if(v(f).isEmpty)continue;
   final n=number(f),limit=f=='خط العرض'?90:180;
   if(n==null||!n.isFinite||n.abs()>limit)return tr('الإحداثيات خارج المدى الصحيح.','Coordinates are outside the valid range.');
  }
 }
 return null;
}
class LocationLayoutPreview extends StatelessWidget{
 const LocationLayoutPreview({super.key,required this.english,required this.onEdit});
 final bool english;
 final VoidCallback onEdit;
 String tr(String a,String b)=>english?b:a;
 @override Widget build(BuildContext context){
  final colors=Theme.of(context).colorScheme;
  return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Text(tr('موقع الزيارة أو المهمة','Visit or task location'),style:Theme.of(context).textTheme.titleMedium),
   const SizedBox(height:10),
   Container(height:110,decoration:BoxDecoration(color:colors.surfaceContainerLow,borderRadius:BorderRadius.circular(14)),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
    Icon(Icons.location_off_outlined,size:32,color:colors.onSurfaceVariant),
    const SizedBox(height:6),Text(tr('لم تُحمّل إحداثيات مصرح بها','No authorized coordinates loaded'),textAlign:TextAlign.center),
   ])),
   const SizedBox(height:8),
   OutlinedButton.icon(onPressed:onEdit,icon:const Icon(Icons.edit_location_alt_outlined),label:Text(tr('معاينة نموذج الموقع','Preview location form'))),
   OutlinedButton.icon(onPressed:null,icon:const Icon(Icons.map_outlined),label:Text(tr('فتح في الخرائط','Open in maps'))),
   Text(tr('لا طلب إذن الموقع ولا فتح خريطة قبل تحديد سجل مصرح به.','No location permission or map launch before an authorized record is selected.'),style:Theme.of(context).textTheme.labelSmall),
  ])));
 }
}
