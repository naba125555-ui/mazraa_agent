import 'package:flutter/material.dart';

enum SectionArt { workspace, clinical, commerce, field }

/// Compact operational section heading; no promotional photo.
class SectionBanner extends StatelessWidget {
  const SectionBanner({
    super.key,
    required this.art,
    required this.title,
    this.subtitle,
    this.icon,
    this.edgeToEdge = false,
  });

  static const homeHero =
      'assets/images/home_header_yemeni_veterinary_store_hero.webp';

  final SectionArt art;
  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool edgeToEdge;

  String get imageAsset => art == SectionArt.workspace
      ? homeHero
      : 'assets/images/agent_${art.name}.webp';

  @override
  Widget build(BuildContext context) {
    final theme=Theme.of(context);
    return Container(
      padding:const EdgeInsets.all(14),
      decoration:BoxDecoration(color:theme.colorScheme.primaryContainer,
        borderRadius:BorderRadius.circular(edgeToEdge?0:16)),
      child:Row(children:[
        if(icon!=null)...[Icon(icon,color:theme.colorScheme.primary,size:26),const SizedBox(width:12)],
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(title,style:theme.textTheme.titleLarge),
          if(subtitle!=null)Text(subtitle!,style:theme.textTheme.bodySmall),
        ])),
      ]),
    );
  }
}

class ActionTile extends StatelessWidget {
  const ActionTile({super.key, required this.title, required this.icon, required this.onTap});

  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(11)),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(icon, size: 19, color: colors.primary),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: Theme.of(context).textTheme.labelLarge)),
            ],
          ),
        ),
      ),
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile({super.key, required this.label, required this.value, required this.icon, this.onTap});

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 19, color: theme.colorScheme.primary),
              const SizedBox(height: 5),
              Text(value, style: theme.textTheme.titleLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
              Text(label, style: theme.textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}
