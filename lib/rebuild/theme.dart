import 'package:flutter/material.dart';
abstract final class RebuildTheme{
 static ThemeData create(Brightness brightness,{required bool arabic}){
  final dark=brightness==Brightness.dark;
  final colors=ColorScheme.fromSeed(seedColor:const Color(0xff1f6e43),brightness:brightness).copyWith(
   primary:dark?const Color(0xff83c99e):const Color(0xff1f6e43),onPrimary:dark?const Color(0xff102619):Colors.white,
   primaryContainer:dark?const Color(0xff224b35):const Color(0xffe5f1e8),
   secondary:dark?const Color(0xfff4b57b):const Color(0xffc9772b),
   tertiary:dark?const Color(0xff88c6e2):const Color(0xff2a6f97),
   surface:dark?const Color(0xff17231b):Colors.white,onSurface:dark?const Color(0xfff0f5f1):const Color(0xff18251e),
   onSurfaceVariant:dark?const Color(0xffb7c7bc):const Color(0xff58645d),outline:dark?const Color(0xff43594b):const Color(0xffd6dbd6));
  final font=arabic?'IBM Plex Sans Arabic':'Inter';
  final border=OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:BorderSide(color:colors.outline));
  return ThemeData(useMaterial3:true,brightness:brightness,colorScheme:colors,fontFamily:font,
   fontFamilyFallback:arabic?const ['Inter']:const ['IBM Plex Sans Arabic'],
   scaffoldBackgroundColor:dark?const Color(0xff101c16):const Color(0xfff7f8f6),
   textTheme:TextTheme(titleLarge:TextStyle(fontSize:20,fontWeight:FontWeight.w700,color:colors.onSurface),titleMedium:TextStyle(fontSize:15,fontWeight:FontWeight.w700,color:colors.onSurface),bodyMedium:TextStyle(fontSize:13,height:1.35,color:colors.onSurface),bodySmall:TextStyle(fontSize:11,color:colors.onSurfaceVariant)),
   appBarTheme:AppBarTheme(backgroundColor:colors.surface,surfaceTintColor:Colors.transparent,elevation:0,centerTitle:false,titleTextStyle:TextStyle(fontFamily:font,fontSize:19,fontWeight:FontWeight.w700,color:colors.onSurface)),
   cardTheme:CardThemeData(color:colors.surface,margin:EdgeInsets.zero,elevation:1,shadowColor:const Color(0x14000000),surfaceTintColor:Colors.transparent,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16),side:BorderSide(color:colors.outline))),
   inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:colors.surface,border:border,enabledBorder:border,focusedBorder:border.copyWith(borderSide:BorderSide(color:colors.primary,width:1.5)),contentPadding:const EdgeInsets.symmetric(horizontal:12,vertical:13)),
   filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(minimumSize:const Size(48,46),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)))),
   outlinedButtonTheme:OutlinedButtonThemeData(style:OutlinedButton.styleFrom(minimumSize:const Size(48,44),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)))),
   navigationBarTheme:NavigationBarThemeData(height:66,backgroundColor:colors.surface,indicatorColor:const Color(0xff1f6e43),indicatorShape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)),iconTheme:WidgetStateProperty.resolveWith((states)=>IconThemeData(color:states.contains(WidgetState.selected)?Colors.white:colors.onSurfaceVariant)),labelTextStyle:WidgetStateProperty.resolveWith((states)=>TextStyle(color:states.contains(WidgetState.selected)?colors.primary:colors.onSurfaceVariant,fontSize:11,fontWeight:FontWeight.w700,fontFamily:font))),
   bottomSheetTheme:BottomSheetThemeData(backgroundColor:colors.surface,showDragHandle:true,shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(22)))),
   snackBarTheme:const SnackBarThemeData(behavior:SnackBarBehavior.floating),dividerTheme:DividerThemeData(color:colors.outline));
 }
}
