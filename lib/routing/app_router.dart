import 'package:flutter/material.dart';

import '../models/models.dart';
import '../screens/employees_screen.dart';
import '../screens/home_screen.dart';
import '../screens/insights_screen.dart';
import '../screens/login_screen.dart';
import '../screens/menu_screen.dart';
import '../screens/owner_onboarding_screen.dart';
import '../screens/orders_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/tables_screen.dart';
import '../state/app_state.dart';
import '../widgets/loading_widgets.dart';

class AppRouter extends StatelessWidget {
  const AppRouter({required this.state, super.key});

  final AppState state;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 240),
    switchInCurve: Curves.easeOut,
    switchOutCurve: Curves.easeIn,
    child: state.restoringSession
        ? const KeyedSubtree(
            key: ValueKey('startup_splash'),
            child: KmStartupSplash(),
          )
        : KeyedSubtree(key: ValueKey(state.screen), child: _buildScreen()),
  );

  Widget _buildScreen() {
    final screen =
        state.role == UserRole.staff &&
            const {
              AppScreen.report,
              AppScreen.reviews,
              AppScreen.ai,
              AppScreen.aiSales,
              AppScreen.aiReviews,
              AppScreen.aiSummary,
              AppScreen.employees,
              AppScreen.employeeForm,
              AppScreen.tables,
            }.contains(state.screen)
        ? AppScreen.home
        : state.screen;

    return switch (screen) {
      AppScreen.login => LoginScreen(state: state),
      AppScreen.ownerSignUp => OwnerSignUpScreen(state: state),
      AppScreen.emailVerification => EmailVerificationScreen(state: state),
      AppScreen.restaurantSetup => RestaurantSetupScreen(state: state),
      AppScreen.home => HomeScreen(state: state),
      AppScreen.orders => OrdersScreen(state: state),
      AppScreen.orderDetail => OrderDetailScreen(state: state),
      AppScreen.menu => MenuScreen(state: state),
      AppScreen.menuForm => MenuFormScreen(state: state),
      AppScreen.profile => ProfileScreen(state: state),
      AppScreen.employees => EmployeesScreen(state: state),
      AppScreen.employeeForm => EmployeeFormScreen(state: state),
      AppScreen.tables => TablesScreen(state: state),
      AppScreen.report => ReportScreen(state: state),
      AppScreen.reviews => ReviewsScreen(state: state),
      AppScreen.ai => AiScreen(state: state),
      AppScreen.aiSales ||
      AppScreen.aiReviews ||
      AppScreen.aiSummary => AiResultScreen(state: state, screen: screen),
    };
  }
}
