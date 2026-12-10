import 'package:flutter/material.dart';

abstract final class Brand {
  static const forest=Color(0xFF1F6E43),orange=Color(0xFFC9772B),ivory=Color(0xFFF7F8F6),
    night=Color(0xFF0D1510),mint=Color(0xFF83C99E),clinical=Color(0xFF2A6F97);
  static ThemeData theme(Brightness brightness){
    final dark=brightness==Brightness.dark;
    final c=ColorScheme.fromSeed(seedColor:forest,brightness:brightness).copyWith(
      primary:dark?mint:forest,onPrimary:dark?night:Colors.white,
      primaryContainer:dark?const Color(0xFF174B31):const Color(0xFFE5F1E8),
      secondary:dark?const Color(0xFFFFA278):orange,
      surface:dark?const Color(0xFF17231B):const Color(0xFFFFFFFF),
      onSurface:dark?const Color(0xFFECEDE8):const Color(0xFF18251E),
      onSurfaceVariant:dark?const Color(0xFFB3C0B5):const Color(0xFF58645D),
      outline:dark?const Color(0xFF536057):const Color(0xFFD6DBD6),
    );
    final border=OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide(color:c.outline));
    return ThemeData(useMaterial3:true,colorScheme:c,fontFamily:'Cairo',fontFamilyFallback:const ['Noto Sans Arabic','Arial'],
      scaffoldBackgroundColor:dark?const Color(0xFF101C16):const Color(0xFFF7F8F6),
      textTheme:TextTheme(headlineLarge:TextStyle(fontSize:28,fontWeight:FontWeight.w800,color:c.onSurface),
        headlineSmall:TextStyle(fontSize:23,fontWeight:FontWeight.w800,color:c.onSurface),
        titleLarge:TextStyle(fontSize:20,fontWeight:FontWeight.w700,color:c.onSurface),
        titleMedium:TextStyle(fontSize:15,fontWeight:FontWeight.w700,color:c.onSurface),
        bodyLarge:TextStyle(fontSize:15,height:1.45,color:c.onSurface),
        bodyMedium:TextStyle(fontSize:13,height:1.45,color:c.onSurface),
        labelLarge:TextStyle(fontSize:14,fontWeight:FontWeight.w700,color:c.onSurface)),
      appBarTheme:AppBarTheme(centerTitle:true,backgroundColor:dark?const Color(0xFF101C16):const Color(0xFFF7F8F6),surfaceTintColor:Colors.transparent,elevation:0,
        titleTextStyle:TextStyle(fontFamily:'Cairo',fontSize:18,fontWeight:FontWeight.w700,color:c.onSurface)),
      cardTheme:CardThemeData(elevation:1,shadowColor:const Color(0x16000000),surfaceTintColor:Colors.transparent,color:c.surface,margin:EdgeInsets.zero,
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16),side:BorderSide(color:c.outline))),
      inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:c.surface,border:border,enabledBorder:border,
        focusedBorder:border.copyWith(borderSide:BorderSide(color:c.primary,width:1.5)),contentPadding:const EdgeInsets.all(15)),
      filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(minimumSize:const Size(48,52),
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)))),
      outlinedButtonTheme:OutlinedButtonThemeData(style:OutlinedButton.styleFrom(minimumSize:const Size(48,50),
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14)))),
      navigationBarTheme:NavigationBarThemeData(height:70,backgroundColor:c.surface,indicatorColor:c.primaryContainer,
        labelTextStyle:WidgetStatePropertyAll(TextStyle(fontFamily:'Cairo',fontSize:11,fontWeight:FontWeight.w700,color:c.onSurface))),
      dividerTheme:DividerThemeData(color:c.outline,space:24),
      bottomSheetTheme:BottomSheetThemeData(backgroundColor:c.surface,showDragHandle:true,
        shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(28)))),
      snackBarTheme:const SnackBarThemeData(behavior:SnackBarBehavior.floating),
    );
  }
}
