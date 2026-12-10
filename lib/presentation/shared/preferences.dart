import 'package:flutter/material.dart';
import 'scope.dart';

// Preferences are local; no account or permission changes are submitted.
Future<void> showConnectedPreferences(BuildContext context) async {
 final app=context.app;
 final result=await showModalBottomSheet<(String,String)>(context:context,useSafeArea:true,isScrollControlled:true,builder:(c){
  var language=app.language,appearance=app.theme;
  return StatefulBuilder(builder:(c,setLocal)=>SafeArea(child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Text(context.tr('اللغة والمظهر','Language & appearance'),style:Theme.of(c).textTheme.titleLarge),
   const SizedBox(height:12),
   for(final item in const [('ar','العربية'),('en','English')])RadioListTile<String>(value:item.$1,groupValue:language,onChanged:(v)=>setLocal(()=>language=v!),title:Text(item.$2)),
   const Divider(),
   Text(context.tr('المظهر','Appearance'),style:Theme.of(c).textTheme.titleMedium),
   const SizedBox(height:8),
   Wrap(spacing:8,children:[for(final item in [('light',context.tr('فاتح','Light'),Icons.light_mode_outlined),('dark',context.tr('داكن','Dark'),Icons.dark_mode_outlined),('system',context.tr('النظام','System'),Icons.settings_suggest_outlined)])ChoiceChip(avatar:Icon(item.$3,size:18),label:Text(item.$2),selected:appearance==item.$1,onSelected:(_)=>setLocal(()=>appearance=item.$1))]),
   const SizedBox(height:18),
   FilledButton(onPressed:()=>Navigator.pop(c,(language,appearance)),child:Text(context.tr('تطبيق','Apply'))),
  ]))));
 });
 if(result!=null&&context.mounted)await app.preferences(language:result.$1,theme:result.$2);
}

