import 'package:booking_futsal/screens/booking/booking_detail_screen.dart';
import 'package:booking_futsal/screens/booking/booking_form_screen.dart';
import 'package:booking_futsal/screens/dashboard/dashboard_screen.dart';
import 'package:booking_futsal/screens/fields/fields_screen.dart';
import 'package:booking_futsal/screens/history/history_screen.dart';
import 'package:booking_futsal/screens/schedule/schedule_screen.dart';
import 'package:go_router/go_router.dart';

class AppRoutes {
  AppRoutes._();

  static const dashboard = '/';
  static const fields = '/fields';
  static const schedule = '/schedule';
  static const history = '/history';
  static const bookingForm = '/booking/form';
  static const bookingDetail = '/booking/:id';

  static String bookingDetailPath(int id) => '/booking/$id';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.dashboard,
  routes: [
    GoRoute(
      path: AppRoutes.dashboard,
      builder: (context, state) => const DashboardScreen(),
    ),
    GoRoute(
      path: AppRoutes.fields,
      builder: (context, state) => const FieldsScreen(),
    ),
    GoRoute(
      path: AppRoutes.schedule,
      builder: (context, state) => const ScheduleScreen(),
    ),
    GoRoute(
      path: AppRoutes.history,
      builder: (context, state) => const HistoryScreen(),
    ),
    GoRoute(
      path: AppRoutes.bookingForm,
      builder: (context, state) {
        final args = state.extra is BookingFormArgs
            ? state.extra as BookingFormArgs
            : const BookingFormArgs();
        return BookingFormScreen(args: args);
      },
    ),
    GoRoute(
      path: AppRoutes.bookingDetail,
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');
        return BookingDetailScreen(bookingId: id);
      },
    ),
  ],
);
