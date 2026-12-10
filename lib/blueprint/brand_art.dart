import 'package:flutter/material.dart';

/// Only artwork is raster; background, text, layout and interaction are widgets.
abstract final class BlueprintArt {
  static const logo='assets/branding/mazraa.png';
  static const home='assets/images/home_header_yemeni_veterinary_store_hero.webp';
  static const login='assets/images/login_header_yemeni_store_secure_access_hero.webp';
  static const commerce='assets/images/agent_commerce.webp';
  static const auction='assets/images/agent_auction.webp';
  static const clinical='assets/images/agent_clinical.webp';
  static const field='assets/images/agent_field.webp';
  static const workspace='assets/images/agent_workspace.webp';
  static const sprig='assets/decorations/botanical_hanging_sprig.webp';
  static String forPage(String id)=>switch(id[0]){
    'B'=>commerce,'A'=>auction,'V'=>clinical,_=>home,
  };
}

class BotanicalCanvas extends StatelessWidget {
  const BotanicalCanvas({super.key,required this.child});
  final Widget child;
  @override Widget build(BuildContext context){
    final dark=Theme.of(context).brightness==Brightness.dark;
    return Stack(fit:StackFit.expand,children:[
      DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:dark?const [Color(0xff063f34),Color(0xff0d1510)]:const [Color(0xffcef4df),Color(0xfffcfaf2)]))),
      PositionedDirectional(top:100,end:-30,child:IgnorePointer(child:Opacity(opacity:dark ? .12 : .19,child:Image.asset(BlueprintArt.sprig,width:125,excludeFromSemantics:true)))),
      PositionedDirectional(bottom:-25,start:-25,child:IgnorePointer(child:Opacity(opacity:dark ? .15 : .24,child:Transform.flip(flipX:true,child:Image.asset(BlueprintArt.sprig,width:145,excludeFromSemantics:true))))),
      child,
    ]);
  }
}

class BrandArtwork extends StatelessWidget {
  const BrandArtwork({super.key,required this.asset,required this.accent,this.height=180});
  final String asset;
  final Color accent;
  final double height;
  @override Widget build(BuildContext context){
    final dark=Theme.of(context).brightness==Brightness.dark;
    return ClipRRect(borderRadius:BorderRadius.circular(24),child:SizedBox(height:height,width:double.infinity,child:Stack(fit:StackFit.expand,children:[
      DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:AlignmentDirectional.topStart,end:AlignmentDirectional.bottomEnd,colors:dark?[const Color(0xff174b31),const Color(0xff0d1510)]:[const Color(0xffe9f0e5),const Color(0xfffcfaf2)]))),
      PositionedDirectional(top:-15,end:-18,child:Opacity(opacity:dark ? .11 : .18,child:Image.asset(BlueprintArt.sprig,width:115,excludeFromSemantics:true))),
      Padding(padding:const EdgeInsets.all(10),child:Image.asset(asset,fit:BoxFit.contain,excludeFromSemantics:true,filterQuality:FilterQuality.medium)),
    ])));
  }
}

class WorkspaceHero extends StatelessWidget {
  const WorkspaceHero({super.key,required this.asset,required this.title,required this.subtitle,required this.accent,required this.eyebrow});
  final String asset,title,subtitle,eyebrow;
  final Color accent;
  @override Widget build(BuildContext context){
    final theme=Theme.of(context);
    return Container(padding:const EdgeInsets.all(16),
      decoration:BoxDecoration(color:theme.brightness==Brightness.dark?const Color(0xff174b31):const Color(0xff1f6e43),borderRadius:BorderRadius.circular(16)),
      child:Row(children:[
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(title,style:theme.textTheme.titleLarge?.copyWith(color:Colors.white,fontWeight:FontWeight.w800)),
          if(subtitle.isNotEmpty)Text(subtitle,style:theme.textTheme.bodySmall?.copyWith(color:Colors.white)),
        ])),
        const SizedBox(width:12),
        Icon(asset==BlueprintArt.auction?Icons.gavel_outlined:asset==BlueprintArt.clinical?Icons.medical_services_outlined:asset==BlueprintArt.commerce?Icons.storefront_outlined:Icons.dashboard_outlined,color:Colors.white,size:30),
      ]),
    );
  }
}
