import 'package:flutter/material.dart';
import 'inputs.dart';
import 'overlays.dart';
import 'locale_labels.dart';

/// Explicit local preview semantics for selection, record display and data entry.
/// No actual identity, approval, permission or catalog value is fabricated.
class SheetFields extends StatefulWidget {
 const SheetFields({super.key,required this.spec,required this.draft,required this.english,required this.onChoice});
 final SheetSpec spec;
 final Map<String,String> draft;
 final bool english;
 final ValueChanged<String> onChoice;
 @override State<SheetFields> createState()=>_SheetFieldsState();
}
class _SheetFieldsState extends State<SheetFields> {
 String tr(String a,String b)=>widget.english?b:a;
 String get id=>widget.spec.id;
 String keyFor(String f)=>'$id/$f';
 String? get selected=>widget.draft[keyFor('selection')];
 final single=<String,List<String>>{
   'BS01':['العربية','English'],
   'BS04':['متاح','غير متاح'],
   'BS08':['فاتح','داكن','حسب النظام'],
   'BS45':['منتج','شراء','تحسين'],
   'BS49':['حيوان موجود','منتج موجود','حيوان جديد','اقتراح منتج'],
   'BS61':['خاصة','مشتركة مع العميل'],
 };
 final optionFields=<String,List<String>>{
   'BS03/الفترة':['اليوم','آخر 7 أيام','آخر 30 يومًا','فترة مخصصة'],
   'BS05/الترتيب':['الأحدث','الأقدم'],
   'BS12/القرار':['موافقة','رفض','طلب تعديل'],
   'BS18/طريقة الدفع':['نقدي','آجل','جزئي','محفظة بموافقة العميل','تحويل بنكي'],
   'BS28/نوع السبب':['تلف','نقص','خطأ','سبب آخر'],
   'BS31/الطريقة':['نقدي','تحويل بنكي'],
   'BS51/العملة':['YER','SAR','USD'],
   'BS13/نوع الرمز':['باركود','QR'],
   'BS56/الأولوية':['عادية','مرتفعة','عاجلة'],
   'BS60/الخصوصية':['خاصة','مشتركة مع العميل'],
 };
 final referenceFields=<String,Set<String>>{
   'BS02':{'المؤسسة','المخزن','التفويض','الصندوق'},
   'BS14':{'المنتج','المتغير','الدفعة'},
   'BS16':{'البحث عن العميل'},
   'BS22':{'الدفعة'},
   'BS24':{'المخزن المصدر','المخزن الوجهة'},
   'BS25':{'الصنف','المتغير'},
   'BS30':{'البحث عن المورد'},
   'BS31':{'الطرف','المستند','العملة'},
   'BS34':{'الصندوق','العملة'},
   'BS40':{'النقطة'},
   'BS53':{'المعروض'},
   'BS54':{'النوع','السلالة'},
   'BS62':{'البحث عن الدواء','المتغير'},
   'BS63':{'الدواء'},
   'BS71':{'الحيوان أو المجموعة'},
   'BS74':{'الدفعة'},
   'BS73':{'الدفعة'},
   'BS42':{'الرف'},
 };
 final readOnlyFields=<String,Set<String>>{
   'BS02':{'الأهلية'},
   'BS14':{'الصلاحية','الرصيد','السعر'},
   'BS15':{'الوحدة','الحد المسموح'},
   'BS31':{'المبلغ المستحق'},
   'BS17':{'الحد المسموح'},
   'BS18':{'العملة'},
   'BS23':{'حالة المراجعة'},
   'BS27':{'المتوقع','الفرق'},
   'BS29':{'الرصيد المتوقع','الفرق'},
   'BS34':{'الرصيد المسجل'},
   'BS35':{'المتوقع','الفرق'},
   'BS39':{'المبلغ','العملة'},
   'BS40':{'العنوان','ساعات العمل'},
   'BS42':{'مرجع الطلب'},
   'BS44':{'عدد المحاولات','المهلة'},
   'BS62':{'اشتراط الفحص'},
   'BS66':{'الترخيص'},
   'BS71':{'الأهلية'},
 };
 Widget readLine(String field)=>Padding(padding:const EdgeInsets.symmetric(vertical:9),child:Row(children:[Expanded(child:Text(uiText(field,widget.english))),const SizedBox(width:12),const Text('—',style:TextStyle(fontWeight:FontWeight.w700))]));
 Widget pickReference(String field)=>Padding(padding:const EdgeInsets.only(bottom:9),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Text(uiText(field,widget.english),style:Theme.of(context).textTheme.labelLarge),
   const SizedBox(height:5),
   TextField(onChanged:(v)=>widget.draft[keyFor('بحث: $field')]=v,decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:tr('بحث في السجلات المصرح بها','Search authorized records'))),
   Padding(padding:const EdgeInsets.only(top:6),child:Text(tr('لا سجلات محملة؛ لا يمكن تحديد قيمة فعلية.','No records loaded; no actual value can be selected.'),style:Theme.of(context).textTheme.bodySmall)),
 ]));
 Widget chips(String field,List<String> options)=>Padding(padding:const EdgeInsets.only(bottom:11),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Text(uiText(field,widget.english),style:Theme.of(context).textTheme.labelLarge),const SizedBox(height:7),
   Wrap(spacing:7,runSpacing:6,children:[for(final option in options)ChoiceChip(label:Text(uiText(option,widget.english)),selected:widget.draft[keyFor(field)]==option,onSelected:(v)=>setState((){if(v){widget.draft[keyFor(field)]=option;}else{widget.draft.remove(keyFor(field));}}))]),
 ]));
 Widget input(String field)=>Padding(padding:const EdgeInsets.only(bottom:11),child:BlueprintInput(label:field,value:widget.draft[keyFor(field)]??'',english:widget.english,onChanged:(v)=>widget.draft[keyFor(field)]=v));
 Widget field(String f){
   if(widget.spec.readOnly||readOnlyFields[id]?.contains(f)==true)return readLine(f);
   if(referenceFields[id]?.contains(f)==true)return pickReference(f);
   final options=optionFields[keyFor(f)];
   if(options!=null)return chips(f,options);
   if(id=='BS09'||(const ['BS13','BS39','BS44','BS66'].contains(id)&&f.contains('رمز')))return readLine(f);
   return input(f);
 }
 @override Widget build(BuildContext context){
   if(id!='BS04'&&single.containsKey(id))return Column(children:[for(final opt in single[id]!)RadioListTile<String>(title:Text(uiText(opt,widget.english)),value:opt,groupValue:selected,onChanged:(v){if(v==null)return;setState(()=>widget.draft[keyFor('selection')]=v);widget.onChoice(v);})]);
   if(id=='BS07'||id=='BS58')return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     for(final source in [(Icons.photo_camera_outlined,tr('الكاميرا','Camera')),(Icons.photo_library_outlined,tr('معرض الصور','Gallery')),(Icons.attach_file,tr('ملف','File'))])
       ListTile(leading:Icon(source.$1),title:Text(source.$2),subtitle:Text(tr('يُفعّل عند اختبار الأذونات والمرفقات','Enabled when media permissions and attachments are tested')),onTap:()=>setState(()=>widget.draft[keyFor('مصدر المعاينة')]=source.$2),trailing:widget.draft[keyFor('مصدر المعاينة')]==source.$2?const Icon(Icons.check_circle_outline):null),
     if(id=='BS58')input('الوصف'),
   ]);
   if(id=='BS04')return Column(children:[Text(tr('يحدد التوفر استقبال الإحالات الجديدة، وليس إغلاق الحالات الحالية.','Availability affects new referrals, not closure of current cases.')),for(final opt in single[id]!)RadioListTile<String>(title:Text(uiText(opt,widget.english)),value:opt,groupValue:selected,onChanged:(v){if(v!=null)widget.onChoice(v);})]);
   if(id=='BS72')return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[chips('النتيجة',['إعطاء','تأجيل','استبعاد']),input('السبب')]);
   if(id=='BS09')return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     for(final f in widget.spec.fields)readLine(f),
     Text(tr('لا تدخل كلمات مرور حقيقية في نسخة المعاينة.','Do not enter real passwords in the design preview.')),
   ]);
   return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[if(const ['BS13','BS39','BS44','BS66'].contains(id))Padding(padding:const EdgeInsets.only(bottom:10),child:Text(tr('لا تدخل رمزًا حقيقيًا في نسخة التصميم؛ يُفعّل الإدخال عند الربط الآمن.','Do not enter a real code in the design preview; input requires secure integration.'))),...widget.spec.fields.map(field)]);
 }
}
