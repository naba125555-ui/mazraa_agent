import 'package:flutter/material.dart';
import 'locale_labels.dart';

/// Local input primitives for the design branch. Never performs server writes.
class BlueprintInput extends StatefulWidget {
  const BlueprintInput({super.key,required this.label,required this.onChanged,this.value='',this.english=false});
  final String label,value;final bool english;final ValueChanged<String> onChanged;
  @override State<BlueprintInput> createState()=>_BlueprintInputState();
}
class _BlueprintInputState extends State<BlueprintInput>{
  late final TextEditingController controller;
  bool hidden=true;
  @override void initState(){super.initState();controller=TextEditingController(text:widget.value);}
  @override void didUpdateWidget(covariant BlueprintInput oldWidget){super.didUpdateWidget(oldWidget);if(oldWidget.value!=widget.value&&controller.text!=widget.value)controller.text=widget.value;}
  @override void dispose(){controller.dispose();super.dispose();}
  bool get isDateTime=>const {'البداية','النهاية','موعد البداية','موعد النهاية'}.contains(widget.label);
  bool get isDate=>const {'التاريخ','من تاريخ','إلى تاريخ','تاريخ الميلاد','تاريخ الإنتاج','الصلاحية','تاريخ الصلاحية','تاريخ اللقطة'}.contains(widget.label);
  bool get isTime=>const {'الوقت','وقت الوصول'}.contains(widget.label);
  bool get isNumber=>const {'الكمية','السعر','سعر البداية','زيادة المزايدة','المبلغ','التكلفة','الوزن','الخصم','نسبة الخصم','الرصيد','العد الفعلي','الفعلي','المتوقع','الفرق','الحد الأدنى','الضمان','درجة الحرارة','خط العرض','خط الطول','مدة الصلاحية','الكمية المستلمة','الكمية المقبولة','الكمية المتأثرة','القيمة'}.contains(widget.label);
  bool get isPassword=>widget.label.contains('كلمة المرور');
  bool get isLong=>RegExp('الوصف|ملاحظ|التشخيص|التوصيات|الملخص|التعليمات|العلاج|النص|الأعراض|الشروط|السبب|الجرعة|الفحص|النتائج').hasMatch(widget.label);
  String tr(String a,String b)=>widget.english?b:a;
  String formatDate(DateTime d)=>'${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
  Future<void> choose() async {
    String? value;
    if(isTime){
      final t=await showTimePicker(context:context,initialTime:TimeOfDay.now());
      if(t!=null)value='${t.hour.toString().padLeft(2,'0')}:${t.minute.toString().padLeft(2,'0')}';
    } else {
      final now=DateTime.now();
      final current=DateTime.tryParse(controller.text);
      final initial=current!=null&&current.year>=1900&&current.year<=2100?current:now;
      final d=await showDatePicker(context:context,initialDate:initial,firstDate:DateTime(1900),lastDate:DateTime(2100,12,31));
      if(d==null||!mounted)return;
      if(isDateTime){
        final t=await showTimePicker(context:context,initialTime:TimeOfDay.now());
        if(t==null||!mounted)return;
        value='${formatDate(d)}T${t.hour.toString().padLeft(2,'0')}:${t.minute.toString().padLeft(2,'0')}';
      }else{value=formatDate(d);}
    }
    if(!mounted||value==null)return;
    controller.text=value;widget.onChanged(value);
  }
  @override Widget build(BuildContext context)=>TextFormField(
    controller:controller,onChanged:widget.onChanged,obscureText:isPassword&&hidden,readOnly:isDate||isTime||isDateTime,onTap:isDate||isTime||isDateTime?choose:null,
    keyboardType:isNumber?const TextInputType.numberWithOptions(decimal:true,signed:true):widget.label.contains('البريد')?TextInputType.emailAddress:isLong?TextInputType.multiline:TextInputType.text,
    maxLines:isPassword?1:isLong?3:1,
    decoration:InputDecoration(labelText:uiText(widget.label,widget.english),alignLabelWithHint:isLong,prefixIcon:widget.label.contains('البحث')?const Icon(Icons.search):null,
      suffixIcon:isDate||isTime||isDateTime?Icon(isTime?Icons.schedule_outlined:Icons.calendar_today_outlined):isPassword?IconButton(onPressed:()=>setState(()=>hidden=!hidden),icon:Icon(hidden?Icons.visibility_outlined:Icons.visibility_off_outlined),tooltip:tr('إظهار أو إخفاء','Show or hide')):null),
  );
}
