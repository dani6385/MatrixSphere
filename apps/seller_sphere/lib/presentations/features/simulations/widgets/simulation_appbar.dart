import 'package:flutter/material.dart';
import 'simulation_data.dart';

class SimulationAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String recipeName;
  final bool isBusy;
  final ValueChanged<CakeRecipePreset>? onPresetSelected;
  final VoidCallback? onReset;
  final VoidCallback? onOpenEndDrawer;

  const SimulationAppBar({
    super.key,
    this.title = 'Simulasi Produksi Kue',
    this.recipeName = 'Kue Kering Mentega',
    this.isBusy = false,
    this.onPresetSelected,
    this.onReset,
    this.onOpenEndDrawer,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 2);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 2,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
          Text(
            recipeName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
      actions: [
        if (onPresetSelected != null)
          PopupMenuButton<CakeRecipePreset>(
            icon: const Icon(Icons.bakery_dining_outlined),
            tooltip: 'Preset resep kue',
            onSelected: onPresetSelected,
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: CakeRecipePreset.butterCookies,
                child: Text('Preset: Kue Kering Mentega'),
              ),
              PopupMenuItem(
                value: CakeRecipePreset.browniesBox,
                child: Text('Preset: Brownies Potong'),
              ),
              PopupMenuItem(
                value: CakeRecipePreset.spongeRoll,
                child: Text('Preset: Bolu Gulung Pack'),
              ),
            ],
          ),
        if (onReset != null)
          IconButton(
            icon: const Icon(Icons.restart_alt),
            tooltip: 'Reset ke 1 kg tepung',
            onPressed: isBusy ? null : onReset,
          ),
        if (onOpenEndDrawer != null)
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Profil & Panel',
            onPressed: onOpenEndDrawer,
          ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: isBusy
            ? const LinearProgressIndicator(minHeight: 2)
            : const SizedBox(height: 2),
      ),
    );
  }
}
