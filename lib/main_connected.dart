import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'application/agent_app.dart';
import 'data/remote_repository.dart';
import 'domain/models.dart';
import 'main_blueprint.dart' show BrandMark;
import 'blueprint/connected_shell.dart';
import 'presentation/design/brand_theme.dart';
import 'presentation/shared/scope.dart';
import 'presentation/shared/widgets.dart';
import 'presentation/shared/forms.dart';

void main(){
 WidgetsFlutterBinding.ensureInitialized();
 final app=AgentApp(RemoteRepository());
 runApp(ConnectedAgent(app:app));
 app.initialize();
}
class ConnectedAgent extends StatefulWidget{
 const ConnectedAgent({super.key,required this.app});final AgentApp app;
 @override State<ConnectedAgent> createState()=>_ConnectedAgentState();
}
class _ConnectedAgentState extends State<ConnectedAgent>{
 bool introLoaded=false,introDone=false;
 @override void initState(){super.initState();loadIntro();}
 Future<void> loadIntro()async{
  try{final p=await SharedPreferences.getInstance();introDone=p.getBool('connected.intro')??false;}catch(_){}
  if(mounted)setState(()=>introLoaded=true);
 }
 Future<void> finishIntro()async{
  setState(()=>introDone=true);
  try{await (await SharedPreferences.getInstance()).setBool('connected.intro',true);}catch(_){}
 }
 @override Widget build(BuildContext context){
  final app=widget.app;
  return AppScope(app:app,child:AnimatedBuilder(animation:app,builder:(c,_)=>MaterialApp(
   debugShowCheckedModeBanner:false,
   title:'Mazraa Agent',locale:Locale(app.language),supportedLocales:const [Locale('ar'),Locale('en')],
   localizationsDelegates:GlobalMaterialLocalizations.delegates,
   theme:Brand.theme(Brightness.light),darkTheme:Brand.theme(Brightness.dark),
   themeMode:app.theme=='dark'?ThemeMode.dark:app.theme=='light'?ThemeMode.light:ThemeMode.system,
   home:!introLoaded||app.starting?const Scaffold(body:Center(child:CircularProgressIndicator())):
    app.signedIn?CompactOperationScope(child:ConnectedShell(key:ValueKey(app.repo.session!.userId))):
    !introDone?ConnectedIntro(onDone:finishIntro):
    const ConnectedSignIn(),
  )));
 }
}
class ConnectedSignIn extends StatefulWidget{
 const ConnectedSignIn({super.key});
 @override State<ConnectedSignIn> createState()=>_ConnectedSignInState();
}
class _ConnectedSignInState extends State<ConnectedSignIn>{
 final form=GlobalKey<FormState>(),email=TextEditingController(),password=TextEditingController();
 bool hidden=true,busy=false,remember=true;
 Object? error;
 @override void dispose(){email.dispose();password.dispose();super.dispose();}
 Future<void> login()async{
  if(busy||!(form.currentState?.validate()??false))return;
  FocusScope.of(context).unfocus();
  setState((){busy=true;error=null;});
  try{await context.app.login(email.text.trim(),password.text,remember:remember);}
  catch(e){if(mounted)setState(()=>error=e);}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext context){
  final app=context.app;
  final theme=Theme.of(context);
  return Scaffold(body:SafeArea(child:ListView(padding:const EdgeInsets.all(24),children:[
   Row(children:[const BrandMark(),const SizedBox(width:12),Expanded(child:Text(context.tr('مزرعتي','Mazraa'),style:theme.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w800))),IconButton(tooltip:context.tr('اللغة والمظهر','Language & appearance'),onPressed:()=>showConnectedPreferences(context),icon:const Icon(Icons.tune_rounded))]),
   const SizedBox(height:26),const Center(child:BrandMark(size:88)),
   const SizedBox(height:22),Text(context.tr('تسجيل الدخول','Sign in'),style:theme.textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w800)),
   Text(context.tr('مساحة عمل الطبيب والوكيل','Doctor & agent workspace')),
   const SizedBox(height:18),
   Card(child:Padding(padding:const EdgeInsets.all(16),child:Form(key:form,child:AutofillGroup(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    TextFormField(controller:email,enabled:!busy,keyboardType:TextInputType.emailAddress,autofillHints:const [AutofillHints.email],textDirection:TextDirection.ltr,textInputAction:TextInputAction.next,decoration:InputDecoration(labelText:context.tr('البريد الإلكتروني','Email'),prefixIcon:const Icon(Icons.email_outlined)),validator:(v)=>v==null||!v.trim().contains('@')?context.tr('أدخل بريدًا صحيحًا','Enter a valid email'):null),
    const SizedBox(height:12),
    TextFormField(controller:password,enabled:!busy,obscureText:hidden,autofillHints:const [AutofillHints.password],textInputAction:TextInputAction.done,onFieldSubmitted:(_)=>login(),decoration:InputDecoration(labelText:context.tr('كلمة المرور','Password'),prefixIcon:const Icon(Icons.lock_outline),suffixIcon:IconButton(onPressed:()=>setState(()=>hidden=!hidden),icon:Icon(hidden?Icons.visibility_outlined:Icons.visibility_off_outlined))),validator:(v)=>v==null||v.isEmpty?context.tr('أدخل كلمة المرور','Enter password'):null),
    CheckboxListTile(value:remember,onChanged:busy?null:(v)=>setState(()=>remember=v??false),contentPadding:EdgeInsets.zero,title:Text(context.tr('تذكر تسجيل الدخول','Remember sign-in'))),
    if(error!=null)Padding(padding:const EdgeInsets.only(bottom:10),child:Notice(failureText(context,error!),error:true)),
    FilledButton(onPressed:busy?null:login,child:busy?const SizedBox(height:20,width:20,child:CircularProgressIndicator(strokeWidth:2)):Text(context.tr('تسجيل الدخول','Sign in'))),
    TextButton(onPressed:()=>showDialog<void>(context:context,builder:(c)=>AlertDialog(title:Text(context.tr('استعادة الوصول','Recover access')),content:Text(context.tr('تواصل مع إدارة المؤسسة لاستعادة حسابك.','Contact your organization to recover access.')),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:Text(context.tr('إغلاق','Close')))])),child:Text(context.tr('نسيت كلمة المرور؟','Forgot password?'))),
   ]))))),
   const SizedBox(height:12),Text(context.tr('الاتصال الآمن بحساب المؤسسة؛ لا دخول دون تحقق السيرفر.','Secure organization account; server authentication is required.'),textAlign:TextAlign.center,style:theme.textTheme.bodySmall),
  ])));
 }
}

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

class ConnectedIntro extends StatelessWidget{
 const ConnectedIntro({super.key,required this.onDone});final VoidCallback onDone;
 @override Widget build(BuildContext context){
  final theme=Theme.of(context);
  return Scaffold(body:SafeArea(child:LayoutBuilder(builder:(c,box)=>SingleChildScrollView(padding:const EdgeInsets.all(24),child:ConstrainedBox(constraints:BoxConstraints(minHeight:(box.maxHeight-48).clamp(0.0,double.infinity).toDouble()),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
   Row(children:[const BrandMark(size:46),const SizedBox(width:10),Expanded(child:Text(context.tr('مزرعتي','Mazraa'),style:theme.textTheme.titleLarge)),IconButton(tooltip:context.tr('اللغة والمظهر','Language & appearance'),onPressed:()=>showConnectedPreferences(context),icon:const Icon(Icons.tune)),TextButton(onPressed:onDone,child:Text(context.tr('تخطي','Skip')))]),
   Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const SizedBox(height:20),const Center(child:BrandMark(size:96)),const SizedBox(height:20),
    Text(context.tr('مرحبًا بك في مزرعتي','Welcome to Mazraa'),textAlign:TextAlign.center,style:theme.textTheme.headlineSmall),
    const SizedBox(height:8),Text(context.tr('مساحة عمل الطبيب والوكيل','Doctor & agent workspace'),textAlign:TextAlign.center),
    const SizedBox(height:22),
    for(final row in [(Icons.storefront_outlined,'إدارة الفرع','Branch management','المخزون والمبيعات والمالية','Inventory, sales and finance'),(Icons.gavel_outlined,'المزادات','Auctions','الإنشاء والمتابعة والتسليم','Create, monitor and fulfill'),(Icons.medical_services_outlined,'الطبي والميدان','Medical & field','الاستشارات والزيارات والحملات','Consultations, visits and campaigns')])
     Padding(padding:const EdgeInsets.only(bottom:8),child:Card(child:ListTile(leading:Icon(row.$1,color:theme.colorScheme.primary),title:Text(context.tr(row.$2,row.$3)),subtitle:Text(context.tr(row.$4,row.$5))))),
   ]),
   Padding(padding:const EdgeInsets.only(top:24),child:FilledButton(onPressed:onDone,child:Text(context.tr('ابدأ','Get started')))),
  ]))))));
 }
}
