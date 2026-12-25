import 'package:expense_app/features/dashboard/data/dashboard_sevice.dart';
import 'package:expense_app/features/emi/data/repository/emi_repostitory_iml.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:expense_app/features/dashboard/data/dashboard_repository.dart';

import 'package:expense_app/features/emi/domain/emi_calculator/emi_calculation.dart';

final dashboardServiceProvider = Provider((ref) => DashboardService(
      DashboardRepository(ref.watch(emiRepositoryProvider)),
      ref.watch(emiCalculationProvider),
    ));

final dashboardProvider = FutureProvider.autoDispose(
    (ref) => ref.watch(dashboardServiceProvider).load());