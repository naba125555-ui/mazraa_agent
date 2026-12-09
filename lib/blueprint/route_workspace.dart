import 'package:flutter/material.dart';
import 'catalog.dart';
import 'overlays.dart';
import 'inputs.dart';
import 'route_layouts.dart';
import 'locale_labels.dart';

/// Task-specific presentation: record facts remain read-only, selections open
/// sheets, and execution remains a labelled local preview.
class RouteWorkspace extends StatefulWidget {
 const RouteWorkspace({super.key,required this.page,required this.layout,required this.english,required this.accent,required this.values,required this.onOpen,required this.onSheet,required this.onConfirm});
 final BlueprintPage page;
 final RouteLayout layout;
 final bool english;
 final Color accent;
 final Map<String,String> values;
 final ValueChanged<String> onOpen,onSheet,onConfirm;
 @override State<RouteWorkspace> createState()=>_RouteWorkspaceState();
}
class _RouteWorkspaceState extends State<RouteWorkspace> {
 String tr(String a,String b)=>widget.english?b:a;
 Color get accent=>widget.accent;
 ThemeData get theme=>Theme.of(context);
 Map<String,String> get values=>widget.values;
 Widget card(Widget child)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:child));
 Widget heading(String text,IconData icon)=>Padding(padding:const EdgeInsets.only(bottom:12),child:Row(children:[Icon(icon,color:accent,size:20),const SizedBox(width:8),Expanded(child:Text(uiText(text,widget.english),style:theme.textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)))]));
 Widget line(String label)=>Padding(padding:const EdgeInsets.symmetric(vertical:7),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:Text(uiText(label,widget.english),style:theme.textTheme.bodyMedium)),const SizedBox(width:8),const Text('—',style:TextStyle(fontWeight:FontWeight.w700))]));
 bool action(String token)=>token.startsWith('@')||token.startsWith('>')||token.startsWith('!');
 String idOf(String token)=>token.substring(1);
 String labelOf(String token){
   final id=idOf(token);
   if(token.startsWith('@'))return blueprintSheets[id]?.title??id;
   if(token.startsWith('>'))return blueprintById[id]?.title(widget.english)??id;
   return blueprintConfirms[id]??id;
 }
 void invoke(String token){
   final id=idOf(token);
   if(token.startsWith('@'))widget.onSheet(id);
   else if(token.startsWith('>'))widget.onOpen(id);
   else widget.onConfirm(id);
 }
 Widget actionTile(String token){
   final id=idOf(token);
   final title=uiText(labelOf(token),widget.english);
   if(token.startsWith('!'))return Padding(padding:const EdgeInsets.only(top:8),child:SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:()=>invoke(token),icon:const Icon(Icons.fact_check_outlined),label:Text(title,textAlign:TextAlign.center))));
   final sheet=token.startsWith('@');
   return Padding(padding:const EdgeInsets.only(top:6),child:Material(color:theme.colorScheme.surfaceContainerLow,borderRadius:BorderRadius.circular(13),child:ListTile(
     shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13)),
     dense:true,leading:Icon(sheet?Icons.tune_rounded:Icons.open_in_new_rounded,color:accent,size:21),
     title:Text(title,style:const TextStyle(fontWeight:FontWeight.w600)),
     subtitle:sheet&&values[id]!=null?Text(values[id]!,maxLines:1,overflow:TextOverflow.ellipsis):null,
     trailing:Icon(sheet?Icons.expand_more:Icons.chevron_right,color:theme.colorScheme.onSurfaceVariant),
     onTap:()=>invoke(token),
   )));
 }
 Widget input(String token){
   if(token.startsWith('='))return line(idOf(token));
   if(action(token))return actionTile(token);
   if(token.startsWith('?')){
     final options=idOf(token).split('/');final label=options.first;
     return Padding(padding:const EdgeInsets.only(bottom:12,top:4),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       Text(uiText(label,widget.english),style:theme.textTheme.labelLarge),
       const SizedBox(height:6),
       Wrap(spacing:7,runSpacing:6,children:options.skip(1).map((v)=>ChoiceChip(label:Text(uiText(v,widget.english)),selected:values[label]==v,onSelected:(selected)=>setState(()=>selected?values[label]=v:values.remove(label)))).toList()),
     ]));
   }
   final label=token.startsWith('+')?idOf(token):token;
   return Padding(padding:const EdgeInsets.symmetric(vertical:6),child:BlueprintInput(key:ValueKey(label),label:label,value:values[label]??'',english:widget.english,onChanged:(v)=>values[label]=v));
 }
 Widget tabs(UiBlock block){
   final key='tab/${block.title}';
   final opts=block.items;
   return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     heading(block.title,Icons.filter_list_rounded),
     SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[for(final opt in opts)Padding(padding:const EdgeInsetsDirectional.only(end:7),child:ChoiceChip(label:Text(uiText(opt,widget.english)),selected:(values[key]??opts.first)==opt,onSelected:(_)=>setState(()=>values[key]=opt)))])),
   ]);
 }
 Widget emptyState(String text,IconData icon)=>Padding(padding:const EdgeInsets.symmetric(vertical:18),child:Column(children:[
   Icon(icon,size:39,color:accent.withAlpha(145)),const SizedBox(height:8),
   Text(uiText(text,widget.english),textAlign:TextAlign.center,style:theme.textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.w600)),
   const SizedBox(height:3),Text(tr('بانتظار البيانات المصرح بها','Awaiting authorized records'),textAlign:TextAlign.center,style:theme.textTheme.bodySmall),
 ]));
 Widget table(UiBlock block){
   final labels=block.items.where((x)=>!action(x)).toList();
   return card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     heading(block.title,Icons.table_rows_outlined),
     LayoutBuilder(builder:(c,s)=>SingleChildScrollView(scrollDirection:Axis.horizontal,child:ConstrainedBox(constraints:BoxConstraints(minWidth:s.maxWidth),child:Table(defaultColumnWidth:const IntrinsicColumnWidth(),border:TableBorder(horizontalInside:BorderSide(color:theme.colorScheme.outlineVariant)),children:[
       TableRow(decoration:BoxDecoration(color:accent.withAlpha(15)),children:[for(final f in labels)Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:10),child:Text(uiText(f,widget.english),style:theme.textTheme.labelMedium?.copyWith(fontWeight:FontWeight.w800)))]),
     ])))),
     emptyState(tr('لا سجلات محملة','No records loaded'),Icons.inbox_outlined),
     ...block.items.where(action).map(actionTile),
   ]));
 }
 Widget flow(UiBlock block)=>card(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   heading(block.title,Icons.route_outlined),
   for(var i=0;i<block.items.length;i++)Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
     Column(children:[Container(width:29,height:29,alignment:Alignment.center,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:accent.withAlpha(120)),color:accent.withAlpha(12)),child:Text('${i+1}',style:TextStyle(color:accent,fontWeight:FontWeight.w700))),if(i<block.items.length-1)Container(width:1,height:23,color:theme.colorScheme.outlineVariant)]),
     const SizedBox(width:12),Expanded(child:Padding(padding:const EdgeInsets.only(top:3,bottom:14),child:Text(uiText(block.items[i],widget.english),style:theme.textTheme.bodyMedium))),
   ]),
   Text(tr('المراحل الممكنة؛ لا حالة فعلية محددة','Possible stages; no actual state selected'),style:theme.textTheme.bodySmall),
 ]));
 Widget total(UiBlock block)=>Container(padding:const EdgeInsets.all(17),decoration:BoxDecoration(color:accent.withAlpha(15),borderRadius:BorderRadius.circular(19),border:Border.all(color:accent.withAlpha(45))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   heading(block.title,Icons.summarize_outlined),for(final t in block.items)input(t),
 ]));
 Widget block(UiBlock b){
   switch(b.kind){
     case 'tabs':return tabs(b);
     case 'table':return table(b);
     case 'flow':return flow(b);
     case 'total':return total(b);
     case 'empty':return card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[heading(b.title,Icons.folder_open_outlined),emptyState(b.items.where((x)=>!action(x)).join(' · '),Icons.inbox_outlined),...b.items.where(action).map(actionTile)]));
     default:return card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[heading(b.title,b.kind=='edit'?Icons.edit_note_rounded:b.kind=='actions'?Icons.touch_app_outlined:b.kind=='links'?Icons.link_rounded:Icons.info_outline),...b.items.map(input)]));
   }
 }
 @override Widget build(BuildContext context){
   final used=widget.layout.blocks.expand((b)=>b.items).where(action).toSet();
   final extra=[...widget.page.sheets.map((s)=>'@$s'),...widget.page.links.map((s)=>'>$s'),...widget.page.confirms.map((s)=>'!$s')].where((s)=>!used.contains(s)).toList();
   return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:accent.withAlpha(17),borderRadius:BorderRadius.circular(18)),child:Row(children:[Icon(Icons.assistant_direction_outlined,color:accent,size:29),const SizedBox(width:12),Expanded(child:Text(widget.english?widget.layout.en:widget.layout.ar,style:theme.textTheme.titleSmall?.copyWith(fontWeight:FontWeight.w700)))])),
     const SizedBox(height:14),
     for(final b in widget.layout.blocks)Padding(padding:const EdgeInsets.only(bottom:12),child:block(b)),
     if(extra.isNotEmpty) card(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[heading(tr('إجراءات مرتبطة','Related actions'),Icons.more_horiz),...extra.map(actionTile)])),
   ]);
 }
}
