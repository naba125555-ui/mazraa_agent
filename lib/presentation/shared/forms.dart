import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../application/agent_app.dart';
import '../../application/workflows.dart';
import '../../domain/models.dart';
import '../navigation.dart';
import 'labels.dart';
import 'paged_records.dart';
import 'product_thumbnail.dart';
import 'scope.dart';
import 'widgets.dart';
import 'scanner.dart';
import '../../rebuild/workspace.dart' show SurfacePanel, SectionLabel, green;

bool _canRun(AgentApp app, Operation operation) =>
    app.signedIn &&
    (!operation.doctor || app.access.doctor) &&
    (!operation.scope || app.grant != null) &&
    (operation.cap == 0 || app.allows(operation.cap)) &&
    (!operation.dispenser || app.access.dispenser);

String? auctionScheduleMessage(BuildContext context, Json values) =>
    switch (auctionScheduleIssue(values, DateTime.now())) {
      AuctionScheduleIssue.missing => context.tr('اختر تاريخ ووقت البداية والنهاية.', 'Choose a start and end date and time.'),
      AuctionScheduleIssue.pastStart => context.tr('وقت بداية المزاد يجب أن يكون في المستقبل.', 'The auction start must be in the future.'),
      AuctionScheduleIssue.invalidEnd => context.tr('وقت نهاية المزاد يجب أن يكون بعد بدايته.', 'The auction end must be after the start.'),
      AuctionScheduleIssue.duration => context.tr('مدة المزاد لا يمكن أن تتجاوز 30 يومًا.', 'An auction cannot exceed 30 days.'),
      null => null,
    };

class CompactOperationScope extends InheritedWidget {
 const CompactOperationScope({super.key,required super.child});
 static bool active(BuildContext c)=>c.dependOnInheritedWidgetOfExactType<CompactOperationScope>()!=null;
 @override bool updateShouldNotify(CompactOperationScope oldWidget)=>false;
}

Future<Json?> openOperation(
  BuildContext context, String key, {int? id, Json seed = const {}, Json initial = const {}}
) async {
  final operation = operations[key]!;
  if (!_canRun(context.app, operation) || operation.path.contains('{id}') && (id ?? 0) <= 0) {
    toast(context, context.tr(
      'هذه العملية غير متاحة في نطاق العمل الحالي.',
      'This operation is unavailable in the current work context.',
    ));
    return null;
  }
  if(CompactOperationScope.active(context)&&operation.fields.every((f)=>f.kind!=InputKind.lines&&f.kind!=InputKind.photos)&&operation.fields.length<=5){
    return showModalBottomSheet<Json>(context:context,isScrollControlled:true,useSafeArea:true,isDismissible:false,enableDrag:false,builder:(_)=>FractionallySizedBox(heightFactor:.86,child:OperationPage(operation:operation,id:id,seed:seed,initial:initial,compactSheet:true)));
  }
  return Navigator.of(context).push<Json>(MaterialPageRoute(
    builder: (_) => OperationPage(operation: operation, id: id, seed: seed, initial: initial),
  ));
}

class OperationPage extends StatefulWidget{
  const OperationPage({super.key,required this.operation,this.id,this.seed=const {},this.initial=const {},this.embedded=false,this.compactSheet=false});
  final Operation operation;final int? id;final Json seed,initial;final bool embedded,compactSheet;
  @override State<OperationPage> createState()=>_OperationPageState();
}
class _OperationPageState extends State<OperationPage>{
  final form=GlobalKey<FormState>();late Json values;bool busy=false,review=false;Object? error;Json? quoted;
  int? responseVersion;
  String? auctionRequestId;
  int? openedScope;
  @override void didChangeDependencies(){super.didChangeDependencies();openedScope??=context.app.scopeRevision;}
  @override void initState(){super.initState();values={for(final f in widget.operation.fields)f.key:f.initial,...widget.initial};}
  Future<void> submit()async{
    final app = context.app, op = widget.operation;
    if (busy || openedScope!=app.scopeRevision || !_canRun(app, op) || (op.key == 'handover' && widget.seed['canComplete'] != true)) return;
    if(!review){if(!form.currentState!.validate())return;form.currentState!.save();}
    if (op.key == 'auction' && auctionRequestId == null) {
      final problem = auctionScheduleMessage(context, values);
      if (problem != null) {
        setState(() {
          review = false;
          error = Failure(422, problem);
        });
        return;
      }
    }
    if(widget.operation.fields.any((f)=>f.kind==InputKind.boolean&&f.key.startsWith('items')&&values[f.key]!=true)){
      toast(context,context.tr('يجب توثيق التحقق الفعلي أولًا.','Confirm the physical verification first.'));return;
    }
    if(!review){
      if(op.key=='sale'){
        setState((){busy=true;error=null;});
        try{
          final body=prepareBody(op,values,widget.seed,app.grantId,app.repo.session?.userId);
          final existing=numId(values['quoteId']);
          quoted=obj(existing>0?await app.read('/api/agent/commercial/quotes/$existing'):
            await app.execute('/api/agent/commercial/quotes',body,title:context.tr('مراجعة سعر البيع','Sale price review')));
          values['quoteId']=quoted!['id'];
          values['paidAmount']??=values['paymentMethod']=='Credit'?0:payload(quoted!)['total'];
          if(mounted)setState(()=>review=true);
        }catch(e){if(mounted)setState(()=>error=e);}
        finally{if(mounted)setState(()=>busy=false);}
      }else{setState(()=>review=true);}return;
    }
    if (op.path.contains('{id}') && (widget.id ?? 0) <= 0) return;
    if(op.key=='dispatchSupply'){
      final requested=maps(payload(widget.seed)['lines']);
      final batches=maps(values['batches']);
      final totals=<int,double>{};
      for(final batch in batches){final variant=numId(batch['productVariantId']);totals[variant]=(totals[variant]??0)+decimal(batch['quantity']);}
      if(batches.isEmpty||totals.length!=requested.length||requested.any((l)=>(decimal(l['quantity'])-(totals[numId(l['productVariantId'])]??0)).abs()>0.000001)||batches.map((x)=>numId(x['batchId'])).toSet().length!=batches.length){
        setState(()=>error=Failure(422,context.tr('يجب مطابقة كميات الدفعات المصروفة مع كل الأصناف المعتمدة، دون تكرار دفعة.','Dispatched batch totals must match the approved items without duplicate batches.')));return;
      }
    }
    setState((){busy=true;error=null;});
    try{
      final body=prepareBody(op,values,widget.seed,app.grantId,app.repo.session?.userId);
      if (responseVersion != null) body['version'] = responseVersion;
      auctionRequestId ??= uuid();
      final result=obj(await app.execute(op.path.replaceAll('{id}','${widget.id}'),body,method:op.method,
        title:app.tr(op.ar,op.en),requestId:auctionRequestId));
      if(!mounted)return;
      if (result['accepted'] == false) {
        setState(() {
          responseVersion = result['version'] is num ? numId(result['version']) : null;
          review = false;
          auctionRequestId = null; // A definitive rejection permits a new corrected command.
          error = Failure(422, context.tr('رفض السيرفر رمز التحقق. راجع الرمز وأعد المحاولة.', 'The server rejected the verification code. Check the code and try again.'));
        });
        return;
      }
      final open=NavScope.of(context);
      if(op.key=='sale'){app.basket.clear();app.sale={};}
      toast(context,context.tr('تمت العملية بنجاح','Operation confirmed'));Navigator.pop(context,result);
      if(op.key=='sale'&&numId(result['documentId'])>0)open('T07',id:numId(result['documentId']));
    }catch(e){
      if(mounted)setState((){
        if (e is Failure && !e.uncertain) auctionRequestId = null;
        error=e;
      });
    }finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context){final op=widget.operation,app=context.app;
    final allowed = openedScope==app.scopeRevision && _canRun(app, op) && (op.key != 'handover' || widget.seed['canComplete'] == true);
    if (!allowed) {
      final denial = PageBody(children: [
        Notice(context.tr('لا تملك صلاحية هذه العملية في نطاق العمل الحالي.','This operation is unavailable in this work context.'),error: true),
      ]);
      return widget.embedded ? denial : Scaffold(appBar: AppBar(title: Text(app.tr(op.ar, op.en))), body: denial);
    }
    final content=Form(key:form,child:PageBody(children:[
      if(CompactOperationScope.active(context))...[
       SurfacePanel(child:Row(children:[for(final item in [(0,context.tr('إدخال البيانات','Enter details')),(1,context.tr('المراجعة والتأكيد','Review & confirm'))])Expanded(child:Column(children:[CircleAvatar(radius:15,backgroundColor:(review?1:0)>=item.$1?Theme.of(context).colorScheme.primary:Theme.of(context).colorScheme.surfaceContainerHighest,child:Text('${item.$1+1}',style:TextStyle(color:(review?1:0)>=item.$1?Theme.of(context).colorScheme.onPrimary:Theme.of(context).colorScheme.onSurface))),const SizedBox(height:5),Text(item.$2,textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall)]))])),
       const SizedBox(height:12),
      ],
      if(op.key=='handover')Facts(widget.seed,fields:['paymentStatus','cashToCollect','currency']),
      if(op.key=='dispatchSupply')...[
       Heading(context.tr('الكميات المعتمدة','Approved quantities')),
       for(final line in maps(payload(widget.seed)['lines']))Facts(line,fields:['productVariantId','quantity']),
      ],
      if(op.version)Padding(padding:const EdgeInsets.only(bottom:14),child:StatusTag(str(widget.seed['status']))),
      if(op.key=='profile')Padding(padding:const EdgeInsets.only(bottom:16),child:BusyButton(icon:Icons.account_circle_outlined,label:context.tr('تحديث الصورة الشخصية','Update profile photo'),run:()async{
        final image=await ImagePicker().pickImage(source:ImageSource.gallery,maxWidth:1000,imageQuality:85);if(image==null)return;
        await app.repo.upload('/api/users/me/avatar',image.name,await image.readAsBytes(),{});await app.refreshAccess();
      })),
      if(review)...[
        Notice(context.tr('راجع البيانات قبل التأكيد. لن تُعتمد العملية إلا بعد تأكيد السيرفر.','Review before confirming. The operation is final only after server confirmation.')),
        const SizedBox(height:14),Facts({for(final e in values.entries)if(!e.key.toLowerCase().contains('password')&&!['code','accessCode'].contains(e.key))e.key:e.value}),if(op.key=='password')Text(context.tr('تم إخفاء كلمات المرور في المعاينة.','Passwords are hidden in this preview.')),const SizedBox(height:12),
        if(quoted!=null)...[Heading(context.tr('العرض النهائي والضريبة','Final quote and tax')),RecordDetails(payload(quoted!))],
        for(final field in op.fields.where((f)=>f.kind==InputKind.lines))...[
          Heading(word(context,field.key)),for(final row in maps(values[field.key]))Padding(padding:const EdgeInsets.only(bottom:10),child:Facts(row))],
        TextButton(onPressed:busy||auctionRequestId!=null?null:()=>setState((){review=false;error=null;if(op.key=='sale'){values['quoteId']=null;quoted=null;}}),child:Text(context.tr('تعديل البيانات','Edit details'))),
      ],
      Offstage(offstage:review,child:Column(children:[for(final field in op.fields.where((f)=>!(op.key=='return'&&widget.id!=null&&f.key=='originalDocumentId')&&!(op.key=='visitState'&&widget.seed['status']=='Scheduled'&&['diagnosis','findings','treatment','recommendations'].contains(f.key))))Padding(padding:const EdgeInsets.only(bottom:15),
        child:InputControl(spec:field,value:values[field.key],parentValues:{
          ...values, '_sourceLines':payload(widget.seed)['lines'],
          '_batchPurpose':switch (op.key) {
            'sale' || 'quote' => 'sale',
            'transfer' || 'dispatchSupply' => 'transfer',
            'stockCount' => 'count',
            'dispense' || 'releasePrescription' => 'dispense',
            _ => 'inventory',
          },
        },onChanged:(v)=>setState(()=>values[field.key]=v)))])),
      if(error!=null)...[Notice(failureText(context,error!),error:true),const SizedBox(height:14)],
      FilledButton.icon(onPressed:!allowed||busy?null:submit,
        icon:busy?const SizedBox.square(dimension:18,child:CircularProgressIndicator(strokeWidth:2)):Icon(review?Icons.verified_outlined:Icons.fact_check_outlined),
        label:Text(review?context.tr('تأكيد العملية','Confirm operation'):context.tr('مراجعة البيانات','Review details'))),
      if(op.key=='note')TextButton.icon(onPressed:busy?null:()async{
        if(!form.currentState!.validate())return;form.currentState!.save();
        await app.saveNote({'caseId':widget.id,...values});if(!context.mounted)return;
        toast(context,context.tr('حُفظت مسودة لمدة 24 ساعة','Draft saved for 24 hours'));Navigator.pop(context);
      },icon:const Icon(Icons.save_outlined),label:Text(context.tr('حفظ مسودة محلية','Save a local draft'))),
    ]));
    if(widget.embedded)return content;
    return Scaffold(appBar:AppBar(title:Text(app.tr(op.ar,op.en)),leading:widget.compactSheet?IconButton(onPressed:busy?null:()=>Navigator.pop(context),icon:const Icon(Icons.close)):null),body:CompactOperationScope.active(context)?content:BotanicalBackground(child:content));
  }
}

class InputControl extends StatelessWidget{
  const InputControl({super.key,required this.spec,required this.value,required this.onChanged,this.parentValues=const {},this.onRecordSelected});
  final ValueChanged<Json>? onRecordSelected;
  final InputSpec spec;final Object? value;final ValueChanged<Object?> onChanged;final Json parentValues;
  @override Widget build(BuildContext context){final f=spec;final title=switch(f.source){
      'auctionProducts'=>context.tr('اختر صنفًا من المخزن','Choose a warehouse item'),
      'auctionAnimals'=>context.tr('اختر حيوانًا من حسابك','Choose one of your animals'),
      _=>word(context,f.key),
    };
    switch(f.kind){
      case InputKind.boolean:return SwitchListTile.adaptive(contentPadding:const EdgeInsets.symmetric(horizontal:10),
        title:Text(title),value:value==true,onChanged:onChanged);
      case InputKind.choice:return DropdownButtonFormField<String>(initialValue:f.options.contains(value)?str(value):null,
        isExpanded:true,decoration:InputDecoration(labelText:title),items:[for(final item in f.options.where((v)=>v!='Credit'||context.app.allows(Cap.credit)))DropdownMenuItem(value:item,child:Text(word(context,item)))],
        onChanged:onChanged,validator:(v)=>f.required&&v==null?context.tr('اختر قيمة','Choose a value'):null);
      case InputKind.date:return FormField<String>(initialValue:value as String?,validator:(v)=>f.required&&(v==null||v.isEmpty)?context.tr('اختر التاريخ والوقت','Choose date and time'):null,
        builder:(state)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[OutlinedButton.icon(onPressed:()async{
          final now=DateTime.now(),old=DateTime.tryParse(str(value))?.toLocal();
          final date=await showDatePicker(context:context,initialDate:old??now,firstDate:DateTime(2020),lastDate:DateTime(now.year+5));
          if(date==null||!context.mounted)return;
          final time=await showTimePicker(context:context,initialTime:TimeOfDay.fromDateTime(old??now));if(time==null)return;
          final result=DateTime(date.year,date.month,date.day,time.hour,time.minute).toUtc().toIso8601String();state.didChange(result);onChanged(result);
        },icon:const Icon(Icons.event_outlined),label:Text(value==null?title:'$title · ${display(context,value)}')),
          if(state.hasError)Text(state.errorText!,style:TextStyle(color:Theme.of(context).colorScheme.error))]));
      case InputKind.reference:return FormField<int>(initialValue:value==null?null:numId(value),validator:(v)=>f.required&&(v??0)<=0?context.tr('اختر السجل','Select a record'):null,
        builder:(state)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Wrap(crossAxisAlignment:WrapCrossAlignment.center,children:[OutlinedButton.icon(onPressed:()async{
          final result=await chooseReference(context,f.source!,parentValues:parentValues);if(result==null||!state.mounted)return;
          final id=numId(result['id']);state.didChange(id);onChanged(id);onRecordSelected?.call(result);
        },icon:const Icon(Icons.search),label:Text(value==null?title:'$title · #$value')),
          if(!f.required&&value!=null)IconButton(icon:const Icon(Icons.close),
            tooltip:context.tr('مسح الاختيار','Clear selection'),onPressed:(){state.didChange(null);onChanged(null);})]),
          if(state.hasError)Text(state.errorText!,style:TextStyle(color:Theme.of(context).colorScheme.error))]));
      case InputKind.lines:return LineItems(mode:f.mode!,value:maps(value),onChanged:onChanged,parentValues:parentValues);
      case InputKind.photos:return PhotoCollector(value:value is List?(value as List).map(numId).toList():[],items:maps(parentValues['items']),onChanged:onChanged);
      default:return TextFormField(key:ValueKey('${f.key}:${f.key=='code'||f.key=='accessCode'?value:''}'),initialValue:value==null?'':str(value),decoration:InputDecoration(labelText:title,
          suffixText:f.required?null:context.tr('اختياري','Optional'),suffixIcon:f.key=='code'||f.key=='accessCode'?IconButton(icon:const Icon(Icons.qr_code_scanner),onPressed:()async{final code=await scanCode(context);if(code!=null)onChanged(code);}):null),
        obscureText:f.key.toLowerCase().contains('password'),autocorrect:!f.key.toLowerCase().contains('password'),enableSuggestions:!f.key.toLowerCase().contains('password'),
        maxLines:f.kind==InputKind.longText?4:1,maxLength:f.kind==InputKind.longText?4000:200,
        textDirection:[InputKind.integer,InputKind.number].contains(f.kind)?TextDirection.ltr:null,
        keyboardType:f.kind==InputKind.integer?TextInputType.number:f.kind==InputKind.number?const TextInputType.numberWithOptions(decimal:true,signed:true):TextInputType.multiline,
        validator:(text){final t=(text??'').trim();if(f.required&&t.isEmpty)return context.tr('هذا الحقل مطلوب','This field is required');
          if(f.key=='newPassword'&&t.length<8)return context.tr('ثمانية أحرف على الأقل','At least eight characters');
          if(f.key=='email'&&!t.contains('@'))return context.tr('أدخل بريدًا صالحًا','Enter a valid email');
          if(t.isNotEmpty&&f.kind==InputKind.integer&&int.tryParse(normalizeNumber(t))==null)return context.tr('أدخل رقمًا صحيحًا','Enter a whole number');
          if(t.isNotEmpty&&f.kind==InputKind.number&&double.tryParse(normalizeNumber(t))==null)return context.tr('أدخل رقمًا صالحًا','Enter a valid number');return null;},
        onSaved:(text){final t=(text??'').trim();onChanged(t.isEmpty?null:f.kind==InputKind.integer?int.parse(normalizeNumber(t)):
          f.kind==InputKind.number?double.parse(normalizeNumber(t)):t);},
        onChanged:(text){if((f.kind==InputKind.text||f.kind==InputKind.longText)&&f.key!='code'&&f.key!='accessCode')onChanged(text);});
    }
  }
}
String normalizeNumber(String value){const arabic='٠١٢٣٤٥٦٧٨٩',persian='۰۱۲۳۴۵۶۷۸۹';
  for(var i=0;i<10;i++){value=value.replaceAll(arabic[i],'$i').replaceAll(persian[i],'$i');}return value.replaceAll('٫','.');}

Future<Json?> chooseReference(BuildContext context,String source,{Json parentValues=const {}})=>showModalBottomSheet<Json>(context:context,
  isScrollControlled:true,useSafeArea:true,builder:(_)=>FractionallySizedBox(heightFactor:.88,child:ReferencePicker(source:source,parentValues:parentValues)));
class ReferencePicker extends StatefulWidget{
  const ReferencePicker({super.key,required this.source,this.parentValues=const {}});final String source;final Json parentValues;
  @override State<ReferencePicker> createState()=>_ReferencePickerState();
}
class _ReferencePickerState extends State<ReferencePicker>{
  String search = '';
  Timer? debounce;
  int? openedScope;

  ({String path, String? purpose})? get directory => switch (widget.source) {
    'suppliers' => (path: 'suppliers', purpose: null),
    'proposalSuppliers' => (path: 'suppliers', purpose: 'proposal'),
    'statementSuppliers' => (path: 'suppliers', purpose: 'statement'),
    'customers' => (path: 'customers', purpose: null),
    'statementCustomers' => (path: 'customers', purpose: 'statement'),
    'warehouses' => (path: 'transfer-destinations', purpose: null),
    'batches' => (path: 'stock-batches', purpose: str(widget.parentValues['_batchPurpose']).isEmpty ? 'inventory' : str(widget.parentValues['_batchPurpose'])),
    _ => null,
  };

  String? get auctionDirectory => switch (widget.source) {
    'auctionProducts' => 'auction-products',
    'auctionAnimals' => 'auction-animals',
    _ => null,
  };

  String? emptyAuctionMessage(BuildContext context) {
    if (auctionDirectory == null) return null;
    if (search.isNotEmpty) return context.tr('لا توجد نتائج مطابقة. جرّب اسمًا آخر.', 'No matching results. Try another name.');
    return widget.source == 'auctionAnimals'
        ? context.tr('لا توجد حيوانات مسجّلة باسمك ومتاحة للمزاد.', 'You have no registered animals available for auction.')
        : context.tr('لا توجد أصناف متاحة للمزاد في هذا المخزن.', 'This warehouse has no items available for auction.');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    openedScope ??= context.app.scopeRevision;
  }

  @override
  void dispose() {
    debounce?.cancel();
    super.dispose();
  }

  Future<dynamic> load() async {
    final app = context.app;
    switch (widget.source) {
      case 'products': return app.read('/api/product-variants');
      case 'documents': return app.all('/api/agent/commerce/documents', query: app.scoped());
      case 'originalItems': return (await app.record('document', numId(widget.parentValues['originalDocumentId'])))['items'];
      case 'transferLines':
        return [for (final line in maps(widget.parentValues['_sourceLines']))
          if (decimal(line['sent']) > decimal(line['received']) + decimal(line['resolved']))
            {...line, 'id':line['batchId'], 'name':line['batchNumber'],
             'remaining':decimal(line['sent'])-decimal(line['received'])-decimal(line['resolved'])}];
      case 'purchaseLines':
        return [for (final line in maps(widget.parentValues['_sourceLines']))
          if (decimal(line['quantity']) > decimal(line['received']))
            {...line, 'id':line['productVariantId'], 'remaining':decimal(line['quantity'])-decimal(line['received'])}];
      default: return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    if (openedScope != app.scopeRevision) {
      return PageBody(children: [Notice(context.tr('تغيّر نطاق العمل. افتح الاختيار مجددًا.', 'Work scope changed. Reopen the picker.'))]);
    }
    final remote = directory;
    final auction = auctionDirectory;
    if (auction != null && !app.allows(Cap.auction)) {
      return PageBody(children: [Notice(context.tr(
        'هذا المخزن لا يتضمن تفويض المزاد. اختر مخزنًا مفوّضًا أو حدّث الصلاحيات.',
        'This warehouse has no auction authorization. Switch to an authorized warehouse or refresh access.',
      ))]);
    }
    final endpoint = auction != null ? '/api/agent/marketplace/$auction'
        : remote == null ? null : '/api/agent/directory/${remote.path}';
    Widget tile(Json row) => RecordTile(row, onTap: () => Navigator.pop(context, row),
      imageUrls: productImages(row), subtitle: str(row['sku'] ?? row['code'] ?? row['species']));
    return Column(children: [
      if (auction != null) Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Heading(widget.source == 'auctionAnimals'
          ? context.tr('حيواناتي المتاحة للمزاد','My animals available for auction')
          : context.tr('أصناف المخزن رقم ${app.grant!.warehouse}','Items in warehouse ${app.grant!.warehouse}')),
      ),
      Padding(padding: const EdgeInsets.all(16), child: TextField(
        decoration: InputDecoration(prefixIcon: const Icon(Icons.search), counterText: '',
          hintText: widget.source == 'customers'
              ? context.tr('الاسم أو الهاتف أو البريد الكامل', 'Name or exact phone or email')
              : context.tr('ابحث بالاسم', 'Search by name')),
        maxLength: auction == null ? null : 100,
        onChanged: (text) {
          debounce?.cancel();
          debounce = Timer(const Duration(milliseconds: 240), () {
            if (mounted) setState(() => search = text.trim());
          });
        },
      )),
      Expanded(child: endpoint != null
        ? PagedRecords(
          key: ValueKey('${widget.source}:$search'),
          emptyText: emptyAuctionMessage(context),
          loadPage: (afterId) => app.cursorPage(endpoint,
            afterId: afterId, query: app.scoped({
              if (search.isNotEmpty) 'search': search,
              if (remote?.purpose != null) 'purpose': remote?.purpose,
            })),
          itemBuilder: tile,
        )
        : Resource(load: load, builder: (data, refresh) {
          final result = rows(data).where((row) =>
              '${titleOf(row)} ${row['id']} ${row['sku']}'.toLowerCase().contains(search.toLowerCase())).toList();
          return PageBody(children: result.isEmpty ? [const Empty()] : [for (final row in result) tile(row)]);
        })),
    ]);
  }
}

class LineItems extends StatefulWidget{
  const LineItems({super.key,required this.mode,required this.value,required this.onChanged,this.parentValues=const {}});
  final String mode;final List<Json> value;final ValueChanged<Object?> onChanged;final Json parentValues;
  @override State<LineItems> createState()=>_LineItemsState();
}
class _LineItemsState extends State<LineItems>{
  List<InputSpec> get fields=>switch(widget.mode){
    'stock'=>[const InputSpec('batchId',kind:InputKind.reference,source:'batches'),const InputSpec('quantity',kind:InputKind.number)],
    'count'=>[const InputSpec('batchId',kind:InputKind.reference,source:'batches'),const InputSpec('counted',kind:InputKind.number)],
    'prescription'=>[const InputSpec('productVariantId',kind:InputKind.reference,source:'products'),const InputSpec('quantity',kind:InputKind.number),const InputSpec('instructions',kind:InputKind.longText)],
    'transferReceipt'=>[const InputSpec('batchId',kind:InputKind.reference,source:'transferLines'),const InputSpec('quantity',kind:InputKind.number)],
    'purchaseReceipt'=>[const InputSpec('productVariantId',kind:InputKind.reference,source:'purchaseLines'),const InputSpec('quantity',kind:InputKind.number),
      const InputSpec('unitCost',kind:InputKind.number),const InputSpec('batchNumber'),const InputSpec('expiryDate',kind:InputKind.date)],
    'purchase'=>[const InputSpec('productVariantId',kind:InputKind.reference,source:'products'),const InputSpec('quantity',kind:InputKind.number),
      const InputSpec('unitCost',kind:InputKind.number),const InputSpec('batchNumber'),const InputSpec('expiryDate',kind:InputKind.date,required:false)],
    'return'=>[const InputSpec('originalItemId',kind:InputKind.reference,source:'originalItems'),const InputSpec('quantity',kind:InputKind.number)],
    'auction'=>[const InputSpec('productVariantId',kind:InputKind.reference,source:'auctionProducts',required:false),const InputSpec('animalId',kind:InputKind.reference,source:'auctionAnimals',required:false),
      const InputSpec('startPrice',kind:InputKind.number),const InputSpec('reservePrice',kind:InputKind.number,required:false),const InputSpec('minBidIncrement',kind:InputKind.number)],
    _=>[const InputSpec('productVariantId',kind:InputKind.reference,source:'products'),const InputSpec('quantity',kind:InputKind.number)],
  };
  Future<void> edit([int? index])async{
    final key=GlobalKey<FormState>(),values=<String,dynamic>{...?indexValue(index)};
    final result=await showModalBottomSheet<Json>(context:context,isScrollControlled:true,useSafeArea:true,builder:(c)=>StatefulBuilder(builder:(c,setModal)=>
      Padding(padding:EdgeInsets.fromLTRB(18,0,18,MediaQuery.viewInsetsOf(c).bottom+24),child:SingleChildScrollView(child:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
        Heading(c.tr('تفاصيل البند','Line details')),for(final field in fields)Padding(padding:const EdgeInsets.only(bottom:13),child:InputControl(
          spec:field,value:values[field.key],parentValues:widget.parentValues,onChanged:(v)=>setModal((){
            values[field.key]=v;
            if(widget.mode=='auction'&&v!=null){
              if(field.key=='animalId') values.remove('productVariantId');
              if(field.key=='productVariantId') values.remove('animalId');
            }
          }),
          onRecordSelected:field.key=='batchId' ? (row)=>values['productVariantId']=row['productVariantId'] : null,
        )),
        FilledButton(onPressed:()async{
          if(!key.currentState!.validate())return;key.currentState!.save();
          if(widget.mode=='auction'&&((values['animalId']==null)==(values['productVariantId']==null))){toast(c,c.tr('اختر حيوانًا أو منتجًا واحدًا للبند.','Choose exactly one animal or product.'));return;}
          if (['stock','transferReceipt'].contains(widget.mode) && numId(values['productVariantId']) <= 0) return;
          if (['transferReceipt','purchaseReceipt'].contains(widget.mode)) {
            final transfer = widget.mode=='transferReceipt';
            final key = transfer ? 'batchId' : 'productVariantId';
            final source = maps(widget.parentValues['_sourceLines'])
                .where((line)=>line[key]==values[key]).firstOrNull;
            final remaining = source == null ? 0.0 : transfer
                ? decimal(source['sent'])-decimal(source['received'])-decimal(source['resolved'])
                : decimal(source['quantity'])-decimal(source['received']);
            if (decimal(values['quantity']) <= 0 || decimal(values['quantity']) > remaining
                || (!transfer && (decimal(values['unitCost']) < 0 || decimal(values['unitCost']) > decimal(source?['unitCost'])))) {
              toast(c,c.tr('الكمية أو التكلفة تتجاوز البند المعتمد.', 'Quantity or cost is outside the approved line.'));
              return;
            }
          }
          if(c.mounted)Navigator.pop(c,values);
        },child:Text(c.tr('حفظ البند','Save line'))),
      ]))))));
    if(result==null||!mounted)return;final updated=widget.value.map((e)=>Map<String,dynamic>.from(e)).toList();
    if(index==null){updated.add(result);}else{updated[index]=result;}widget.onChanged(updated);
  }
  Json? indexValue(int? index)=>index==null?null:widget.value[index];
  @override Widget build(BuildContext context)=>FormField<List<Json>>(initialValue:widget.value,
    validator:(_)=>widget.value.isEmpty?context.tr('أضف بندًا واحدًا على الأقل','Add at least one line'):null,builder:(state)=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Heading(context.tr('البنود والكميات','Items and quantities')),
      for(var i=0;i<widget.value.length;i++)Padding(padding:const EdgeInsets.only(bottom:10),child:Panel(child:Column(children:[
        Row(children:[Expanded(child:Text('#${i+1}')),IconButton(onPressed:()=>edit(i),icon:const Icon(Icons.edit_outlined)),
          IconButton(onPressed:(){final updated=[...widget.value]..removeAt(i);widget.onChanged(updated);},icon:const Icon(Icons.delete_outline))]),
        for(final e in widget.value[i].entries)Fact(e.key,e.value),
      ]))),
      OutlinedButton.icon(onPressed:()=>edit(),icon:const Icon(Icons.add),label:Text(context.tr('إضافة بند','Add item'))),
      if(state.hasError)Text(state.errorText!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
    ]));
}

class PhotoCollector extends StatefulWidget{
  const PhotoCollector({super.key,required this.value,required this.items,required this.onChanged});
  final List<int> value;final List<Json> items;final ValueChanged<Object?> onChanged;
  @override State<PhotoCollector> createState()=>_PhotoCollectorState();
}
class _PhotoCollectorState extends State<PhotoCollector>{
  bool uploading=false;
  Future<void> capture(ImageSource source)async{
    if(widget.items.isEmpty){toast(context,context.tr('أضف المعروض أولًا لربط الصورة به.','Add a lot before uploading its photo.'));return;}
    if(widget.value.length>=20){toast(context,context.tr('يمكن إرفاق 20 صورة للمزاد.','An auction can have up to 20 photos.'));return;}
    final app=context.app, scope=app.scopeRevision;
    final lot=await showModalBottomSheet<Json>(context:context,builder:(c)=>ListView(shrinkWrap:true,children:[
      for(final item in widget.items)ListTile(title:Text('#${item['productVariantId']??item['animalId']}'),
        leading:Icon(item['animalId']==null?Icons.inventory_2_outlined:Icons.pets_outlined),onTap:()=>Navigator.pop(c,item))]));
    if(lot==null||!mounted||app.scopeRevision!=scope)return;
    setState(()=>uploading=true);
    try{
      final image=await ImagePicker().pickImage(source:source,maxWidth:1600,imageQuality:82);
      if(image==null||!mounted||app.scopeRevision!=scope)return;
      final bytes=await image.readAsBytes();
      if(!mounted||app.scopeRevision!=scope)return;
      if(bytes.length>5*1024*1024)throw Failure(422,context.tr('اختر صورة أصغر من 5 ميغابايت.','Choose a photo smaller than 5 MB.'));
      final result=obj(await app.repo.upload('/api/Media/upload',image.name,bytes,{
        'kind':'Image','type':lot['animalId']==null?'ProductItem':'Animal','entityId':lot['animalId']??lot['productVariantId']}));
      if(!mounted||app.scopeRevision!=scope)return;
      final id=numId(result['id']);if(id<=0)throw Failure(422,context.tr('لم يُرجع السيرفر معرّف الصورة المرفوعة. أعد رفعها.','The server did not return an uploaded photo ID. Upload it again.'));
      widget.onChanged([...widget.value,id]);
    }catch(e){if(mounted)toast(context,failureText(context,e));}finally{if(mounted)setState(()=>uploading=false);}
  }
  @override Widget build(BuildContext context)=>FormField<List<int>>(validator:(_)=>uploading
      ?context.tr('انتظر اكتمال رفع الصورة.','Wait for the current photo upload to complete.')
      :widget.value.isEmpty?context.tr('أضف صورة للمعروض','Add a lot photo'):null,
    builder:(state)=>Panel(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Heading(context.tr('صور المعروض','Lot photography')),
      if(uploading)const LinearProgressIndicator(),Wrap(spacing:8,children:[for(final id in widget.value)InputChip(label:Text('#$id'),avatar:const Icon(Icons.image_outlined),
        onDeleted:(){widget.onChanged([...widget.value]..remove(id));})]),
      Wrap(spacing:10,children:[OutlinedButton.icon(onPressed:uploading?null:()=>capture(ImageSource.camera),icon:const Icon(Icons.photo_camera_outlined),label:Text(context.tr('تصوير','Camera'))),
        OutlinedButton.icon(onPressed:uploading?null:()=>capture(ImageSource.gallery),icon:const Icon(Icons.photo_library_outlined),label:Text(context.tr('المعرض','Gallery')))]),
      if(state.hasError)Text(state.errorText!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
    ])));
}
