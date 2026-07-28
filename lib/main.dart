import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme/app_theme.dart';
import 'modules/auth/views/login_view.dart';
import 'modules/auth/views/register_view.dart';
import 'modules/auth/views/otp_view.dart';
import 'modules/ride/views/map_view.dart';
import 'modules/ride/views/offer_view.dart';
import 'modules/ride/views/searching_view.dart';
import 'modules/ride/views/active_ride_view.dart';
import 'modules/ride/views/rating_view.dart';
import 'core/views/home_view.dart';
import 'modules/courier/views/courier_map_view.dart';
import 'modules/courier/views/package_details_view.dart';
import 'modules/courier/views/recipient_details_view.dart';
import 'modules/courier/views/courier_offer_view.dart';
import 'modules/courier/views/courier_searching_view.dart';
import 'modules/courier/views/courier_active_view.dart';
import 'modules/driver/views/driver_home_view.dart';
import 'modules/driver/views/driver_active_ride_view.dart';
import 'modules/driver/views/driver_rating_view.dart';
import 'modules/driver/views/driver_vehicle_registration_view.dart';
import 'core/views/location_picker_view.dart';
import 'modules/intercity/views/intercity_search_view.dart';
import 'modules/intercity/views/intercity_searching_view.dart';
import 'modules/intercity/views/intercity_active_view.dart';
import 'modules/intercity/views/intercity_results_view.dart';
import 'modules/intercity/views/intercity_scheduled_offers_view.dart';
import 'modules/intercity/views/intercity_booking_view.dart';
import 'modules/rental/views/rental_search_view.dart';
import 'modules/rental/views/rental_results_view.dart';
import 'modules/rental/views/rental_details_view.dart';
import 'modules/rental/owner_views/owner_home_view.dart';
import 'modules/rental/owner_views/add_vehicle_view.dart';
import 'modules/rental/owner_views/active_rental_view.dart';
import 'modules/profile/views/settings_view.dart';
import 'modules/profile/views/edit_profile_view.dart';
import 'modules/profile/views/history_view.dart';
import 'modules/profile/views/history_details_view.dart';
import 'modules/profile/views/notifications_view.dart';
import 'modules/auth/views/banned_view.dart';
import 'modules/admin/views/admin_dashboard_view.dart';
import 'modules/admin/views/admin_users_view.dart';
import 'modules/admin/views/admin_reports_view.dart';
import 'modules/chat/views/chat_overlay_widget.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Supabase.initialize(
    url: 'https://iuqkzyekowthksunnaqf.supabase.co',
    anonKey: 'sb_publishable_iyJlSAykX7e5UasP2AE-cQ_n-V2BowM',
  );
  
  runApp(const DunaApp());
}

final GoRouter _router = GoRouter(
  initialLocation: '/login',
  routes: [
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginView(),
    ),
    GoRoute(
      path: '/banned',
      builder: (context, state) {
        final reason = state.extra as String?;
        return BannedView(banReason: reason);
      },
    ),
    GoRoute(
      path: '/admin/dashboard',
      builder: (context, state) => const AdminDashboardView(),
    ),
    GoRoute(
      path: '/admin/users',
      builder: (context, state) => const AdminUsersView(),
    ),
    GoRoute(
      path: '/admin/reports',
      builder: (context, state) => const AdminReportsView(),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterView(),
    ),
    GoRoute(
      path: '/otp',
      builder: (context, state) => const OtpView(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomeView(),
    ),
    GoRoute(
      path: '/ride/map',
      builder: (context, state) => const MapView(),
    ),
    GoRoute(
      path: '/ride/offer',
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>? ?? {};
        return OfferView(
          origin: args['origin'] as String? ?? 'Mi ubicación actual',
          destination: args['destination'] as String? ?? 'Destino seleccionado',
          originLat: args['origin_lat'] as double?,
          originLng: args['origin_lng'] as double?,
          destLat: args['dest_lat'] as double?,
          destLng: args['dest_lng'] as double?,
        );
      },
    ),
    GoRoute(
      path: '/ride/searching',
      builder: (context, state) {
        final rideId = state.extra as int?;
        return SearchingView(rideId: rideId);
      },
    ),
    GoRoute(
      path: '/ride/active',
      builder: (context, state) {
        final ride = state.extra as Map<String, dynamic>?;
        return ActiveRideView(rideData: ride);
      },
    ),
    GoRoute(
      path: '/ride/rating',
      builder: (context, state) {
        final ride = state.extra as Map<String, dynamic>?;
        return RatingView(rideData: ride);
      },
    ),
    GoRoute(
      path: '/courier/map',
      builder: (context, state) => const CourierMapView(),
    ),
    GoRoute(
      path: '/courier/package_details',
      builder: (context, state) => const PackageDetailsView(),
    ),
    GoRoute(
      path: '/courier/recipient',
      builder: (context, state) => const RecipientDetailsView(),
    ),
    GoRoute(
      path: '/courier/offer',
      builder: (context, state) => const CourierOfferView(),
    ),
    GoRoute(
      path: '/courier/searching',
      builder: (context, state) {
        final reqId = state.extra as int?;
        return CourierSearchingView(requestId: reqId);
      },
    ),
    GoRoute(
      path: '/courier/active',
      builder: (context, state) {
        final req = state.extra as Map<String, dynamic>?;
        return CourierActiveView(requestData: req);
      },
    ),
    GoRoute(
      path: '/driver/home',
      builder: (context, state) {
        final mode = state.extra as String? ?? 'Chofer';
        return DriverHomeView(mode: mode);
      },
    ),
    GoRoute(
      path: '/driver/location_picker',
      builder: (context, state) => const LocationPickerView(),
    ),
    GoRoute(
      path: '/driver/active',
      builder: (context, state) {
        final req = state.extra as Map<String, dynamic>?;
        return DriverActiveRideView(request: req);
      },
    ),
    GoRoute(
      path: '/driver/rating',
      builder: (context, state) {
        final req = state.extra as Map<String, dynamic>?;
        return DriverRatingView(request: req);
      },
    ),
    GoRoute(
      path: '/driver/register_vehicle',
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>? ?? {};
        final mode = args['mode'] as String? ?? 'Chofer';
        final isEditing = args['isEditing'] as bool? ?? false;
        return DriverVehicleRegistrationView(targetMode: mode, isEditing: isEditing);
      },
    ),
    GoRoute(
      path: '/intercity/search',
      builder: (context, state) => const IntercitySearchView(),
    ),
    GoRoute(
      path: '/intercity/searching',
      builder: (context, state) {
        final requestId = state.extra as int;
        return IntercitySearchingView(requestId: requestId);
      },
    ),
    GoRoute(
      path: '/intercity/scheduled_offers',
      builder: (context, state) {
        final requestId = state.extra as int;
        return IntercityScheduledOffersView(requestId: requestId);
      },
    ),
    GoRoute(
      path: '/intercity/active',
      builder: (context, state) {
        final request = state.extra as Map<String, dynamic>?;
        return IntercityActiveView(requestData: request);
      },
    ),
    GoRoute(
      path: '/intercity/results',
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>;
        return IntercityResultsView(searchArgs: args);
      },
    ),
    GoRoute(
      path: '/intercity/booking',
      builder: (context, state) {
        final trip = state.extra as Map<String, dynamic>? ?? {};
        return IntercityBookingView(tripData: trip);
      },
    ),
    GoRoute(
      path: '/rental/search',
      builder: (context, state) => const RentalSearchView(),
    ),
    GoRoute(
      path: '/rental/results',
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>? ?? {};
        return RentalResultsView(searchArgs: args);
      },
    ),
    GoRoute(
      path: '/rental/details',
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>? ?? {};
        return RentalDetailsView(rentalData: args);
      },
    ),
    // Rutas para Modo Propietario (Alquiler de Vehículos)
    GoRoute(
      path: '/owner/home',
      builder: (context, state) => const OwnerHomeView(),
    ),
    GoRoute(
      path: '/owner/add',
      builder: (context, state) {
        final vehicle = state.extra as Map<String, dynamic>?;
        return AddVehicleView(vehicleToEdit: vehicle);
      },
    ),
    GoRoute(
      path: '/owner/active',
      builder: (context, state) => const OwnerActiveRentalView(),
    ),
    GoRoute(
      path: '/profile/settings',
      builder: (context, state) => const SettingsView(),
    ),
    GoRoute(
      path: '/profile/edit',
      builder: (context, state) => const EditProfileView(),
    ),
    GoRoute(
      path: '/profile/history',
      builder: (context, state) => const HistoryView(),
    ),
    GoRoute(
      path: '/profile/history_details',
      builder: (context, state) {
        final data = state.extra as Map<String, dynamic>;
        return HistoryDetailsView(itemData: data);
      },
    ),
    GoRoute(
      path: '/profile/notifications',
      builder: (context, state) => const NotificationsView(),
    ),
  ],
);

// Global notifier para cambiar el tema desde cualquier parte (para prototipos rápidos)
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.dark);

class DunaApp extends StatelessWidget {
  const DunaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, ThemeMode currentMode, __) {
        return MaterialApp.router(
          title: 'D\'una',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: currentMode,
          routerConfig: _router,
          debugShowCheckedModeBanner: false,
          builder: (context, child) {
            return GlobalChatOverlay(
              child: child ?? const SizedBox(),
            );
          },
        );
      },
    );
  }
}
