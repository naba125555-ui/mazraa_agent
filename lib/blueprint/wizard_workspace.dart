import 'package:flutter/material.dart';
import 'catalog.dart';
import 'overlays.dart';
import 'locale_labels.dart';
import 'inputs.dart';

class WizardStage {
 const WizardStage(this.ar,this.en,this.descriptionAr,this.descriptionEn,this.fields,{this.sheets=const [],this.links=const [],this.requiredFields=const []});
 final String ar,en,descriptionAr,descriptionEn;
 final List<String> fields,sheets,links,requiredFields;
}
const wizardStages=<String,List<WizardStage>>{
 'A04':[
  WizardStage('المعلومات','Information','حدد عنوان المزاد ووصفه وشروطه ونطاق المخزون.','Set the auction title, description, terms and stock scope.',['العنوان','الوصف','الشروط'],sheets:['BS02'],requiredFields:['العنوان']),
  WizardStage('المعروضات','Lots','اختر من الحيوانات والمنتجات المؤهلة، أو سجل حيوانًا أو ارفع مقترح منتج.','Choose eligible animals or products, register an animal or propose a product.',[],sheets:['BS49'],links:['A05','A07','B34']),
  WizardStage('الأسعار والصور','Pricing & photos','تُسعّر كل قطعة على حدة، وتُرفق الصور المصرح بها.','Price each lot separately and attach authorized photos.',[],sheets:['BS50','BS07'],links:['A05']),
  WizardStage('الجدولة','Schedule','حدد البداية والنهاية والضمان والعملة.','Set the start, end, guarantee and currency.',[],sheets:['BS51']),
  WizardStage('المراجعة','Review','راجع المسودة قبل إرسالها؛ الإرسال لا يعني النشر.','Review the draft before submission; submission does not publish it.',[]),
 ],
 'V11':[
  WizardStage('الحالة والتشخيص','Case & diagnosis','تُربط الوصفة بحالة مؤهلة وطبيب مخول.','The prescription must belong to an eligible case and authorized doctor.',['التشخيص','التحذيرات']),
  WizardStage('الأدوية','Medicines','اختيار الدواء من السجل المصرح به وإدخال كل بند على حدة.','Select medicines from authorized records and enter each line separately.',[],sheets:['BS62','BS63']),
  WizardStage('التعليمات والصلاحية','Instructions & validity','سجل التعليمات ومدة الصلاحية؛ لا تُنشئ جرعة افتراضية.','Record instructions and validity; never fabricate a dose.',['التعليمات'],sheets:['BS64']),
  WizardStage('المراجعة','Review','راجع الوصفة والتحذيرات قبل معاينة الإصدار.','Review prescription and warnings before previewing issuance.',[]),
 ],
 'V18':[
  WizardStage('بيانات الزيارة','Visit details','حدد الحيوان أو المجموعة المرتبطة بالزيارة.','Identify the animal or group associated with the visit.',[],sheets:['BS71']),
  WizardStage('الفحص','Examination','سجل الأعراض ونتائج الفحص وأرفق المستندات عند الحاجة.','Record symptoms and examination findings and attach evidence when needed.',['الأعراض','الفحص','النتائج'],sheets:['BS69','BS58']),
  WizardStage('النتائج','Findings','سجل التقييم والتشخيص والعلاج والتوصيات دون افتراض قيم.','Record assessment, diagnosis, treatment and recommendations without assumed values.',['التشخيص','العلاج','التوصيات'],links:['V11']),
  WizardStage('المراجعة','Review','راجع التقرير قبل إكمال الزيارة؛ تظل المعاينة محلية.','Review the report before completing the visit; preview remains local.',[]),
 ],
};

class WizardWorkspace extends StatelessWidget{
 const WizardWorkspace({super.key,required this.id,required this.index,required this.english,required this.accent,required this.values,required this.onStep,required this.onSheet,required this.onOpen,required this.onConfirm});
 final String id;final int index;final bool english;final Color accent;final Map<String,String> values;
 final ValueChanged<int> onStep;final ValueChanged<String> onSheet,onOpen,onConfirm;
 String tr(String a,String e)=>english?e:a;
 @override Widget build(BuildContext context){
  final stages=wizardStages[id]!;
  final stage=stages[index];
  final theme=Theme.of(context);
  final finalStep=index==stages.length-1;
  return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Row(children:[
    for(var i=0;i<stages.length;i++)Expanded(child:Padding(padding:const EdgeInsetsDirectional.only(end:4),child:Column(children:[
     CircleAvatar(radius:14,backgroundColor:i<=index?theme.colorScheme.primary:theme.colorScheme.surfaceContainerHighest,foregroundColor:i<=index?theme.colorScheme.onPrimary:theme.colorScheme.onSurfaceVariant,child:Text('${i+1}',style:const TextStyle(fontSize:12))),
     const SizedBox(height:4),
     Text(english?stages[i].en:stages[i].ar,textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:theme.textTheme.labelSmall),
    ]))),
   ]),
   const SizedBox(height:12),LinearProgressIndicator(value:(index+1)/stages.length,borderRadius:BorderRadius.circular(8)),
   const SizedBox(height:14),
   Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Text(english?stage.en:stage.ar,style:theme.textTheme.titleLarge),
    const SizedBox(height:7),Text(english?stage.descriptionEn:stage.descriptionAr),
    const SizedBox(height:14),
    for(final f in stage.fields)Padding(padding:const EdgeInsets.only(bottom:10),child:BlueprintInput(key:ValueKey(f),label:f,value:values[f]??'',english:english,onChanged:(v)=>values[f]=v)),
    for(final s in stage.sheets)Padding(padding:const EdgeInsets.only(bottom:8),child:OutlinedButton.icon(onPressed:()=>onSheet(s),icon:const Icon(Icons.expand_more),label:Text(uiText(blueprintSheets[s]!.title,english)))),
    for(final l in stage.links)Padding(padding:const EdgeInsets.only(bottom:8),child:ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.open_in_new,color:accent),title:Text(blueprintById[l]!.title(english)),trailing:const Icon(Icons.chevron_right),onTap:()=>onOpen(l))),
    if(finalStep)...[
     for(final prev in stages.take(stages.length-1))...[
      const Divider(),
      Text(english?prev.en:prev.ar,style:theme.textTheme.titleMedium),
      for(final f in prev.fields)ListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text(uiText(f,english)),subtitle:Text(values[f]?.trim().isNotEmpty==true?values[f]!:'—')),
      for(final s in prev.sheets)ListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text(uiText(blueprintSheets[s]!.title,english)),subtitle:Text(tr('السجلات والاختيارات الفعلية غير محملة','Actual records and selections not loaded'))),
     ],
     const SizedBox(height:8),
     Text(tr('المراجعة تعرض المدخلات المحلية فقط ولا تثبت أهلية أو حجزًا أو ترخيصًا.','Review shows local inputs only and proves no eligibility, reservation or license.'),style:theme.textTheme.labelSmall),
    ],
   ]))),
   const SizedBox(height:14),
   Row(children:[
    Expanded(child:OutlinedButton(onPressed:index==0?null:()=>onStep(index-1),child:Text(tr('السابق','Back')))),
    const SizedBox(width:8),
    Expanded(child:FilledButton(onPressed:finalStep?()=>onConfirm(id=='A04'?'D19':id=='V11'?'D27':'D33'):(){
     if(stage.requiredFields.any((f)=>values[f]?.trim().isNotEmpty!=true)){
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tr('أكمل الحقول الأساسية قبل المتابعة','Complete the basic fields before continuing'))));
      return;
     }
     onStep(index+1);
    },child:Text(finalStep?tr('معاينة التأكيد','Preview confirmation'):tr('التالي','Next')))),
   ]),
   if(finalStep)TextButton(onPressed:()=>onOpen(id=='A04'?'A03':id=='V11'?'V12':'V17'),child:Text(tr('معاينة وجهة النتيجة دون تنفيذ','Preview result destination without execution'))),
  ]);
 }
}
