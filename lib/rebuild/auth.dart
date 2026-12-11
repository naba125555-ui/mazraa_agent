import 'package:flutter/material.dart';
import '../presentation/shared/scope.dart';
import 'workspace.dart';
class ConnectedSignIn extends StatefulWidget{
 const ConnectedSignIn({super.key});
 @override State<ConnectedSignIn> createState()=>_SignInState();
}
class _SignInState extends State<ConnectedSignIn>{
 final form=GlobalKey<FormState>(),email=TextEditingController(),password=TextEditingController();
 bool hidden=true,busy=false,remember=true;Object? failure;
 @override void dispose(){email.dispose();password.dispose();super.dispose();}
 Future<void> signIn()async{
  if(busy||!form.currentState!.validate())return;
  FocusScope.of(context).unfocus();
  setState(()=>{busy=true,failure=null});
  try{await context.app.login(email.text.trim(),password.text,remember:remember);}
  catch(e){if(mounted)setState(()=>failure=e);}finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext c)=>Scaffold(body:SafeArea(child:ListView(padding:const EdgeInsets.all(22),children:[
  Row(children:[Image.asset('assets/branding/mazraa.png',width:40,height:40),const SizedBox(width:8),Expanded(child:Text(c.tr('مزرعتي','Mazraa'),style:Theme.of(c).textTheme.titleLarge)),IconButton(onPressed:()=>preferences(c),icon:const Icon(Icons.language))]),
  const SizedBox(height:36),Center(child:Image.asset('assets/branding/mazraa.png',width:94,height:94)),const SizedBox(height:18),
  Text(c.tr('مرحبًا بعودتك','Welcome back'),style:Theme.of(c).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w700)),Text(c.tr('سجّل الدخول إلى مساحة عمل الطبيب والوكيل','Sign in to your doctor and agent workspace')),
  const SizedBox(height:20),
  SurfacePanel(child:Form(key:form,child:AutofillGroup(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
   TextFormField(controller:email,enabled:!busy,keyboardType:TextInputType.emailAddress,textDirection:TextDirection.ltr,autofillHints:const [AutofillHints.email],decoration:InputDecoration(labelText:c.tr('البريد الإلكتروني','Email'),prefixIcon:const Icon(Icons.email_outlined)),validator:(v)=>(v??'').trim().contains('@')?null:c.tr('أدخل بريدًا صحيحًا','Enter a valid email')),
   const SizedBox(height:12),TextFormField(controller:password,enabled:!busy,obscureText:hidden,autofillHints:const [AutofillHints.password],decoration:InputDecoration(labelText:c.tr('كلمة المرور','Password'),prefixIcon:const Icon(Icons.lock_outline),suffixIcon:IconButton(onPressed:()=>setState(()=>hidden=!hidden),icon:Icon(hidden?Icons.visibility_outlined:Icons.visibility_off_outlined))),validator:(v)=>(v??'').isEmpty?c.tr('أدخل كلمة المرور','Enter password'):null,onFieldSubmitted:(_)=>signIn()),
   CheckboxListTile(contentPadding:EdgeInsets.zero,value:remember,onChanged:busy?null:(v)=>setState(()=>remember=v??false),title:Text(c.tr('تذكر تسجيل الدخول','Remember sign-in'))),
   if(failure!=null)Padding(padding:const EdgeInsets.only(bottom:8),child:Text(errorMessage(c,failure),style:TextStyle(color:Theme.of(c).colorScheme.error))),
   FilledButton(onPressed:busy?null:signIn,child:busy?const SizedBox(height:20,width:20,child:CircularProgressIndicator(strokeWidth:2)):Text(c.tr('تسجيل الدخول','Sign in'))),
   TextButton(onPressed:()=>showModalBottomSheet<void>(context:c,useSafeArea:true,builder:(m)=>Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[SectionLabel(c.tr('استعادة الوصول','Recover access'),Icons.lock_reset),const SizedBox(height:12),Text(c.tr('تواصل مع إدارة المؤسسة لاستعادة حسابك.','Contact your organization administrator to recover access.')),const SizedBox(height:15),FilledButton(onPressed:()=>Navigator.pop(m),child:Text(c.tr('إغلاق','Close')))]))),child:Text(c.tr('نسيت كلمة المرور؟','Forgot password?'))),
  ])))),
  const SizedBox(height:18),Text(c.tr('اتصال آمن · حساب المؤسسة','Secure connection · Organization account'),textAlign:TextAlign.center,style:Theme.of(c).textTheme.bodySmall),
 ])));
}
class ConnectedIntro extends StatelessWidget{
 const ConnectedIntro({super.key,required this.onDone});final VoidCallback onDone;
 @override Widget build(BuildContext c)=>Scaffold(body:SafeArea(child:ListView(padding:const EdgeInsets.all(22),children:[
  Row(children:[Image.asset('assets/branding/mazraa.png',width:42,height:42),const SizedBox(width:8),Expanded(child:Text(c.tr('مزرعتي','Mazraa'),style:Theme.of(c).textTheme.titleLarge)),TextButton(onPressed:onDone,child:Text(c.tr('تخطي','Skip')))]),
  const SizedBox(height:32),Center(child:Image.asset('assets/branding/mazraa.png',width:110,height:110)),const SizedBox(height:22),
  Text(c.tr('مرحبًا بك في مزرعتي','Welcome to Mazraa'),textAlign:TextAlign.center,style:Theme.of(c).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w700)),
  Text(c.tr('الطبيب والوكيل في مساحة عمل واحدة','One workspace for doctors and agents'),textAlign:TextAlign.center),const SizedBox(height:24),
  for(final entry in [(Icons.storefront_outlined,'إدارة الفرع','Branch management','المبيعات والمخزون والحسابات','Sales, stock and finance'),(Icons.gavel_outlined,'المزادات','Auctions','إدارة المزادات ومتابعتها','Create and monitor auctions'),(Icons.medical_services_outlined,'الطبي والميدان','Medical & field','الاستشارات والزيارات والحملات','Consultations, visits and campaigns')])Padding(padding:const EdgeInsets.only(bottom:10),child:SurfacePanel(child:ListTile(contentPadding:EdgeInsets.zero,leading:Icon(entry.$1,color:green),title:Text(c.tr(entry.$2,entry.$3)),subtitle:Text(c.tr(entry.$4,entry.$5))))),
  const SizedBox(height:18),FilledButton(onPressed:onDone,child:Text(c.tr('ابدأ','Get started'))),TextButton(onPressed:()=>preferences(c),child:Text(c.tr('اللغة والمظهر','Language & appearance'))),
 ])));
}
Future<void> preferences(BuildContext c)async{
 final app=c.app;var lang=app.language,appearance=app.theme;
 final result=await showModalBottomSheet<(String,String)>(context:c,isScrollControlled:true,useSafeArea:true,builder:(m)=>StatefulBuilder(builder:(m,update)=>Padding(padding:const EdgeInsets.all(18),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  SectionLabel(c.tr('اللغة والمظهر','Language & appearance'),Icons.tune),
  for(final item in const [('ar','العربية'),('en','English')])RadioListTile<String>(value:item.$1,groupValue:lang,onChanged:(v)=>update(()=>lang=v!),title:Text(item.$2)),
  const Divider(),Wrap(spacing:8,children:[for(final item in [('light',c.tr('فاتح','Light')),('dark',c.tr('داكن','Dark')),('system',c.tr('النظام','System'))])ChoiceChip(label:Text(item.$2),selected:appearance==item.$1,onSelected:(_)=>update(()=>appearance=item.$1))]),
  const SizedBox(height:16),FilledButton(onPressed:()=>Navigator.pop(m,(lang,appearance)),child:Text(c.tr('تطبيق','Apply'))),
 ]))));
 if(result!=null&&c.mounted)await app.preferences(language:result.$1,theme:result.$2);
}
