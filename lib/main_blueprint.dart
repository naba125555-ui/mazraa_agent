import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'blueprint/catalog.dart';
import 'blueprint/overlays.dart';
import 'blueprint/inputs.dart';
import 'blueprint/route_layouts.dart';
import 'blueprint/route_workspace.dart';

/// Isolated visual-review entrypoint. Never authenticates or sends API requests.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BlueprintApp());
}

const green = Color(0xff247650);
const amber = Color(0xffad741d);
const teal = Color(0xff287c88);
const roots = ['G06','B01','A01','V01','G08'];
const rootIcons = [Icons.home_rounded,Icons.storefront_rounded,Icons.gavel_rounded,Icons.medical_services_rounded,Icons.person_rounded];

Color sectionColor(String id) => switch(id[0]) {
  'A' => amber, 'V' => teal, _ => green,
};
IconData pageIcon(String id) {
  if(id=='G07') return Icons.notifications_outlined;
  if(id=='G09') return Icons.settings_outlined;
  if(id=='G10') return Icons.shield_outlined;
  if(id=='G11') return Icons.sync_rounded;
  if(id=='G12') return Icons.support_agent_rounded;
  if(id=='G15') return Icons.image_outlined;
  if(id=='G16') return Icons.qr_code_scanner_rounded;
  if(id=='B02'||id=='B03') return Icons.shopping_cart_outlined;
  if(['B04','B04D','B05'].contains(id)) return Icons.receipt_long_outlined;
  if(['B06','B07','B08','B09','B10','B10R','B10E','B11','B12'].contains(id)) return Icons.inventory_2_outlined;
  if(['B13','B14','B15','B16'].contains(id)) return Icons.local_shipping_outlined;
  if(['B20','B21','B22'].contains(id)) return Icons.people_outline;
  if(['B23','B24','B25','B26','B27','B28'].contains(id)) return Icons.account_balance_wallet_outlined;
  if(['B29','B30','B31','B32'].contains(id)) return Icons.inventory_outlined;
  if(['B33','B34','B35'].contains(id)) return Icons.lightbulb_outline;
  if(['B36','A10','V23'].contains(id)) return Icons.bar_chart_rounded;
  if(id=='A07'||id=='A05'||id=='V07'||id=='V08') return Icons.pets_rounded;
  if(id=='A08') return Icons.emoji_events_outlined;
  if(id=='V04'||id=='V05') return Icons.chat_bubble_outline;
  if(['V10','V11','V12','V12R','V12D'].contains(id)) return Icons.medication_outlined;
  if(['V13','V14','V15','V16','V17','V18'].contains(id)) return Icons.event_available_outlined;
  if(['V19','V20','V21','V22'].contains(id)) return Icons.vaccines_outlined;
  if(id.startsWith('A')) return Icons.gavel_rounded;
  if(id.startsWith('V')) return Icons.medical_services_outlined;
  return Icons.dashboard_outlined;
}

class BlueprintApp extends StatefulWidget {
  const BlueprintApp({super.key});
  @override State<BlueprintApp> createState()=>_BlueprintAppState();
}
class _BlueprintAppState extends State<BlueprintApp> {
  bool english=false, ready=false, introDone=false;
  ThemeMode mode=ThemeMode.system;
  String gate='G01';
  @override void initState(){super.initState();_load();}
  Future<void> _load() async {
    try {
      final p=await SharedPreferences.getInstance();
      if(!mounted)return;
      setState(() {
        english=p.getBool('blueprint.en')??false;
        introDone=p.getBool('blueprint.intro')??false;
        mode=ThemeMode.values.firstWhere((m)=>m.name==p.getString('blueprint.theme'),orElse:()=>ThemeMode.system);
      });
    } catch (_) {}
    if(mounted)setState((){ready=true;gate=introDone?'G03':'G02';});
  }
  Future<void> _save() async {
    try {
      final p=await SharedPreferences.getInstance();
      await p.setBool('blueprint.en',english);
      await p.setBool('blueprint.intro',introDone);
      await p.setString('blueprint.theme',mode.name);
    } catch (_) {}
  }
  void language(bool v){setState(()=>english=v);_save();}
  void appearance(ThemeMode v){setState(()=>mode=v);_save();}
  String tr(String a,String b)=>english?b:a;
  ThemeData theme(Brightness b){
    final scheme=ColorScheme.fromSeed(seedColor:green,brightness:b);
    return ThemeData(useMaterial3:true,colorScheme:scheme,fontFamily:'Cairo',
      scaffoldBackgroundColor:b==Brightness.light?const Color(0xfff4f7f3):const Color(0xff101a16),
      appBarTheme:AppBarTheme(centerTitle:false,backgroundColor:Colors.transparent,foregroundColor:scheme.onSurface,elevation:0),
      cardTheme:CardThemeData(elevation:0,color:scheme.surface,margin:EdgeInsets.zero,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(20),side:BorderSide(color:scheme.outlineVariant.withAlpha(120)))),
      inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:scheme.surfaceContainerLow,border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none),contentPadding:const EdgeInsets.symmetric(horizontal:15,vertical:15)),
      filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(minimumSize:const Size(0,50),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)))),
      bottomSheetTheme:BottomSheetThemeData(backgroundColor:scheme.surface,shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(26)))),
    );
  }
  @override Widget build(BuildContext context)=>MaterialApp(
    debugShowCheckedModeBanner:false,title:'Mazraa Agent • Blueprint',
    locale:Locale(english?'en':'ar'),supportedLocales:const [Locale('ar'),Locale('en')],
    localizationsDelegates:GlobalMaterialLocalizations.delegates,
    theme:theme(Brightness.light),darkTheme:theme(Brightness.dark),themeMode:mode,
    home:!ready?const _Splash():gate=='G02'?Intro(onDone:(){setState((){introDone=true;gate='G03';});_save();},english:english,onLanguage:language):
      gate=='G03'?SignIn(english:english,onLanguage:language,onPreview:()=>setState(()=>gate='G05')):
      gate=='G05'?Eligibility(english:english,onEnter:()=>setState(()=>gate='G06'),onBack:()=>setState(()=>gate='G03')):
      Workspace(english:english,mode:mode,onLanguage:language,onTheme:appearance,onExit:()=>setState(()=>gate='G03')),
  );
}
class _Splash extends StatelessWidget {
  const _Splash();
  @override Widget build(BuildContext context)=>const Scaffold(body:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[BrandMark(size:92),SizedBox(height:24),Text('مزرعتي',style:TextStyle(fontSize:27,fontWeight:FontWeight.w800)),SizedBox(height:24),CircularProgressIndicator()])));
}
class BrandMark extends StatelessWidget {
  const BrandMark({super.key,this.size=52}); final double size;
  @override Widget build(BuildContext context)=>Container(width:size,height:size,decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xff348a5b),Color(0xff185039)],begin:Alignment.topLeft,end:Alignment.bottomRight),borderRadius:BorderRadius.circular(size*.30)),child:Icon(Icons.eco_rounded,size:size*.61,color:Colors.white));
}
class PreviewNotice extends StatelessWidget {
  const PreviewNotice({super.key,required this.english});final bool english;
  @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:9),decoration:BoxDecoration(color:Theme.of(context).colorScheme.secondaryContainer,borderRadius:BorderRadius.circular(12)),child:Row(children:[const Icon(Icons.design_services_outlined,size:19),const SizedBox(width:8),Expanded(child:Text(english?'Design preview • no live data or transactions':'معاينة التصميم فقط · لا بيانات أو عمليات حقيقية',style:Theme.of(context).textTheme.labelMedium))]));
}
class Intro extends StatefulWidget {
  const Intro({super.key,required this.onDone,required this.english,required this.onLanguage});final VoidCallback onDone;final bool english;final ValueChanged<bool> onLanguage;
  @override State<Intro> createState()=>_IntroState();
}
class _IntroState extends State<Intro> {
  int page=0;final controller=PageController();
  @override void dispose(){controller.dispose();super.dispose();}
  final names=['فرعك بين يديك','مزادات أكثر تنظيمًا','رعاية بيطرية متكاملة'];
  final namesEn=['Your branch in your hands','Organized auctions','Connected veterinary care'];
  final descriptions=['أدر البيع والمخزون والتغذية والصناديق من مكان واحد.','أنشئ المزادات وتابع المراجعة والمزايدات والتسليم.','تابع الاستشارات والوصفات والزيارات والحملات الميدانية.'];
  final descriptionsEn=['Manage sales, inventory, stock requests and cashboxes.','Create auctions, follow reviews, bidding and handover.','Manage consultations, prescriptions, visits and campaigns.'];
  @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Padding(padding:const EdgeInsets.all(22),child:Column(children:[
    Row(children:[const BrandMark(size:44),const SizedBox(width:10),const Text('مزرعتي',style:TextStyle(fontSize:21,fontWeight:FontWeight.w800)),const Spacer(),TextButton(onPressed:()=>widget.onLanguage(!widget.english),child:Text(widget.english?'العربية':'EN')),TextButton(onPressed:widget.onDone,child:Text(widget.english?'Skip':'تخطي'))]),
    Expanded(child:PageView.builder(controller:controller,itemCount:3,onPageChanged:(i)=>setState(()=>page=i),itemBuilder:(c,i)=>Column(mainAxisAlignment:MainAxisAlignment.center,children:[
      Container(height:215,width:double.infinity,decoration:BoxDecoration(color:[green,amber,teal][i].withAlpha(22),borderRadius:BorderRadius.circular(32)),child:Stack(alignment:Alignment.center,children:[Positioned(top:20,right:18,child:Icon(Icons.eco_outlined,size:70,color:[green,amber,teal][i].withAlpha(55))),Icon([Icons.storefront_rounded,Icons.gavel_rounded,Icons.medical_services_rounded][i],size:108,color:[green,amber,teal][i]),Positioned(bottom:18,left:18,child:Icon(Icons.auto_awesome_outlined,size:42,color:[green,amber,teal][i].withAlpha(100)))])),
      const SizedBox(height:28),Text(widget.english?namesEn[i]:names[i],textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800)),const SizedBox(height:10),Text(widget.english?descriptionsEn[i]:descriptions[i],textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodyLarge),
    ]))),
    Row(mainAxisAlignment:MainAxisAlignment.center,children:List.generate(3,(i)=>AnimatedContainer(duration:const Duration(milliseconds:200),margin:const EdgeInsets.all(4),width:i==page?30:8,height:8,decoration:BoxDecoration(color:i==page?green:Theme.of(context).colorScheme.outlineVariant,borderRadius:BorderRadius.circular(6))))),
    const SizedBox(height:18),SizedBox(width:double.infinity,child:FilledButton(onPressed:page==2?widget.onDone:()=>controller.nextPage(duration:const Duration(milliseconds:260),curve:Curves.easeOut),child:Text(page==2?(widget.english?'Get started':'ابدأ'):(widget.english?'Next':'التالي')))),
  ]))));
}
class SignIn extends StatefulWidget {
  const SignIn({super.key,required this.english,required this.onLanguage,required this.onPreview});final bool english;final ValueChanged<bool> onLanguage;final VoidCallback onPreview;
  @override State<SignIn> createState()=>_SignInState();
}
class _SignInState extends State<SignIn> {
  bool hidden=true;
  String tr(String a,String b)=>widget.english?b:a;
  @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:ListView(padding:const EdgeInsets.all(24),children:[
    Row(children:[const BrandMark(),const SizedBox(width:12),const Text('مزرعتي',style:TextStyle(fontSize:23,fontWeight:FontWeight.w800)),const Spacer(),TextButton(onPressed:()=>widget.onLanguage(!widget.english),child:Text(widget.english?'العربية':'EN'))]),
    const SizedBox(height:28),Container(height:165,decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xff174d36),Color(0xff347e56)]),borderRadius:BorderRadius.circular(28)),child:const Stack(alignment:Alignment.center,children:[Positioned(right:10,top:12,child:Icon(Icons.eco_outlined,size:82,color:Color(0x44ffffff))),Icon(Icons.lock_person_outlined,color:Colors.white,size:76)])),
    const SizedBox(height:26),Text(tr('تسجيل الدخول','Sign in'),style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w800)),Text(tr('مساحة عمل الطبيب والوكيل','Doctor & agent workspace')),const SizedBox(height:20),
    TextField(enabled:false,decoration:InputDecoration(labelText:tr('البريد الإلكتروني','Email'),prefixIcon:const Icon(Icons.email_outlined))),const SizedBox(height:12),
    TextField(readOnly:true,obscureText:hidden,decoration:InputDecoration(labelText:tr('كلمة المرور','Password'),prefixIcon:const Icon(Icons.lock_outline),suffixIcon:IconButton(onPressed:()=>setState(()=>hidden=!hidden),icon:Icon(hidden?Icons.visibility_outlined:Icons.visibility_off_outlined)))),
    Align(alignment:AlignmentDirectional.centerEnd,child:TextButton(onPressed:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>Scaffold(appBar:AppBar(title:Text(tr('استعادة الوصول','Recover access'))),body:Padding(padding:const EdgeInsets.all(20),child:Column(children:[PreviewNotice(english:widget.english),const SizedBox(height:16),TextField(decoration:InputDecoration(labelText:tr('البريد الإلكتروني','Email'))),const SizedBox(height:16),FilledButton(onPressed:null,child:Text(tr('إرسال','Send')))]))))),child:Text(tr('نسيت كلمة المرور؟','Forgot password?')))),
    FilledButton(onPressed:null,child:Text(tr('تسجيل الدخول','Sign in'))),const SizedBox(height:16),PreviewNotice(english:widget.english),const SizedBox(height:10),
    OutlinedButton.icon(onPressed:widget.onPreview,icon:const Icon(Icons.visibility_outlined),label:Text(tr('معاينة الواجهات دون تسجيل دخول','Preview interfaces without signing in'))),
  ])));
}
class Eligibility extends StatelessWidget {
  const Eligibility({super.key,required this.english,required this.onEnter,required this.onBack});final bool english;final VoidCallback onEnter,onBack;
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(leading:IconButton(onPressed:onBack,icon:const Icon(Icons.arrow_back)),title:Text(english?'Eligibility & scope':'الأهلية ونطاق العمل')),body:ListView(padding:const EdgeInsets.all(20),children:[
    PreviewNotice(english:english),const SizedBox(height:20),const BrandMark(size:72),const SizedBox(height:20),
    for(final f in blueprintById['G05']!.fields) Card(child:ListTile(title:Text(f),subtitle:Text(english?'Not connected':'بانتظار الربط'),leading:const Icon(Icons.lock_outline))),
    const SizedBox(height:20),FilledButton(onPressed:onEnter,child:Text(english?'Open design workspace':'دخول مساحة معاينة التصميم')),
  ]));
}
class Workspace extends StatefulWidget {
  const Workspace({super.key,required this.english,required this.mode,required this.onLanguage,required this.onTheme,required this.onExit});
  final bool english;final ThemeMode mode;final ValueChanged<bool> onLanguage;final ValueChanged<ThemeMode> onTheme;final VoidCallback onExit;
  @override State<Workspace> createState()=>_WorkspaceState();
}
class _WorkspaceState extends State<Workspace> {
  int tab=0;
  final stacks=List.generate(5,(i)=><String>[roots[i]]);
  bool get deep=>stacks[tab].length>1;
  void open(String id){
    if(id=='G03'){widget.onExit();return;}
    if(!blueprintById.containsKey(id))return;
    setState((){
      final root=roots.indexOf(id);
      if(root>=0){tab=root;return;}
      if(stacks[tab].last!=id)stacks[tab].add(id);
    });
  }
  void back(){if(deep)setState(()=>stacks[tab].removeLast());else if(tab!=0)setState(()=>tab=0);}
  Future<void> systemBack() async {
    if(deep){
      final page=blueprintById[stacks[tab].last]!;
      if(page.kind=='form'||page.kind=='wizard'){
        final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(widget.english?'Leave this form?':'مغادرة النموذج؟'),content:Text(widget.english?'Local preview inputs will not be saved.':'لن تُحفظ مدخلات المعاينة المحلية.'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(widget.english?'Stay':'البقاء')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(widget.english?'Leave':'مغادرة'))]));
        if(ok!=true||!mounted)return;
      }
    }
    back();
  }
  @override Widget build(BuildContext context)=>PopScope(canPop:!deep&&tab==0,onPopInvokedWithResult:(didPop,result){if(!didPop)systemBack();},child:Scaffold(
    body:IndexedStack(index:tab,children:List.generate(5,(i)=>IndexedStack(index:stacks[i].length-1,children:List.generate(stacks[i].length,(j)=>KeyedSubtree(key:ValueKey('$i/$j/${stacks[i][j]}'),child:DesignPage(page:blueprintById[stacks[i][j]]!,english:widget.english,mode:widget.mode,onOpen:open,onBack:j==0?null:back,onLanguage:widget.onLanguage,onTheme:widget.onTheme,onExit:widget.onExit)))))),
    bottomNavigationBar:deep?null:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:List.generate(5,(i)=>NavigationDestination(icon:Icon(rootIcons[i]),label:blueprintById[roots[i]]!.title(widget.english)))),
  ));
}

class DesignPage extends StatefulWidget {
  const DesignPage({super.key,required this.page,required this.english,required this.mode,required this.onOpen,required this.onBack,required this.onLanguage,required this.onTheme,required this.onExit});
  final BlueprintPage page;final bool english;final ThemeMode mode;final ValueChanged<String> onOpen;final VoidCallback? onBack;final ValueChanged<bool> onLanguage;final ValueChanged<ThemeMode> onTheme;final VoidCallback onExit;
  @override State<DesignPage> createState()=>_DesignPageState();
}
class _DesignPageState extends State<DesignPage> {
  int selected=0;
  final values=<String,String>{};
  BlueprintPage get p=>widget.page;
  String tr(String a,String b)=>widget.english?b:a;
  Color get accent=>sectionColor(p.id);
  void open(String id)=>widget.onOpen(id);
  void note(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
  Future<void> sheet(String id) async {
    final spec=blueprintSheets[id];if(spec==null)return;
    final draft=Map<String,String>.of(values);
    final choice=await showModalBottomSheet<String>(context:context,isScrollControlled:true,showDragHandle:true,builder:(c)=>Padding(padding:EdgeInsets.only(bottom:MediaQuery.viewInsetsOf(c).bottom),child:SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.fromLTRB(22,2,22,22),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(spec.title,style:Theme.of(c).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800)),const SizedBox(height:8),PreviewNotice(english:widget.english),const SizedBox(height:14),
      if(['BS01','BS08','BS04','BS45','BS49','BS61','BS72'].contains(id)) ...spec.fields.map((f)=>ListTile(title:Text(f),leading:const Icon(Icons.radio_button_unchecked),onTap:()=>Navigator.pop(c,f)))
      else ...spec.fields.map((f)=>Padding(padding:const EdgeInsets.only(bottom:10),child:spec.readOnly?DataLine(label:f):BlueprintInput(label:f,value:draft['$id/$f']??'',english:widget.english,onChanged:(v)=>draft['$id/$f']=v))),
      const SizedBox(height:10),FilledButton(onPressed:()=>Navigator.pop(c,''),child:Text(spec.readOnly?tr('إغلاق','Close'):tr('تطبيق محلي للمعاينة','Apply locally'))),
    ])))));
    if(!mounted||choice==null)return;
    if(id=='BS01'&&choice.isNotEmpty)widget.onLanguage(choice=='English');
    if(id=='BS08'&&choice.isNotEmpty)widget.onTheme(choice=='فاتح'?ThemeMode.light:choice=='داكن'?ThemeMode.dark:ThemeMode.system);
    setState((){values.addAll(draft);values[id]=choice.isEmpty?tr('تمت معاينة الحقول','Fields previewed'):choice;});
  }
  Future<void> confirm(String id) async {
    final title=blueprintConfirms[id]??id;
    final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(icon:Icon(Icons.info_outline,color:accent),title:Text(title),content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[Text(p.title(widget.english)),const SizedBox(height:12),Text(tr('هذه نافذة معاينة. لن تُرسل العملية أو تُغيّر أي بيانات في السيرفر.','Design review only. No request will be sent or server record changed.')),if(values.isNotEmpty)...[const SizedBox(height:12),Text(tr('المدخلات المحلية:','Local inputs:')),for(final x in values.entries.where((x)=>x.value.isNotEmpty&&!x.key.contains('كلمة المرور')&&!x.key.contains('رمز')&&!x.key.startsWith('BS09/')&&!x.key.startsWith('BS39/')&&!x.key.startsWith('BS44/')&&!x.key.startsWith('BS66/')).take(5))Text(x.value,maxLines:1,overflow:TextOverflow.ellipsis)]]),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('رجوع','Back'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr('معاينة التأكيد','Preview confirmation')))]));
    if(ok==true&&mounted){if(id=='D02')widget.onExit();else note(tr('انتهت المعاينة دون تنفيذ العملية','Preview finished without executing an operation'));}
  }
  Widget section(String title)=>Padding(padding:const EdgeInsets.only(top:16,bottom:9),child:Text(title,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)));
  Widget panel(Widget child)=>Card(child:Padding(padding:const EdgeInsets.all(16),child:child));
  Widget link(String id,{bool preview=false})=>Card(child:ListTile(leading:Container(width:42,height:42,decoration:BoxDecoration(color:sectionColor(id).withAlpha(20),borderRadius:BorderRadius.circular(13)),child:Icon(pageIcon(id),color:sectionColor(id))),title:Text(blueprintById[id]!.title(widget.english),style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:preview?Text(tr('معاينة الوجهة • $id','Preview destination • $id')):null,trailing:const Icon(Icons.chevron_right),onTap:()=>open(id)));
  Widget links({bool preview=false})=>Column(children:[for(final id in p.links) Padding(padding:const EdgeInsets.only(bottom:8),child:link(id,preview:preview))]);
  Widget sheets()=>Wrap(spacing:8,runSpacing:8,children:[for(final id in p.sheets) ActionChip(avatar:const Icon(Icons.tune_rounded,size:18),label:Text(blueprintSheets[id]!.title),onPressed:()=>sheet(id))]);
  Widget actions()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[for(final id in p.confirms) Padding(padding:const EdgeInsets.only(top:8),child:OutlinedButton.icon(onPressed:()=>confirm(id),icon:const Icon(Icons.fact_check_outlined),label:Text(blueprintConfirms[id]!)))]);
  Widget empty(String a,String b,{IconData icon=Icons.inbox_outlined})=>panel(Column(children:[Icon(icon,size:52,color:accent.withAlpha(180)),const SizedBox(height:12),Text(a,style:const TextStyle(fontWeight:FontWeight.w700),textAlign:TextAlign.center),const SizedBox(height:5),Text(b,textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall)]));
  Widget field(String name)=>Padding(padding:const EdgeInsets.only(bottom:12),child:BlueprintInput(key:ValueKey(name),label:name,value:values[name]??'',english:widget.english,onChanged:(v)=>values[name]=v));
  Widget hero()=>Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(gradient:LinearGradient(colors:[accent,Color.lerp(accent,Colors.black,.27)!],begin:Alignment.topLeft,end:Alignment.bottomRight),borderRadius:BorderRadius.circular(24)),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('مساحة العمل','WORKSPACE'),style:const TextStyle(color:Colors.white70,fontSize:12)),const SizedBox(height:6),Text(p.title(widget.english),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800,fontSize:23)),const SizedBox(height:8),Text(tr('إدارة العمل من مكان واحد','One place to manage your work'),style:const TextStyle(color:Colors.white70))])),Icon(pageIcon(p.id),size:65,color:Colors.white70)]));
  Widget metrics()=>LayoutBuilder(builder:(c,constraints)=>Wrap(spacing:10,runSpacing:10,children:[for(final f in p.fields) SizedBox(width:(constraints.maxWidth-10)/2,child:panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(pageIcon(p.id),color:accent,size:22),const SizedBox(height:12),const Text('—',style:TextStyle(fontSize:27,fontWeight:FontWeight.w800)),Text(f,style:Theme.of(context).textTheme.labelMedium)])))]));
  Widget rootTile(String id)=>Card(child:InkWell(borderRadius:BorderRadius.circular(20),onTap:()=>open(id),child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
    Container(width:42,height:42,decoration:BoxDecoration(color:sectionColor(id).withAlpha(20),borderRadius:BorderRadius.circular(12)),child:Icon(pageIcon(id),color:sectionColor(id))),
    const SizedBox(height:8),
    Text(blueprintById[id]!.title(widget.english),maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w700)),
  ]))));
  Widget rootGroup(String ar,String en,List<String> ids)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    section(tr(ar,en)),
    LayoutBuilder(builder:(c,s)=>GridView.count(crossAxisCount:s.maxWidth>=600?4:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),mainAxisSpacing:10,crossAxisSpacing:10,mainAxisExtent:136,children:ids.map(rootTile).toList())),
  ]);
  Widget homeScope()=>Card(child:Column(children:[
    ListTile(leading:Icon(Icons.warehouse_outlined,color:accent),title:Text(tr('نطاق العمل','Work scope')),subtitle:Text(tr('لا تفويض محمل','No delegation loaded')),trailing:const Icon(Icons.expand_more),onTap:()=>sheet('BS02')),
    const Divider(height:1,indent:16,endIndent:16),
    ListTile(leading:const Icon(Icons.medical_services_outlined),title:Text(tr('التوفر للاستشارات','Consultation availability')),subtitle:Text(tr('غير محدد · معاينة','Unspecified · preview')),trailing:const Icon(Icons.tune),onTap:()=>sheet('BS04')),
  ]));
  Widget rootBody()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    hero(),const SizedBox(height:12),
    if(p.id=='G06')...[
      homeScope(),
      rootGroup('مساحات العمل','Workspaces',['B01','A01','V01']),
      rootGroup('الإجراءات السريعة','Quick actions',['B02','A04','V02','G07']),
      section(tr('ملخص العمل','Work overview')),
      Card(child:Column(children:[
        for(final pair in [('المبيعات','Sales','B36'),('المزادات','Auctions','A10'),('الاستشارات والميدان','Clinic & field','V23')])ListTile(leading:Icon(pageIcon(pair.$3),color:sectionColor(pair.$3)),title:Text(tr(pair.$1,pair.$2)),subtitle:Text(tr('لا بيانات للفترة','No period data')),trailing:const Icon(Icons.chevron_right),onTap:()=>open(pair.$3)),
      ])),
    ]else if(p.id=='B01')...[
      scopeCard(),const SizedBox(height:12),FilledButton.icon(onPressed:()=>open('B02'),icon:const Icon(Icons.point_of_sale_rounded),label:Text(tr('نقطة البيع','Point of sale'))),
      rootGroup('المبيعات والعملاء','Sales & customers',['B04','B05','B20','B17']),
      rootGroup('المخزون والتوريد','Inventory & supply',['B06','B08','B11','B13']),
      rootGroup('إدارة الفرع','Branch management',['B23','B29','B33','B36']),
    ]else if(p.id=='A01')...[
      FilledButton.icon(onPressed:()=>open('A04'),icon:const Icon(Icons.add_circle_outline),label:Text(tr('إنشاء مزاد','Create auction'))),
      section(tr('حالات المزادات','Auction states')),metrics(),
      rootGroup('إدارة المزادات','Auction management',['A02','A08','A10']),
    ]else if(p.id=='V01')...[
      Card(child:ListTile(leading:const Icon(Icons.medical_services_outlined),title:Text(tr('التوفر للاستشارات','Consultation availability')),subtitle:Text(tr('لم يتم تحميل الحالة','Not loaded')),onTap:()=>sheet('BS04'),trailing:const Icon(Icons.tune))),
      rootGroup('العيادة','Clinic',['V02','V07','V10','V12R']),
      rootGroup('الميدان','Field',['V13','V15','V19','V23']),
    ]else if(p.id=='B23')...[
      scopeCard(),section(tr('الأرصدة حسب العملة','Balances by currency')),
      panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Icon(Icons.account_balance_wallet_outlined),const SizedBox(height:10),Text(tr('لا صندوق محدد','No cashbox selected'),style:const TextStyle(fontWeight:FontWeight.w700)),const DataLine(label:'الرصيد'),const DataLine(label:'العملة')])),
      rootGroup('الصندوق والوردية','Cashbox & shift',['B24','B25']),
      rootGroup('المحاسبة','Accounting',['B26','B27','B28']),
    ]else if(p.id=='G08')...[
      panel(Column(children:[const CircleAvatar(radius:32,child:Icon(Icons.person_outline,size:36)),const SizedBox(height:12),Text(tr('حساب الطبيب والوكيل','Doctor & agent account')),Text(tr('الهوية والتفويضات غير محملة','Identity & permissions not loaded')),TextButton.icon(onPressed:()=>sheet('BS06'),icon:const Icon(Icons.edit_outlined),label:Text(tr('تعديل الملف الشخصي','Edit profile')))])),
      rootGroup('الحساب والإعدادات','Account & preferences',['G05','G09','G10','G11']),
      rootGroup('الدعم والإدارة','Support & administration',['G12','G13']),
    ]else links(),
  ]);
  Widget listBody({bool catalog=false})=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    TextField(decoration:InputDecoration(hintText:tr('بحث…','Search…'),prefixIcon:const Icon(Icons.search),suffixIcon:IconButton(onPressed:()=>sheet('BS05'),icon:const Icon(Icons.tune)))),
    const SizedBox(height:12),
    if(p.fields.isNotEmpty) SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:List.generate(p.fields.length,(i)=>Padding(padding:const EdgeInsetsDirectional.only(end:7),child:ChoiceChip(label:Text(p.fields[i]),selected:selected==i,onSelected:(_)=>setState(()=>selected=i)))))),
    const SizedBox(height:14),
    empty(catalog?tr('الكتالوج غير متصل','Catalog not connected'):tr('لا سجلات محملة','No records loaded'),tr('ستظهر البيانات المصرح بها بعد مرحلة الربط بالسيرفر.','Authorized records will appear after server integration.'),icon:catalog?Icons.inventory_2_outlined:Icons.inbox_outlined),
    section(tr('مسارات المعاينة','Preview routes')),links(preview:true),
  ]);
  Widget detailBody()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    panel(Row(children:[Icon(pageIcon(p.id),color:accent,size:40),const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(p.title(widget.english),style:const TextStyle(fontWeight:FontWeight.w800,fontSize:17)),Text(tr('لا يوجد سجل حقيقي محدد','No actual record selected'))]))])),
    section(tr('البيانات','Record data')),panel(Column(children:[for(final f in p.fields) DataLine(label:f)])),section(tr('الوجهات المرتبطة','Related routes')),links(preview:true),
  ]);
  Widget formBody()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    panel(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Text(tr('بيانات العملية','Operation details'),style:const TextStyle(fontWeight:FontWeight.w800,fontSize:17)),const SizedBox(height:14),...p.fields.map(field)])),
    section(tr('عمليات مرتبطة','Related routes')),links(preview:true),
  ]);
  List<String> get steps=>switch(p.id){'A04'=>['المعلومات','المعروضات','الأسعار والصور','الجدولة','المراجعة'],'V11'=>['الحالة والتشخيص','الأدوية','التعليمات والصلاحية','المراجعة'],_=>['بيانات الزيارة','الفحص','النتائج','المراجعة']};
  List<List<String>> get stepFields=>switch(p.id){
    'A04'=>[['العنوان','الوصف','الشروط'],['المخزن','المعروضات'],['سعر البداية','الحد الأدنى','زيادة المزايدة','الصور'],['موعد البداية','موعد النهاية','الضمان'],[]],
    'V11'=>[['التشخيص','التحذيرات'],['الدواء','الكمية','الجرعة'],['التعليمات','الصلاحية'],[]],
    _=>[['الحيوان','الأعراض'],['الفحص','النتائج'],['التشخيص','العلاج','التوصيات'],[]],
  };
  Widget wizardBody()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    LinearProgressIndicator(value:(selected+1)/steps.length,color:accent,borderRadius:BorderRadius.circular(8)),const SizedBox(height:10),
    Text('${selected+1} / ${steps.length}  •  ${steps[selected]}',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800)),
    const SizedBox(height:14),panel(Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(selected==steps.length-1) ...[Text(tr('مراجعة المدخلات المحلية','Review local inputs')),for(final entry in values.entries) DataLine(label:entry.key,value:entry.value)]
      else ...stepFields[selected].map(field),
    ])),
    if(p.id=='A04'&&selected==1)...[const SizedBox(height:12),link('A05'),const SizedBox(height:8),link('A07'),const SizedBox(height:8),link('B34')],
    const SizedBox(height:16),Row(children:[Expanded(child:OutlinedButton(onPressed:selected==0?null:()=>setState(()=>selected--),child:Text(tr('السابق','Back')))),const SizedBox(width:10),Expanded(child:FilledButton(onPressed:selected==steps.length-1?null:()=>setState(()=>selected++),child:Text(tr('التالي','Next'))))]),
  ]);
  Widget chatBody()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    panel(Row(children:[CircleAvatar(backgroundColor:accent.withAlpha(30),child:Icon(p.id=='V05'?Icons.smart_toy_outlined:Icons.person_outline,color:accent)),const SizedBox(width:12),Expanded(child:Text(p.title(widget.english),style:const TextStyle(fontWeight:FontWeight.w800))),const Icon(Icons.lock_outline)])),
    const SizedBox(height:16),empty(tr('لا رسائل محملة','No messages loaded'),tr('المحادثة خاصة وتتطلب إحالة وموافقة صالحة.','A private conversation requires authorized referral and consent.'),icon:Icons.chat_bubble_outline),
    if(p.id=='V04')...[
      const SizedBox(height:16),Row(children:[IconButton(onPressed:()=>sheet('BS58'),icon:const Icon(Icons.attach_file)),Expanded(child:TextField(maxLines:3,minLines:1,decoration:InputDecoration(hintText:tr('اكتب رسالة للمعاينة','Compose a preview message')))),IconButton(onPressed:null,icon:const Icon(Icons.send_rounded))]),
    ],
    section(tr('سياق الحالة','Case context')),links(preview:true),
  ]);
  Widget reportBody()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[hero(),section(tr('المؤشرات','Indicators')),metrics(),section(tr('الاتجاه الزمني','Time trend')),panel(SizedBox(height:140,child:Center(child:Text(tr('لا توجد سلسلة زمنية محملة','No time series loaded'))))),section(tr('السجلات المرتبطة','Related records')),links(preview:true)]);
  Widget calendarBody()=>Column(children:[CalendarDatePicker(initialDate:DateTime.now(),firstDate:DateTime(2020),lastDate:DateTime(2100),onDateChanged:(d)=>setState(()=>values['date']=d.toIso8601String())),empty(tr('الزيارات المقررة','Scheduled visits'),tr('لا مواعيد محملة','No appointments loaded')),const SizedBox(height:14),links(preview:true)]);
  Widget specialBody()=>switch(p.id){
    'G09'=>Column(children:[Card(child:ListTile(title:Text(tr('اللغة','Language')),subtitle:Text(widget.english?'English':'العربية'),onTap:()=>sheet('BS01'),leading:const Icon(Icons.language))),const SizedBox(height:8),Card(child:ListTile(title:Text(tr('المظهر','Appearance')),subtitle:Text(widget.mode.name),onTap:()=>sheet('BS08'),leading:const Icon(Icons.dark_mode_outlined)))]),
    'G15'=>empty(tr('عارض الوسائط','Media viewer'),tr('اختر مرفقًا مصرحًا به عند الربط.','Choose an authorized attachment after integration.'),icon:Icons.image_outlined),
    'G16'=>Column(children:[Container(height:240,decoration:BoxDecoration(color:Colors.black87,borderRadius:BorderRadius.circular(20)),child:const Center(child:Icon(Icons.qr_code_scanner_rounded,color:Colors.white70,size:128))),const SizedBox(height:12),OutlinedButton(onPressed:()=>sheet('BS13'),child:Text(tr('إدخال يدوي','Manual entry')))]),
    _=>detailBody(),
  };
  Future<void> leave() async {
    if(widget.onBack==null)return;
    if((p.kind=='form'||p.kind=='wizard')&&values.values.any((v)=>v.trim().isNotEmpty)){
      final discard=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:Text(blueprintConfirms['D01']!),content:Text(tr('المدخلات محلية للمعاينة فقط. هل تريد تجاهلها؟','These are local preview inputs. Discard them?')),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('متابعة التحرير','Keep editing'))),FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr('تجاهل','Discard')))]));
      if(discard!=true||!mounted)return;
    }
    widget.onBack?.call();
  }
  Widget scopeCard()=>Card(child:ListTile(leading:const Icon(Icons.warehouse_outlined),title:Text(tr('المخزن ومجال العمل','Warehouse & scope')),subtitle:Text(tr('غير محدد في المعاينة','Not selected in preview')),trailing:const Icon(Icons.expand_more),onTap:()=>sheet('BS02')));
  Widget posBody()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    scopeCard(),const SizedBox(height:12),
    Row(children:[Expanded(child:TextField(decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:tr('ابحث عن منتج أو رمز','Search products or codes')))),const SizedBox(width:8),IconButton.filledTonal(onPressed:()=>open('G16'),icon:const Icon(Icons.qr_code_scanner_rounded)),IconButton.filledTonal(onPressed:()=>sheet('BS05'),icon:const Icon(Icons.tune))]),
    section(tr('الأصناف المتاحة','Available items')),
    panel(SizedBox(height:170,child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.inventory_2_outlined,size:56,color:accent),const SizedBox(height:10),Text(tr('لم يتم تحميل المنتجات','Products not loaded')),Text(tr('سيعرض الكتالوج الصور والأسعار والكميات بعد الربط.','Images, prices and quantities require integration.'),textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall)])))),
    const SizedBox(height:16),panel(Row(children:[const Icon(Icons.shopping_basket_outlined),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('سلة البيع','Cart'),style:const TextStyle(fontWeight:FontWeight.bold)),Text(tr('لا أصناف مضافة','No added items'))])),TextButton(onPressed:()=>open('B03'),child:Text(tr('فتح السلة','Open cart')))])),
    const SizedBox(height:12),FilledButton.icon(onPressed:()=>open('B03'),icon:const Icon(Icons.shopping_cart_checkout),label:Text(tr('معاينة إتمام البيع','Preview checkout'))),
  ]);
  Widget checkoutBody()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    scopeCard(),section(tr('العميل','Customer')),
    Card(child:ListTile(leading:const Icon(Icons.person_search_outlined),title:Text(tr('اختيار العميل','Choose customer')),subtitle:Text(values['BS16']??tr('لم يحدد','Not selected')),trailing:const Icon(Icons.chevron_right),onTap:()=>sheet('BS16'))),
    section(tr('المنتجات','Items')),empty(tr('السلة فارغة','Cart is empty'),tr('أضف المنتجات من نقطة البيع.','Add items from point of sale.'),icon:Icons.shopping_basket_outlined),
    TextButton.icon(onPressed:()=>open('B02'),icon:const Icon(Icons.add),label:Text(tr('العودة للمنتجات','Back to products'))),
    section(tr('الدفع والخصومات','Payment & discounts')),
    panel(Column(children:[ListTile(title:Text(tr('الخصم','Discount')),leading:const Icon(Icons.percent),onTap:()=>sheet('BS17'),trailing:const Icon(Icons.chevron_right)),const Divider(),ListTile(title:Text(tr('طريقة الدفع','Payment method')),leading:const Icon(Icons.payments_outlined),onTap:()=>sheet('BS18'),trailing:const Icon(Icons.chevron_right)),const Divider(),for(final f in ['الإجمالي','الضريبة','المدفوع','المتبقي']) DataLine(label:f)])),
    const SizedBox(height:12),FilledButton(onPressed:()=>confirm('D09'),child:Text(tr('معاينة تأكيد البيع','Preview sale confirmation'))),
    TextButton(onPressed:()=>open('B04D'),child:Text(tr('معاينة تصميم الفاتورة','Preview invoice design'))),
  ]);
  Widget inventoryBody()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    scopeCard(),section(tr('حالة المخزون','Stock health')),
    LayoutBuilder(builder:(c,s)=>Wrap(spacing:10,runSpacing:10,children:[for(final f in ['المتاح','المحجوز','الناقص','قرب الانتهاء']) SizedBox(width:(s.maxWidth-10)/2,child:panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.inventory_2_outlined,color:accent),const SizedBox(height:8),const Text('—',style:TextStyle(fontSize:26,fontWeight:FontWeight.bold)),Text(f)])))])),
    section(tr('الأصناف','Items')),listBody(),const SizedBox(height:12),FilledButton.icon(onPressed:()=>open('B09'),icon:const Icon(Icons.add),label:Text(tr('طلب تغذية','Request stock'))),
  ]);
  Widget auctionDetailBody()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    Container(height:154,decoration:BoxDecoration(color:accent.withAlpha(20),borderRadius:BorderRadius.circular(22)),child:Center(child:Icon(Icons.gavel_rounded,color:accent,size:78))),
    const SizedBox(height:12),panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('بيانات المزاد','Auction data'),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:18)),const SizedBox(height:8),for(final f in p.fields)DataLine(label:f)])),
    section(tr('المراجعة والنشر','Review & publication')),
    panel(Column(children:[for(final f in ['مسودة','قيد المراجعة','موافقة مستقلة','نشر مجدول','نشط عند البداية']) ListTile(dense:true,leading:Icon(Icons.radio_button_unchecked,color:accent),title:Text(f))])),
    section(tr('إجراءات المزاد','Auction actions')),links(preview:true),
  ]);
  Widget clinicalBody()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    panel(Row(children:[CircleAvatar(radius:27,child:Icon(Icons.medical_services_outlined,color:accent)),const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr('حالة طبية','Clinical case'),style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),Text(tr('بيانات الحالة غير محملة','Case data not loaded'))])),const Icon(Icons.lock_outline)])),
    const SizedBox(height:12),panel(Column(children:[for(final f in p.fields)DataLine(label:f)])),
    section(tr('مسار الرعاية','Care journey')),
    for(final id in p.links) Padding(padding:const EdgeInsets.only(bottom:8),child:link(id,preview:true)),
    if(p.id=='V03') FilledButton(onPressed:()=>confirm('D24'),child:Text(tr('معاينة قرار الإحالة','Preview referral decision'))),
  ]);
  Widget bodyForPage(){
    final layout=routeLayouts[p.id];
    if(layout!=null)return RouteWorkspace(page:p,layout:layout,english:widget.english,accent:accent,values:values,onOpen:open,onSheet:sheet,onConfirm:confirm);
    switch(p.id){
      case 'B02':return posBody();
      case 'B03':return checkoutBody();
      case 'B06':return inventoryBody();
      case 'A03':return auctionDetailBody();
      case 'V03':case 'V06':case 'V08':case 'V12':case 'V14':case 'V17':case 'V20':return clinicalBody();
    }
    return switch(p.kind){'root'=>rootBody(),'list'=>listBody(),'catalog'=>listBody(catalog:true),'form'=>formBody(),'wizard'=>wizardBody(),'chat'=>chatBody(),'report'=>reportBody(),'calendar'=>calendarBody(),'special'=>specialBody(),_=>detailBody()};
  }
  @override Widget build(BuildContext context){
    final root=p.kind=='root'&&roots.contains(p.id);
    return Scaffold(appBar:AppBar(automaticallyImplyLeading:false,leading:widget.onBack==null?null:IconButton(onPressed:leave,icon:const Icon(Icons.arrow_back)),title:Text(p.title(widget.english),style:const TextStyle(fontWeight:FontWeight.w800)),actions:[if(root) IconButton(onPressed:()=>open('G07'),icon:const Icon(Icons.notifications_outlined)),if(p.sheets.isNotEmpty)IconButton(onPressed:()=>sheet(p.sheets.first),icon:const Icon(Icons.tune_rounded))]),
      body:SafeArea(top:false,child:ListView(key:PageStorageKey('preview-${p.id}'),padding:const EdgeInsets.fromLTRB(16,8,16,24),children:[
        PreviewNotice(english:widget.english),const SizedBox(height:14),
        bodyForPage(),
        if(!routeLayouts.containsKey(p.id)&&p.sheets.isNotEmpty)...[section(tr('الإطارات والإجراءات','Sheets & actions')),sheets()],
        if(!routeLayouts.containsKey(p.id)&&p.confirms.isNotEmpty&&(p.kind!='wizard'||selected==steps.length-1))...[section(tr('نوافذ التأكيد','Confirmations')),actions()],
        const SizedBox(height:14),Center(child:Text('${p.id} · Blueprint V1',style:Theme.of(context).textTheme.labelSmall)),
      ])),
    );
  }
}
class DataLine extends StatelessWidget {
  const DataLine({super.key,required this.label,this.value='—'});final String label,value;
  @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.symmetric(vertical:9),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:Text(label,style:Theme.of(context).textTheme.bodyMedium)),const SizedBox(width:12),Flexible(child:Text(value,textAlign:TextAlign.end,style:const TextStyle(fontWeight:FontWeight.w700)))]));
}
