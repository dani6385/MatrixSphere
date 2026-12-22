import 'package:flutter/material.dart';

enum CakeRecipePreset {
  butterCookies,
  browniesBox,
  spongeRoll,
  custom,
}

@immutable
class CakeSimulationInput {
  final String recipeName;
  final double flourKg; // misal: 1.0 kg tepung
  final double hydrationFactor; // rasio total adonan dibanding tepung (misal: 2.1x)
  final double weightPerPieceGrams; // berat 1 kue (gram)
  final int piecesPerPack; // isi per pack (pcs)
  final double wastePercent; // susut/reject adonan (%)
  final double flourPricePerKg; // harga tepung / kg (Rp)
  final double extraIngredientsCostPerKgFlour; // gula, telur, mentega, dll per 1kg tepung
  final double packagingCostPerPack; // kemasan/stiker per pack (Rp)
  final double sellingPricePerPack; // harga jual per pack (Rp)

  const CakeSimulationInput({
    required this.recipeName,
    this.flourKg = 1.0,
    this.hydrationFactor = 2.1,
    this.weightPerPieceGrams = 35,
    this.piecesPerPack = 6,
    this.wastePercent = 3.0,
    this.flourPricePerKg = 14000,
    this.extraIngredientsCostPerKgFlour = 46000,
    this.packagingCostPerPack = 2500,
    this.sellingPricePerPack = 28000,
  });

  CakeSimulationInput copyWith({
    String? recipeName,
    double? flourKg,
    double? hydrationFactor,
    double? weightPerPieceGrams,
    int? piecesPerPack,
    double? wastePercent,
    double? flourPricePerKg,
    double? extraIngredientsCostPerKgFlour,
    double? packagingCostPerPack,
    double? sellingPricePerPack,
  }) {
    return CakeSimulationInput(
      recipeName: recipeName ?? this.recipeName,
      flourKg: flourKg ?? this.flourKg,
      hydrationFactor: hydrationFactor ?? this.hydrationFactor,
      weightPerPieceGrams: weightPerPieceGrams ?? this.weightPerPieceGrams,
      piecesPerPack: piecesPerPack ?? this.piecesPerPack,
      wastePercent: wastePercent ?? this.wastePercent,
      flourPricePerKg: flourPricePerKg ?? this.flourPricePerKg,
      extraIngredientsCostPerKgFlour:
          extraIngredientsCostPerKgFlour ?? this.extraIngredientsCostPerKgFlour,
      packagingCostPerPack: packagingCostPerPack ?? this.packagingCostPerPack,
      sellingPricePerPack: sellingPricePerPack ?? this.sellingPricePerPack,
    );
  }
}

@immutable
class CakeSimulationResult {
  final double rawDoughGrams;
  final double usableDoughGrams;
  final int totalPieces;
  final int fullPacks;
  final int remainderPieces;
  final double ingredientsCost;
  final double packagingCost;
  final double totalCost;
  final double estimatedRevenue;
  final double estimatedGrossProfit;
  final double hppPerPack;

  const CakeSimulationResult({
    required this.rawDoughGrams,
    required this.usableDoughGrams,
    required this.totalPieces,
    required this.fullPacks,
    required this.remainderPieces,
    required this.ingredientsCost,
    required this.packagingCost,
    required this.totalCost,
    required this.estimatedRevenue,
    required this.estimatedGrossProfit,
    required this.hppPerPack,
  });

  factory CakeSimulationResult.fromInput(CakeSimulationInput input) {
    final safeFlour = input.flourKg < 0 ? 0.0 : input.flourKg;
    final safePieceGrams =
        input.weightPerPieceGrams <= 0 ? 1.0 : input.weightPerPieceGrams;
    final safePackSize = input.piecesPerPack <= 0 ? 1 : input.piecesPerPack;
    final safeWaste = input.wastePercent.clamp(0.0, 80.0);

    final rawDough = safeFlour * 1000.0 * input.hydrationFactor;
    final usableDough = rawDough * (1.0 - (safeWaste / 100.0));
    final pieces = (usableDough / safePieceGrams).floor();
    final packs = pieces ~/ safePackSize;
    final rem = pieces % safePackSize;

    final ingCost = safeFlour *
        (input.flourPricePerKg + input.extraIngredientsCostPerKgFlour);
    final pkgCost = packs * input.packagingCostPerPack;
    final totalHpp = ingCost + pkgCost;
    final revenue = packs * input.sellingPricePerPack;
    final profit = revenue - totalHpp;
    final unitHpp = packs > 0 ? totalHpp / packs : totalHpp;

    return CakeSimulationResult(
      rawDoughGrams: rawDough,
      usableDoughGrams: usableDough,
      totalPieces: pieces,
      fullPacks: packs,
      remainderPieces: rem,
      ingredientsCost: ingCost,
      packagingCost: pkgCost,
      totalCost: totalHpp,
      estimatedRevenue: revenue,
      estimatedGrossProfit: profit,
      hppPerPack: unitHpp,
    );
  }
}

@immutable
class SimulationCompanyDrawer {
  final String name;
  final String subtitle;
  final String bannerUrl;
  final String photoUrl;

  const SimulationCompanyDrawer({
    required this.name,
    required this.subtitle,
    required this.bannerUrl,
    required this.photoUrl,
  });
}

@immutable
class SimulationUserDrawer {
  final String name;
  final String roleLabel;
  final String email;
  final String bannerUrl;
  final String photoUrl;
  final bool isOnline;

  const SimulationUserDrawer({
    required this.name,
    required this.roleLabel,
    required this.email,
    required this.bannerUrl,
    required this.photoUrl,
    this.isOnline = true,
  });
}
