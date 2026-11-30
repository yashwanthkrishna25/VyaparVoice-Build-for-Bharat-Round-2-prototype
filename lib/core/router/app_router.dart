import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/shell/main_app_shell.dart';
import '../../features/accounting/presentation/accountant_dashboard_screen.dart';
import '../../features/authentication/presentation/brand_intro_screen.dart';
import '../../features/authentication/presentation/phone_otp_screens.dart';
import '../../features/authentication/presentation/role_selection_screen.dart';
import '../../features/authentication/presentation/shop_registration_screen.dart';
import '../../features/authentication/presentation/splash_language_screen.dart';
import '../../features/expenses/presentation/expenses_suppliers_screens.dart';
import '../../features/inventory/presentation/inventory_screen.dart';
import '../../features/owner_settings/presentation/owner_settings_screen.dart';
import '../../features/staff/presentation/staff_management_screen.dart';
import '../../features/voice/presentation/screens/voice_assistant_screen.dart';

GoRouter createAppRouter({String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        name: 'intro',
        pageBuilder: (_, _) => const MaterialPage(child: BrandIntroScreen()),
      ),
      GoRoute(
        path: '/language',
        name: 'splash',
        pageBuilder: (_, _) =>
            const MaterialPage(child: SplashLanguageScreen()),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        pageBuilder: (_, _) => const MaterialPage(child: PhoneLoginScreen()),
      ),
      GoRoute(
        path: '/otp',
        name: 'otp',
        pageBuilder: (_, state) => MaterialPage(
          child: OtpVerificationScreen(
            phone: state.uri.queryParameters['phone'] ?? '',
            isStaffLogin: state.uri.queryParameters['staff'] == 'true',
          ),
        ),
      ),
      GoRoute(
        path: '/roles',
        name: 'roles',
        pageBuilder: (_, _) => const MaterialPage(child: RoleSelectionScreen()),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        pageBuilder: (_, state) => MaterialPage(
          child: ShopRegistrationScreen(
            initialPhone: state.uri.queryParameters['phone'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/app',
        name: 'app-shell',
        pageBuilder: (_, _) => const MaterialPage(child: MainAppShell()),
      ),
      GoRoute(
        path: '/voice',
        name: 'voice-assistant',
        pageBuilder: (_, _) =>
            const MaterialPage(child: VoiceAssistantScreen()),
      ),
      GoRoute(
        path: '/inventory',
        name: 'inventory',
        pageBuilder: (_, _) => const MaterialPage(child: InventoryScreen()),
      ),
      GoRoute(
        path: '/expenses',
        name: 'expenses',
        pageBuilder: (_, _) => const MaterialPage(child: ExpensesScreen()),
      ),
      GoRoute(
        path: '/suppliers',
        name: 'suppliers',
        pageBuilder: (_, _) => const MaterialPage(child: SuppliersScreen()),
      ),
      GoRoute(
        path: '/staff',
        name: 'staff',
        pageBuilder: (_, _) =>
            const MaterialPage(child: StaffManagementScreen()),
      ),
      GoRoute(
        path: '/accountant',
        name: 'accountant',
        pageBuilder: (_, _) =>
            const MaterialPage(child: AccountantDashboardScreen()),
      ),
      GoRoute(
        path: '/owner-settings',
        name: 'owner-settings',
        pageBuilder: (_, _) => const MaterialPage(child: OwnerSettingsScreen()),
      ),
    ],
  );
}

final appRouter = createAppRouter();
