import 'package:flutter/material.dart';
import 'catalog.dart';
import 'locale_labels.dart';
import 'review_states.dart';

/// A field-layout specimen, not a real or fabricated record. No identity,
/// balances, bid, quantity, diagnosis or date is supplied in preview mode.
class RecordLayoutSpec {
 const RecordLayoutSpec(this.ar,this.en,this.fields,this.icon,{this.media=false});
 final String ar,en;
 final List<String> fields;
 final IconData icon;
 final bool media;
}
const recordLayouts=<String,RecordLayoutSpec>{
 'B02':RecordLayoutSpec('بطاقة عنصر للبيع','Sellable item card',['المنتج','المتغير','السعر','المتاح'],Icons.shopping_basket_outlined,media:true),
 'B03':RecordLayoutSpec('سطر السلة','Cart line',['المنتج','المتغير','الكمية','السعر','المجموع'],Icons.shopping_cart_outlined,media:true),
 'B06':RecordLayoutSpec('بطاقة المخزون','Stock item card',['الصنف','المتاح','المحجوز','الدفعات','الصلاحية'],Icons.inventory_2_outlined,media:true),
 'B07':RecordLayoutSpec('بطاقة الدفعة','Batch card',['رقم الدفعة','الصلاحية','الرصيد','الحالة'],Icons.inventory_outlined),
 'B08':RecordLayoutSpec('بطاقة التحويل','Transfer card',['المرجع','المصدر','الوجهة','الحالة'],Icons.swap_horiz),
 'B13':RecordLayoutSpec('بطاقة طلب شراء','Purchase request card',['المرجع','المورد','القيمة','الحالة'],Icons.local_shipping_outlined),
 'B17':RecordLayoutSpec('بطاقة المرتجع','Return card',['الفاتورة الأصلية','الكمية','المبلغ','الحالة'],Icons.assignment_return_outlined),
 'B20':RecordLayoutSpec('بطاقة الطرف','Party card',['الاسم','نوع الطرف','بيانات الاتصال'],Icons.person_outline),
 'B29':RecordLayoutSpec('بطاقة الطلب','Pickup order card',['الطلب','الحيازة','المهلة','الحالة'],Icons.inventory_2_outlined),
 'B33':RecordLayoutSpec('بطاقة المقترح','Proposal card',['العنوان','نوع المقترح','التكلفة','الحالة'],Icons.lightbulb_outline),
 'A02':RecordLayoutSpec('بطاقة المزاد','Auction card',['العنوان','موعد البداية','موعد النهاية','الحالة','أعلى سعر'],Icons.gavel_rounded,media:true),
 'A05':RecordLayoutSpec('بطاقة المعروض','Auction lot card',['المعروض','نوع المعروض','سعر البداية','التوفر'],Icons.pets_outlined,media:true),
 'A08':RecordLayoutSpec('بطاقة الفائز','Winner card',['المعروض','السعر النهائي','السداد','المهلة'],Icons.emoji_events_outlined),
 'V02':RecordLayoutSpec('بطاقة الاستشارة','Consultation card',['مرجع الحالة','الأولوية','حالة الإحالة','الموعد'],Icons.medical_services_outlined),
 'V07':RecordLayoutSpec('بطاقة الحيوان','Animal profile card',['الاسم','النوع','السلالة','العمر','الحالة'],Icons.pets_outlined,media:true),
 'V10':RecordLayoutSpec('بطاقة الوصفة','Prescription card',['الوصفة','الحيوان','الصلاحية','الحالة'],Icons.medication_outlined),
 'V12R':RecordLayoutSpec('بطاقة طلب الوصفة','Prescription order card',['الطلب','الوصفة','الحجز','الحالة'],Icons.receipt_long_outlined),
 'V13':RecordLayoutSpec('بطاقة المهمة','Field task card',['العنوان','الأولوية','الموعد','الحالة'],Icons.assignment_outlined),
 'V19':RecordLayoutSpec('بطاقة الحملة','Campaign card',['العنوان','المنطقة','المحطات','الحالة'],Icons.vaccines_outlined),
};
/// Caller-supplied display data; authorization belongs to the integration layer.
class RecordDisplayData {
 const RecordDisplayData({required this.fields,this.title,this.subtitle,this.status,this.image,this.quantityLabel});
 final Map<String,String?> fields;
 final String? title,subtitle,status,quantityLabel;
 final ImageProvider? image;
}
class RecordLayoutPreview extends StatelessWidget{
 const RecordLayoutPreview({super.key,required this.id,required this.english,required this.accent,required this.onSheet,required this.onOpen,this.data,this.onIncrement,this.onDecrement,this.onRecordTap});
 final String id;final bool english;final Color accent;final ValueChanged<String> onSheet,onOpen;
 final RecordDisplayData? data;
 final VoidCallback? onIncrement,onDecrement,onRecordTap;
 String tr(String a,String b)=>english?b:a;
 String value(String key)=>data?.fields[key]??'—';
 Widget fact(BuildContext context,String key,{bool prominent=false})=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Text(uiText(key,english),style:Theme.of(context).textTheme.labelSmall),
   const SizedBox(height:3),
   Text(value(key),style:prominent?Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800,color:Theme.of(context).colorScheme.primary):Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.w600)),
 ]);
 Widget media(BuildContext context,{double height=140,double? width})=>ClipRRect(borderRadius:BorderRadius.circular(14),child:Container(height:height,width:width,color:accent.withAlpha(16),alignment:Alignment.center,child:data?.image!=null?Image(image:data!.image!,height:height,width:width,fit:BoxFit.cover,errorBuilder:(_,__,___)=>Icon(Icons.broken_image_outlined,color:accent)):Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.image_outlined,color:accent,size:30),Text(tr('الصورة غير متاحة','Image unavailable'),textAlign:TextAlign.center,style:Theme.of(context).textTheme.labelSmall)])));
 Widget facts(BuildContext context,List<String> keys)=>LayoutBuilder(builder:(c,s)=>Wrap(spacing:12,runSpacing:12,children:[for(final key in keys)SizedBox(width:s.maxWidth>=260?(s.maxWidth-12)/2:s.maxWidth,child:fact(context,key,prominent:const ['السعر','أعلى سعر','السعر النهائي','المجموع'].contains(key)))]));
 @override Widget build(BuildContext context){
  final spec=recordLayouts[id];if(spec==null)return const SizedBox.shrink();
  final theme=Theme.of(context);
  final item=id=='B02'||id=='B03'||id=='B06';
  final auction=id=='A02'||id=='A05';
  return Card(child:InkWell(onTap:onRecordTap,borderRadius:BorderRadius.circular(20),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   if(data==null)Text(tr('قالب عرض فقط · لا سجل محدد','Layout specimen · no selected record'),style:theme.textTheme.labelSmall),
   if(auction)...[const SizedBox(height:8),media(context,height:152)],
   const SizedBox(height:8),
   Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
    if(item)...[media(context,width:76,height:86),const SizedBox(width:10)]
    else if(!auction)...[CircleAvatar(radius:24,backgroundColor:accent.withAlpha(20),child:Icon(spec.icon,color:accent)),const SizedBox(width:10)],
    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Text(data?.title??(english?spec.en:spec.ar),style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),
     if(data?.subtitle!=null)Text(data!.subtitle!,style:theme.textTheme.bodySmall),
     if(data?.status!=null)Padding(padding:const EdgeInsets.only(top:5),child:Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:4),decoration:BoxDecoration(color:accent.withAlpha(18),borderRadius:BorderRadius.circular(20)),child:Text(data!.status!,style:theme.textTheme.labelSmall))),
    ])),
    RecordContextMenu(page:blueprintById[id]!,english:english,onOpen:onOpen),
   ]),
   if(spec.media&&!item&&!auction)...[const SizedBox(height:10),media(context,height:108)],
   const SizedBox(height:14),facts(context,spec.fields),
   if(id=='B02'||id=='B03')...[
    const Divider(height:24),
    Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,spacing:6,children:[
     OutlinedButton.icon(onPressed:()=>onSheet(id=='B02'?'BS14':'BS15'),icon:const Icon(Icons.tune,size:18),label:Text(tr('الاختيار','Select'))),
     Row(mainAxisSize:MainAxisSize.min,children:[IconButton(onPressed:data==null?null:onDecrement,icon:const Icon(Icons.remove_circle_outline)),Text(data?.quantityLabel??'—'),IconButton(onPressed:data==null?null:onIncrement,icon:const Icon(Icons.add_circle_outline))]),
    ]),
   ],
  ]))));
 }
}
class ConversationLayoutPreview extends StatelessWidget{
 const ConversationLayoutPreview({super.key,required this.english,required this.ai});
 final bool english,ai;
 String tr(String a,String b)=>english?b:a;
 @override Widget build(BuildContext context){
  final colors=Theme.of(context).colorScheme;
  Widget bubble(String label,bool outgoing)=>Align(alignment:outgoing?AlignmentDirectional.centerEnd:AlignmentDirectional.centerStart,child:Container(constraints:const BoxConstraints(maxWidth:240),margin:const EdgeInsets.symmetric(vertical:5),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:outgoing?colors.primaryContainer:colors.surfaceContainerHighest,borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(fontWeight:FontWeight.w700)),const SizedBox(height:5),Text(tr('موضع نص الرسالة','Message text placement')),const SizedBox(height:5),Text('—',style:Theme.of(context).textTheme.labelSmall)])));
  return Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Text(tr('معاينة شكل المحادثة دون محتوى طبي','Conversation layout without clinical content'),style:Theme.of(context).textTheme.labelSmall),
   const SizedBox(height:9),bubble(tr('العميل','Customer'),false),bubble(ai?tr('الذكاء الاصطناعي','AI'):tr('الطبيب','Doctor'),true),
   Align(alignment:AlignmentDirectional.centerStart,child:OutlinedButton.icon(onPressed:null,icon:const Icon(Icons.attach_file),label:Text(tr('مرفق مصرح به','Authorized attachment')))),
  ])));
 }
}
