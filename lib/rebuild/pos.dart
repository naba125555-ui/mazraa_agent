import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../application/agent_app.dart';
import '../domain/models.dart';
import '../presentation/shared/scope.dart';
import '../presentation/navigation.dart';
import 'workspace.dart';

class RebuiltPos extends StatefulWidget{
 const RebuiltPos({super.key});
 @override State<RebuiltPos> createState()=>_PosState();
}
class _PosState extends State<RebuiltPos>{
 final search=TextEditingController();final items=<Json>[];final scroll=ScrollController();Timer? debounce;int generation=0;int? cursor=0,scope;int? rev;bool loading=false,grid=true;Object? failure;
 @override void initState(){super.initState();scroll.addListener(()=>{if(scroll.hasClients&&scroll.position.extentAfter<250&&!loading&&cursor!=null)more()});}
 @override void didChangeDependencies(){super.didChangeDependencies();final a=context.app;if(scope!=a.scopeRevision||rev!=a.revision){scope=a.scopeRevision;rev=a.revision;reset();}}
 @override void dispose(){debounce?.cancel();scroll.dispose();search.dispose();super.dispose();}
 void reset(){generation++;items.clear();cursor=0;loading=false;failure=null;WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)more();});}
 Future<void> more()async{
  if(loading||cursor==null)return;final a=context.app,g=generation,after=cursor!;
  setState(()=>{loading=true,failure=null});
  try{final page=await a.cursorPage('/api/agent/directory/sale-stock',query:a.scoped({if(search.text.trim().isNotEmpty)'search':search.text.trim()}),afterId:after);
   if(!mounted||g!=generation||scope!=a.scopeRevision)return;
   setState((){final seen=items.map((v)=>numId(v['id'])).toSet();items.addAll(page.items.where((v)=>seen.add(numId(v['id']))));cursor=page.nextAfterId!=null&&page.nextAfterId!>after?page.nextAfterId:null;loading=false;});
  }catch(e){if(mounted&&g==generation)setState(()=>{failure=e,loading=false});}
 }
 String photo(Json item){for(final k in ['imageUrl','variantImageUrl','productImageUrl','thumbnail']){final s=str(item[k]);if(s.isNotEmpty)return s;}return '';}
 Json? lineFor(Json item)=>context.app.basket.where((x)=>numId(x['productVariantId'])==numId(item['productVariantId'])).firstOrNull;
 void add(Json item){
  final a=context.app;if(scope!=a.scopeRevision||!a.allows(Cap.sell))return;
  final id=numId(item['productVariantId']),available=math.min(decimal(item['availableQuantity']),maps(item['batches']).fold<double>(0,(sum,b)=>sum+decimal(b['quantity'])));
  if(id<=0||item['unitPrice'] is! num)return;
  final old=lineFor(item),line=old??{'productVariantId':id,'quantity':0};
  if(decimal(line['quantity'])+1>available){message(context,context.tr('الكمية تتجاوز المتاح','Quantity exceeds stock'));return;}
  if(old==null&&a.basket.length>=100){message(context,context.tr('الحد 100 صنف','Maximum 100 items'));return;}
  setState((){line.addAll({'name':titleOf(item),'sku':item['sku'],'imageUrl':photo(item),'unitPrice':item['unitPrice'],'availableStock':available,'quantity':decimal(line['quantity'])+1});if(old==null)a.basket.add(line);});
 }
 double total(List<Json> basket)=>basket.fold<double>(0,(s,x)=>s+decimal(x['quantity'])*decimal(x['unitPrice']));
 double units(List<Json> basket)=>basket.fold<double>(0,(s,x)=>s+decimal(x['quantity']));
 Future<void> cart()async{
  final a=context.app,opened=a.scopeRevision;
  final action=await showModalBottomSheet<String>(context:context,useSafeArea:true,isScrollControlled:true,builder:(m)=>StatefulBuilder(builder:(m,update){
   final basket=opened==a.scopeRevision?a.basket:const <Json>[];
   return FractionallySizedBox(heightFactor:.80,child:Column(children:[
    Padding(padding:const EdgeInsets.all(12),child:SectionLabel(context.tr('سلة المبيعات','Sale cart'),Icons.shopping_basket_outlined,action:TextButton.icon(key:const ValueKey('pos-clear-cart'),onPressed:basket.isEmpty?null:()async{final yes=await showDialog<bool>(context:m,builder:(dialog)=>AlertDialog(icon:Icon(Icons.delete_outline,color:Theme.of(dialog).colorScheme.error),title:Text(context.tr('تأكيد تفريغ السلة','Clear cart?')),content:Text(context.tr('سيتم حذف ${basket.length} أصناف من السلة.','Remove ${basket.length} items from the cart.')),actions:[TextButton(onPressed:()=>Navigator.pop(dialog,false),child:Text(context.tr('إلغاء','Cancel'))),FilledButton(style:FilledButton.styleFrom(backgroundColor:Theme.of(dialog).colorScheme.error),onPressed:()=>Navigator.pop(dialog,true),child:Text(context.tr('تفريغ السلة','Clear cart')))]));if(yes==true&&m.mounted&&opened==a.scopeRevision)update(basket.clear);},icon:const Icon(Icons.delete_outline,size:17),label:Text(context.tr('تفريغ','Clear'))))),
    Expanded(child:ListView(padding:const EdgeInsets.all(10),children:[
     for(final x in basket)Padding(padding:const EdgeInsets.only(bottom:8),child:SurfacePanel(child:Column(children:[
      Row(children:[RebuildPhoto(url:str(x['imageUrl']),size:45),const SizedBox(width:8),Expanded(child:Text(str(x['name']),style:Theme.of(m).textTheme.titleMedium)),IconButton(onPressed:()=>update(()=>basket.remove(x)),icon:const Icon(Icons.delete_outline))]),
      Row(children:[IconButton(onPressed:()=>update((){if(decimal(x['quantity'])<=1){basket.remove(x);}else{x['quantity']=decimal(x['quantity'])-1;}}),icon:const Icon(Icons.remove_circle_outline)),Text(number(decimal(x['quantity']))),IconButton(onPressed:decimal(x['quantity'])+1>decimal(x['availableStock'])?null:()=>update(()=>x['quantity']=decimal(x['quantity'])+1),icon:const Icon(Icons.add_circle_outline)),const Spacer(),Text('${number(decimal(x['quantity'])*decimal(x['unitPrice']))} ${a.currency}')]),
     ]))),
    ])),
    Padding(padding:const EdgeInsets.all(12),child:Column(children:[Text('${context.tr('الإجمالي المبدئي','Estimated total')}  ${number(total(basket))} ${a.currency}',style:Theme.of(m).textTheme.titleLarge),const SizedBox(height:8),Row(children:[Expanded(child:OutlinedButton(onPressed:basket.isEmpty?null:()=>Navigator.pop(m,'quote'),child:Text(context.tr('عرض سعر','Quotation')))),const SizedBox(width:8),Expanded(child:FilledButton(onPressed:basket.isEmpty||!a.allows(Cap.sell|Cap.cash)?null:()=>Navigator.pop(m,'sale'),child:Text(context.tr('متابعة الدفع','Checkout'))))])])),
   ]));
  }));
  if(!mounted||opened!=a.scopeRevision)return;setState((){});if(action!=null&&a.basket.isNotEmpty)context.open('T05',seed:{'quote':action=='quote'});
 }
 Widget itemCard(BuildContext c,Json x){
  final line=lineFor(x),price=x['unitPrice'];
  return Material(color:Theme.of(c).colorScheme.surface,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12),side:BorderSide(color:Theme.of(c).colorScheme.outline)),child:InkWell(key:ValueKey('new-pos-item-${x['productVariantId']}'),borderRadius:BorderRadius.circular(12),onTap:price is num?()=>add(x):null,child:Padding(padding:const EdgeInsets.all(8),child:grid?Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   Stack(children:[
    Center(child:RebuildPhoto(url:photo(x),size:64)),
    if(line!=null)PositionedDirectional(top:0,end:0,child:Container(padding:const EdgeInsets.symmetric(horizontal:6,vertical:2),decoration:BoxDecoration(color:green,borderRadius:BorderRadius.circular(7)),child:Text('×${number(decimal(line['quantity']))}',style:const TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.w700)))),
   ]),const SizedBox(height:4),
   Text(titleOf(x),textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),
   const Spacer(),
   Container(padding:const EdgeInsets.symmetric(vertical:3,horizontal:4),decoration:BoxDecoration(color:Theme.of(c).colorScheme.primaryContainer,borderRadius:BorderRadius.circular(8)),child:Text('${price is num?number(price):'—'} ${c.app.currency}',textAlign:TextAlign.center,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:Theme.of(c).colorScheme.primary,fontWeight:FontWeight.w700,fontSize:12))),
   const SizedBox(height:3),Text('${c.tr('متاح','Available')}: ${number(decimal(x['availableQuantity']))} ${str(x['unit'])}',textAlign:TextAlign.center,maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(c).textTheme.bodySmall),
  ]):Row(children:[RebuildPhoto(url:photo(x),size:52),const SizedBox(width:8),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(titleOf(x)),Text('${str(x['sku'])} · ${number(decimal(x['availableQuantity']))}',style:Theme.of(c).textTheme.bodySmall)])),Text('${price is num?number(price):'—'} ${c.app.currency}'),const SizedBox(width:6),if(line!=null)Text('×${number(decimal(line['quantity']))}'),const Icon(Icons.add_circle_outline,color:green)]))));
 }
 @override Widget build(BuildContext c){
  final a=c.app;
  if(!a.allows(Cap.sell))return Scaffold(appBar:AppBar(title:Text(c.tr('نقطة البيع','Point of sale'))),body:Center(child:Text(c.tr('لا يوجد تفويض بيع','No sales authorization'))));
  return Scaffold(body:Column(children:[
   const AccountHeader(back:true),
   Padding(padding:const EdgeInsets.all(10),child:const ScopePanel(sale:true)),
   Padding(padding:const EdgeInsets.symmetric(horizontal:10),child:Row(children:[Expanded(child:TextField(controller:search,decoration:InputDecoration(hintText:c.tr('اسم الصنف أو الرمز','Item name or SKU'),prefixIcon:const Icon(Icons.search)),onChanged:(_){debounce?.cancel();debounce=Timer(const Duration(milliseconds:300),(){if(mounted)setState(reset);});})),const SizedBox(width:6),FilledButton(onPressed:()=>c.open('T03'),style:FilledButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:12)),child:const Icon(Icons.qr_code_scanner))])),
   Padding(padding:const EdgeInsets.symmetric(horizontal:10),child:Row(children:[Expanded(child:Text('${c.tr('الأصناف المعروضة','Loaded items')}: ${items.length}',style:Theme.of(c).textTheme.titleMedium)),IconButton(onPressed:()=>setState(()=>grid=true),icon:Icon(Icons.grid_view,color:grid?green:null)),IconButton(onPressed:()=>setState(()=>grid=false),icon:Icon(Icons.view_list,color:!grid?green:null))])),
   Expanded(child:RefreshIndicator(onRefresh:()async{setState(reset);},child:CustomScrollView(controller:scroll,physics:const AlwaysScrollableScrollPhysics(),slivers:[
    SliverPadding(padding:const EdgeInsets.all(10),sliver:grid?SliverGrid(delegate:SliverChildBuilderDelegate((c,i)=>itemCard(c,items[i]),childCount:items.length),gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:MediaQuery.sizeOf(c).width>=390?3:2,mainAxisExtent:172,crossAxisSpacing:6,mainAxisSpacing:8)):SliverList(delegate:SliverChildBuilderDelegate((c,i)=>Padding(padding:const EdgeInsets.only(bottom:6),child:itemCard(c,items[i])),childCount:items.length))),
    SliverToBoxAdapter(child:Padding(padding:const EdgeInsets.all(12),child:loading?const Center(child:CircularProgressIndicator()):failure!=null?Center(child:TextButton(onPressed:more,child:Text(errorMessage(c,failure)))):items.isEmpty?Center(child:Text(c.tr('لا توجد أصناف متاحة','No items available'))):cursor!=null?Center(child:TextButton(onPressed:more,child:Text(c.tr('عرض المزيد','Load more')))):const SizedBox.shrink())),
   ]))),
   Padding(padding:const EdgeInsets.fromLTRB(8,4,8,8),child:Material(
    color:green,borderRadius:BorderRadius.circular(16),child:Padding(padding:const EdgeInsets.all(9),child:Row(children:[
     for(final metric in [(c.tr('الأصناف','Items'),'${a.basket.length}'),(c.tr('الوحدات','Units'),number(units(a.basket))),(c.tr('الإجمالي','Total'),'${number(total(a.basket))} ${a.currency}')])
      Expanded(flex:metric.$1==c.tr('الإجمالي','Total')?2:1,child:Column(mainAxisSize:MainAxisSize.min,children:[Text(metric.$1,style:const TextStyle(color:Colors.white70,fontSize:10),maxLines:1),Text(metric.$2,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:13),maxLines:1,overflow:TextOverflow.ellipsis)])),
     FilledButton.icon(key:const ValueKey('pos-open-cart'),style:FilledButton.styleFrom(backgroundColor:Colors.white,foregroundColor:green,padding:const EdgeInsets.symmetric(horizontal:9),disabledBackgroundColor:Colors.white24,disabledForegroundColor:Colors.white70),onPressed:a.basket.isEmpty?null:cart,icon:const Icon(Icons.shopping_basket_outlined,size:18),label:Text(c.tr('عرض السلة','View cart'),style:const TextStyle(fontSize:11))),
    ])))) ,
  ]));
 }
}

class RebuiltCheckout extends StatefulWidget{
 const RebuiltCheckout({super.key,required this.quote,this.existing=const {}});final bool quote;final Json existing;
 @override State<RebuiltCheckout> createState()=>_CheckoutState();
}
class _CheckoutState extends State<RebuiltCheckout>{
 final name=TextEditingController(),discount=TextEditingController(),paid=TextEditingController(),bank=TextEditingController();
 late List<Json> lines;int? scope;int party=0;String? method,confirmation;Json? preview,body;Future<dynamic>? options;bool busy=false,uncertain=false;Object? failure;
 bool get fromQuote=>widget.existing.isNotEmpty;
 @override void didChangeDependencies(){super.didChangeDependencies();if(scope!=null)return;final a=context.app;scope=a.scopeRevision;lines=(fromQuote?maps(payload(widget.existing)['lines']):a.basket).map((v)=>Map<String,dynamic>.of(v)).toList();if(fromQuote){party=numId(payload(widget.existing)['partyId']);name.text=str(payload(widget.existing)['customerName']);}options=a.read('/api/agent/commercial/checkout-options',query:a.scoped());}
 @override void dispose(){name.dispose();discount.dispose();paid.dispose();bank.dispose();super.dispose();}
 double? parse(String s){final normalized=s.replaceAll('٫','.').replaceAll('٬','').replaceAllMapped(RegExp('[٠-٩۰-۹]'),(m)=>'٠١٢٣٤٥٦٧٨٩'.contains(m[0]!)?'٠١٢٣٤٥٦٧٨٩'.indexOf(m[0]!).toString():'۰۱۲۳۴۵۶۷۸۹'.indexOf(m[0]!).toString());final n=double.tryParse(normalized.trim());return n!=null&&n.isFinite?n:null;}
 Future<void> chooseCustomer()async{
  final a=context.app;final search=TextEditingController();Future<dynamic>? results;final selected=await showModalBottomSheet<(int,String)>(context:context,useSafeArea:true,isScrollControlled:true,builder:(m)=>StatefulBuilder(builder:(m,update)=>FractionallySizedBox(heightFactor:.84,child:Padding(padding:EdgeInsets.fromLTRB(14,4,14,MediaQuery.viewInsetsOf(m).bottom+8),child:Column(children:[
   SectionLabel(context.tr('اختيار العميل','Choose customer'),Icons.person_search_outlined),
   TextField(controller:search,decoration:InputDecoration(hintText:context.tr('الاسم أو الهاتف أو البريد','Name, phone or email'),suffixIcon:IconButton(onPressed:()=>update(()=>results=a.read('/api/agent/directory/customers',query:a.scoped({'purpose':'checkout','search':search.text.trim()}))),icon:const Icon(Icons.search))),onSubmitted:(_)=>update(()=>results=a.read('/api/agent/directory/customers',query:a.scoped({'purpose':'checkout','search':search.text.trim()})))),
   Expanded(child:FutureBuilder<dynamic>(future:results,builder:(m,s){if(s.connectionState==ConnectionState.waiting)return const Center(child:CircularProgressIndicator());if(s.hasError)return Center(child:Text(errorMessage(context,s.error)));final data=obj(s.data);return ListView(children:[for(final x in rows(data))ListTile(leading:const Icon(Icons.person_outline),title:Text(titleOf(x)),onTap:()=>Navigator.pop(m,(numId(x['id']),titleOf(x)))),for(final n in (data['knownNames'] as List? ?? []).whereType<String>())ListTile(title:Text(n),onTap:()=>Navigator.pop(m,(0,n)))]);})),
   TextButton(onPressed:()=>Navigator.pop(m,(0,'')),child:Text(context.tr('إدخال اسم مشترٍ غير مسجل','Enter guest name'))),
  ])))));
  search.dispose();if(selected!=null&&mounted&&scope==a.scopeRevision)setState(()=>{party=selected.$1,name.text=selected.$2,method=null});
 }
 Future<void> review(Json config,String? selected)async{
  final a=context.app;if(busy||scope!=a.scopeRevision||!a.allows(widget.quote?Cap.sell:Cap.sell|Cap.cash))return;
  final n=name.text.trim(),d=discount.text.trim().isEmpty?0.0:parse(discount.text),p=paid.text.trim().isEmpty?null:parse(paid.text);
  if(party<=0&&(n.isEmpty||n.length>100||n.contains('@')||RegExp(r'^[+\d\s()-]+$').hasMatch(n))||d==null||d<0||d>decimal(config['maxDiscountPercent'])||(!widget.quote&&selected==null)||(!widget.quote&&selected=='BankTransfer'&&bank.text.trim().isEmpty)||(!widget.quote&&paid.text.trim().isNotEmpty&&(p==null||p<0))){message(context,context.tr('راجع بيانات العميل والدفع والخصم','Check customer, payment and discount'));return;}
  final request=<String,dynamic>{'delegationId':a.grantId,'purchase':false,'partyId':party,if(party==0)'customerName':n,'lines':[for(final x in lines){'productVariantId':x['productVariantId'],'quantity':x['quantity'],'unitCost':0}],'discountPercent':fromQuote?decimal(payload(widget.existing)['discountPercent']):d,if(selected!=null&&!widget.quote)'paymentMethod':selected,if(!widget.quote&&selected=='Credit')'paidAmount':0 else if(!widget.quote&&party>0&&p!=null&&config['credit']==true)'paidAmount':p,if(!widget.quote&&selected=='BankTransfer')'bankReference':bank.text.trim(),if(fromQuote)'quoteId':widget.existing['id']};
  setState(()=>{busy=true,failure=null});
  try{
   final q=fromQuote?payload(widget.existing):obj(await a.repo.write('POST','/api/agent/commercial/quotes/preview',{...request,'requestId':uuid()}));
   if(!mounted||scope!=a.scopeRevision)return;
   if(q['total'] is! num||decimal(request['paidAmount'])>decimal(q['total']))throw const Failure(422,'Invalid total');
   setState(()=>{preview=q,body={...request,'expectedTotal':q['total']},confirmation=uuid(),uncertain=false});
  }catch(e){if(mounted)setState(()=>failure=e);}finally{if(mounted)setState(()=>busy=false);}
 }
 Future<void> submit()async{
  final a=context.app;if(busy||body==null||confirmation==null||scope!=a.scopeRevision||!a.allows(widget.quote?Cap.sell:Cap.sell|Cap.cash))return;
  final endpoint=widget.quote?'/api/agent/commercial/quotes':'/api/agent/commerce/documents';
  setState(()=>{busy=true,failure=null});
  try{
   final pending=await a.pending();
   if(!mounted||scope!=a.scopeRevision)return;
   if(pending.any((x)=>x['path']==endpoint&&x['id']!=confirmation)){message(context,context.tr('راجع العملية المعلقة أولًا','Check the unconfirmed operation first'));return;}
   final r=obj(await a.execute(endpoint,body!,requestId:confirmation,title:context.tr('تسجيل البيع أو عرض السعر','Sale or quotation')));
   if(!mounted||scope!=a.scopeRevision)return;
   final id=numId(r[widget.quote?'id':'documentId']);
   if(id<=0||(!widget.quote&&r['isPosted']!=true))throw const Failure(503,'',uncertain:true);
   final open=NavScope.of(context);
   if(!widget.quote&&!fromQuote){a.basket.clear();a.changed();}
   message(context,widget.quote?context.tr('تم حفظ عرض السعر','Quotation saved'):context.tr('تم ترحيل الفاتورة','Invoice posted'));
   if(Navigator.canPop(context))Navigator.pop(context);
   open(widget.quote?'T09':'T07',id:widget.quote?null:id);
  }catch(e){if(mounted)setState(()=>{failure=e,uncertain=e is Failure&&e.uncertain});}finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext c){
  final a=c.app;
  return Scaffold(appBar:AppBar(title:Text(widget.quote?c.tr('عرض سعر','Quotation'):c.tr('مراجعة البيع والدفع','Review sale & payment'))),body:scope!=a.scopeRevision||!a.allows(widget.quote?Cap.sell:Cap.sell|Cap.cash)?Center(child:Text(c.tr('تغيّر نطاق العمل','Work scope changed'))):lines.isEmpty?Center(child:Text(c.tr('السلة فارغة','Cart is empty'))):FutureBuilder<dynamic>(future:options,builder:(c,s){
   if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
   if(s.hasError)return Center(child:TextButton(onPressed:()=>setState(()=>options=a.read('/api/agent/commercial/checkout-options',query:a.scoped())),child:Text(c.tr('إعادة المحاولة','Retry'))));
   final config=obj(s.data),methods=[if(config['cashShiftOpen']==true)'Cash',if(config['bankTransfer']==true)'BankTransfer',if(party>0&&config['credit']==true)'Credit'];
   final selected=methods.contains(method)?method:methods.firstOrNull,q=preview;
   String payment(String x)=>switch(x){'Cash'=>c.tr('نقدي','Cash'),'BankTransfer'=>c.tr('تحويل بنكي','Bank transfer'),_=>c.tr('آجل','Credit')};
   return ListView(padding:const EdgeInsets.all(12),children:[
    Row(children:[for(final step in [(1,c.tr('البيانات والدفع','Details & payment')),(2,c.tr('المراجعة والتأكيد','Review & confirm'))])Expanded(child:ListTile(contentPadding:EdgeInsets.zero,leading:CircleAvatar(backgroundColor:step.$1==1||q!=null?green:Theme.of(c).colorScheme.surfaceContainerHighest,child:Text('${step.$1}',style:TextStyle(color:step.$1==1||q!=null?Colors.white:null))),title:Text(step.$2)))]),
    SurfacePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     SectionLabel(c.tr('العميل','Customer'),Icons.person_outline),const SizedBox(height:8),
     if(!fromQuote&&q==null)OutlinedButton.icon(onPressed:busy?null:chooseCustomer,icon:const Icon(Icons.person_search),label:Text(party>0?name.text:c.tr('اختيار عميل مسجل','Choose registered customer'))),
     if(party==0&&!fromQuote&&q==null)TextField(controller:name,maxLength:100,decoration:InputDecoration(labelText:c.tr('اسم المشتري غير المسجل','Guest name'))),
     if(fromQuote||q!=null||party>0)Text(name.text.isEmpty?'#$party':name.text),
    ])),
    const SizedBox(height:10),SurfacePanel(child:Column(children:[SectionLabel(c.tr('عناصر الفاتورة','Invoice items'),Icons.receipt_long_outlined),
     for(final x in q==null?lines:maps(q['lines']))ListTile(contentPadding:EdgeInsets.zero,title:Text(titleOf(lines.where((v)=>v['productVariantId']==x['productVariantId']).firstOrNull??x)),subtitle:Text('× ${number(decimal(x['quantity']))}'),trailing:Text('${number(q==null?decimal(x['quantity'])*decimal(x['unitPrice']):decimal(x['total']))} ${q?['currency']??a.currency}')),
    ])),
    const SizedBox(height:10),
    if(q==null)SurfacePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     SectionLabel(c.tr('الخصم والدفع','Discount & payment'),Icons.payments_outlined),
     if(!fromQuote&&decimal(config['maxDiscountPercent'])>0)TextField(controller:discount,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:c.tr('الخصم (%)','Discount (%)'),helperText:'max ${config['maxDiscountPercent']}%')),
     if(!widget.quote)...[
      if(config['cash']==true&&config['cashShiftOpen']!=true)TextButton(onPressed:()=>c.open('W-cash'),child:Text(c.tr('فتح وردية نقدية من الصندوق','Open a shift in cashbox'))),
      if(config['cash']==true&&config['cashShiftOpen']!=true)TextButton(onPressed:()=>setState(()=>options=a.read('/api/agent/commercial/checkout-options',query:a.scoped())),child:Text(c.tr('تحديث طرق الدفع','Refresh payment options'))),
      if(methods.isEmpty)Text(c.tr('لا توجد طريقة دفع متاحة','No available payment method')),
      Wrap(spacing:6,children:[for(final x in methods)ChoiceChip(label:Text(payment(x)),selected:selected==x,onSelected:busy?null:(_)=>setState(()=>method=x))]),
      if(selected=='BankTransfer')TextField(controller:bank,maxLength:150,decoration:InputDecoration(labelText:c.tr('مرجع التحويل','Bank reference'))),
      if(party>0&&config['credit']==true&&selected!='Credit')TextField(controller:paid,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:c.tr('المبلغ المدفوع (اختياري)','Paid amount (optional)'))),
      Text(c.tr('الدفع بالمحفظة يتم من حساب العميل عبر عرض سعر مؤهل.','Wallet payment requires the customer and an eligible quotation.'),style:Theme.of(c).textTheme.bodySmall),
     ],
     const SizedBox(height:12),FilledButton(onPressed:busy?null:()=>review(config,selected),child:Text(c.tr('معاينة من السيرفر','Server preview'))),
    ]))else SurfacePanel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     SectionLabel(c.tr('الإجمالي المعتمد من السيرفر','Server-confirmed total'),Icons.fact_check_outlined),Text('${number(decimal(q['total']))} ${q['currency']??a.currency}',style:Theme.of(c).textTheme.headlineSmall),
     if(!widget.quote)Text('${c.tr('المدفوع','Paid')}: ${number(body?['paidAmount'] is num?decimal(body?['paidAmount']):decimal(q['total']))}'),
     if(!widget.quote)Text('${c.tr('المتبقي','Remaining')}: ${number(decimal(q['total'])-(body?['paidAmount'] is num?decimal(body?['paidAmount']):decimal(q['total'])))}'),
     const SizedBox(height:12),if(!uncertain)OutlinedButton(onPressed:busy?null:()=>setState(()=>{preview=null,body=null,confirmation=null}),child:Text(c.tr('تعديل البيانات','Edit'))),
     FilledButton(onPressed:busy?null:submit,child:Text(uncertain?c.tr('إعادة نفس العملية','Retry same operation'):widget.quote?c.tr('حفظ العرض','Save quote'):c.tr('تأكيد البيع','Confirm sale'))),
    ])),
    if(busy)const LinearProgressIndicator(),if(failure!=null)Padding(padding:const EdgeInsets.all(8),child:Text(errorMessage(c,failure),style:TextStyle(color:Theme.of(c).colorScheme.error))),
   ]);
  }));
 }
}
