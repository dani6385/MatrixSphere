import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'widgets/simulation_appbar.dart';
import 'widgets/simulation_body.dart';
import 'widgets/simulation_data.dart';
import 'widgets/simulation_end_drawer.dart';
import 'widgets/simulation_main_drawer.dart';

class SimulationScreen extends StatefulWidget {
  const SimulationScreen({super.key});

  @override
  State<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState extends State<SimulationScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late CakeSimulationInput _input;

  static const _company = SimulationCompanyDrawer(
    name: 'Matrix Sphere',
    subtitle: 'Kalkulasi Batch, HPP & Produksi Kue',
    bannerUrl:
        'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=1200',
    photoUrl:
        'https://images.unsplash.com/photo-1558494949-ef010cbdcc31?w=400',
  );

  static const _user = SimulationUserDrawer(
    name: 'Dani Nurjaman',
    roleLabel: 'Teknisi Pengairan & Kelistrikan',
    email: 'dani@matrixsphere.local',
    bannerUrl:
        'https://images.unsplash.com/photo-1451187580459-43490279c0fa?w=1200',
    photoUrl:
        'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400',
    isOnline: true,
  );

  @override
  void initState() {
    super.initState();
    _input = _presetInput(CakeRecipePreset.butterCookies);
  }

  CakeSimulationInput _presetInput(CakeRecipePreset preset) {
    switch (preset) {
      case CakeRecipePreset.butterCookies:
        return const CakeSimulationInput(
          recipeName: 'Kue Kering Mentega',
          flourKg: 1.0,
          hydrationFactor: 2.1,
          weightPerPieceGrams: 35,
          piecesPerPack: 6,
          wastePercent: 3.0,
          flourPricePerKg: 14000,
          extraIngredientsCostPerKgFlour: 46000,
          packagingCostPerPack: 2500,
          sellingPricePerPack: 28000,
        );
      case CakeRecipePreset.browniesBox:
        return const CakeSimulationInput(
          recipeName: 'Brownies Potong',
          flourKg: 1.0,
          hydrationFactor: 2.6,
          weightPerPieceGrams: 65,
          piecesPerPack: 4,
          wastePercent: 4.0,
          flourPricePerKg: 14000,
          extraIngredientsCostPerKgFlour: 62000,
          packagingCostPerPack: 3500,
          sellingPricePerPack: 38000,
        );
      case CakeRecipePreset.spongeRoll:
        return const CakeSimulationInput(
          recipeName: 'Bolu Gulung Pack',
          flourKg: 1.0,
          hydrationFactor: 3.0,
          weightPerPieceGrams: 80,
          piecesPerPack: 3,
          wastePercent: 5.0,
          flourPricePerKg: 14000,
          extraIngredientsCostPerKgFlour: 54000,
          packagingCostPerPack: 3000,
          sellingPricePerPack: 35000,
        );
      case CakeRecipePreset.custom:
        return _input.copyWith(recipeName: 'Resep Kustom');
    }
  }

  void _applyPreset(CakeRecipePreset preset) {
    setState(() => _input = _presetInput(preset));
  }

  void _resetToDefault() {
    setState(() => _input = _presetInput(CakeRecipePreset.butterCookies));
  }

  Future<void> _copySummary() async {
    final res = CakeSimulationResult.fromInput(_input);
    final summary = [
      'Resep: ${_input.recipeName}',
      'Tepung: ${_input.flourKg.toStringAsFixed(1)} kg',
      'Hasil: ${res.fullPacks} pack (${res.totalPieces} pcs, sisa ${res.remainderPieces} pcs)',
      'HPP / pack: Rp ${res.hppPerPack.toStringAsFixed(0)}',
      'Est. omzet: Rp ${res.estimatedRevenue.toStringAsFixed(0)}',
      'Est. laba kotor: Rp ${res.estimatedGrossProfit.toStringAsFixed(0)}',
    ].join('\n');

    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ringkasan batch produksi disalin.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: SimulationAppBar(
        recipeName: _input.recipeName,
        onPresetSelected: _applyPreset,
        onReset: _resetToDefault,
        onOpenEndDrawer: () => _scaffoldKey.currentState?.openEndDrawer(),
      ),
      drawer: SimulationMainDrawer(
        company: _company,
        onSelectPreset: _applyPreset,
        onNavigateHome: () => context.go('/'),
        onNavigateFinancial: () => context.push('/financial'),
        onNavigateTransaction: () => context.push('/transaction'),
        onNavigateManagement: () => context.push('/management'),
        onNavigateStreaming: () => context.push('/streaming'),
        onNavigateSettings: () => context.push('/settings'),
      ),
      endDrawer: SimulationEndDrawer(
        user: _user,
        onOpenProfile: () => context.push('/profile'),
        onOpenCompanyProfile: () => context.push('/company-profile'),
        onOpenSettings: () => context.push('/settings'),
        onLogout: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sesi keluar belum terhubung')),
          );
        },
      ),
      body: SimulationBody(
        input: _input,
        onChanged: (next) => setState(() => _input = next),
        onApplyToTransactionNote: _copySummary,
      ),
    );
  }
}
