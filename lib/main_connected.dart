import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'application/agent_app.dart';
import 'data/remote_repository.dart';
import 'blueprint/connected_shell.dart';
import 'rebuild/theme.dart';
import 'rebuild/auth.dart';
export 'rebuild/auth.dart' show ConnectedSignIn, ConnectedIntro;
import 'presentation/shared/scope.dart';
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
   theme:RebuildTheme.create(Brightness.light,arabic:app.ar),darkTheme:RebuildTheme.create(Brightness.dark,arabic:app.ar),
   themeMode:app.theme=='dark'?ThemeMode.dark:app.theme=='light'?ThemeMode.light:ThemeMode.system,
   home:!introLoaded||app.starting?const Scaffold(body:Center(child:CircularProgressIndicator())):
    app.signedIn?CompactOperationScope(child:ConnectedShell(key:ValueKey(app.repo.session!.userId))):
    !introDone?ConnectedIntro(onDone:finishIntro):
    const ConnectedSignIn(),
  )));
 }
}
