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
  bool get isDate=>RegExp('تاريخ|موعد|صلاحية|البداية|النهاية').hasMatch(widget.label)&&!RegExp('موعد البداية.*نهاية|زيادة المزايدة|المراجعة|حالة').hasMatch(widget.label);
  bool get isTime=>widget.label=='الوقت';
  bool get isNumber=>RegExp('الكمية|السعر|المبلغ|التكلفة|الوزن|الخصم|الرصيد|الفعلي|المتوقع|الفرق|الحد الأدنى|الضمان|الجرعة|درجة الحرارة|خط العرض|خط الطول').hasMatch(widget.label)&&!RegExp('سطور|الدفعات|الكميات|الجرعة التالية|تعليمات|الحالة').hasMatch(widget.label);
  bool get isPassword=>widget.label.contains('كلمة المرور');
  bool get isLong=>RegExp('الوصف|ملاحظ|التشخيص|التوصيات|الملخص|التعليمات|العلاج|النص|الأعراض|الشروط|السبب').hasMatch(widget.label);
  String tr(String a,String b)=>widget.english?b:a;
  Future<void> choose() async {
    String? value;
    if(isTime){
      final t=await showTimePicker(context:context,initialTime:TimeOfDay.now());
      if(t!=null&&mounted)value=t.format(context);
    } else {
      final now=DateTime.now(); final d=await showDatePicker(context:context,initialDate:now,firstDate:DateTime(1900),lastDate:DateTime(2100));
      if(d!=null)value='${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
    }
    if(!mounted||value==null)return;
    controller.text=value;widget.onChanged(value);
  }
  @override Widget build(BuildContext context)=>TextFormField(
    controller:controller,onChanged:widget.onChanged,obscureText:isPassword&&hidden,readOnly:isDate||isTime,onTap:isDate||isTime?choose:null,
    keyboardType:isNumber?const TextInputType.numberWithOptions(decimal:true,signed:true):widget.label.contains('البريد')?TextInputType.emailAddress:isLong?TextInputType.multiline:TextInputType.text,
    maxLines:isPassword?1:isLong?3:1,
    decoration:InputDecoration(labelText:uiText(widget.label,widget.english),alignLabelWithHint:isLong,prefixIcon:widget.label.contains('البحث')?const Icon(Icons.search):null,
      suffixIcon:isDate||isTime?Icon(isTime?Icons.schedule_outlined:Icons.calendar_today_outlined):isPassword?IconButton(onPressed:()=>setState(()=>hidden=!hidden),icon:Icon(hidden?Icons.visibility_outlined:Icons.visibility_off_outlined),tooltip:tr('إظهار أو إخفاء','Show or hide')):null),
  );
}
