
import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/company_profile_model.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/ui/screens/home/widgets/menu_drawer_items.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

class AppMainDrawer extends StatelessWidget {
  final RtdbService dbService;
  final VoidCallback? onBeforeNavigate;

  const AppMainDrawer({
    super.key,
    String? currentSellerId,
    required this.dbService,
    this.onBeforeNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: dbService.ref('company_profile').onValue,
      builder: (drawerContext, snapshot) {
        final rawValue = snapshot.data?.snapshot.value;
        final rawCompany = rawValue is Map<dynamic, dynamic> ? rawValue : null;
        final company = CompanyProfileModel.fromMap(rawCompany);

        return SharedProjectDrawer(
          menuBuilder: (menuContext, currentRoute) {
            return getDrawerSideMenuItems(menuContext, currentRoute);
          },
          header: UserAccountsDrawerHeader(
            decoration: const BoxDecoration(color: Colors.blue),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              backgroundImage: company.hasLogo
                  ? NetworkImage(company.logoUrl!)
                  : null,
              child: !company.hasLogo
                  ? const Icon(Icons.apartment, size: 40, color: Colors.blue)
                  : null,
            ),
            accountName: Text(company.name),
            accountEmail: Text(company.email),
            onDetailsPressed: () {
              onBeforeNavigate?.call();
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!context.mounted) return;
                AppNavigation.openCompanyProfile(context);
              });
            },
          ),
        );
      },
    );
  }
}
