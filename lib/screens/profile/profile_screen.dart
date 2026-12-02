// [Chat #24: "1. the heighlighted bottom bar is missing 2. and it is not looking in squire, looks reactangle 3. need profile tab also"]
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../utils/app_colors.dart';
import '../../services/auth_service.dart';
import '../../services/api_service.dart';
import '../../models/user_role_model.dart';
import '../login_screen.dart';
import '../history/consultation_history_screen.dart';
import '../products/cart_screen.dart';
import '../orders/my_orders_screen.dart';
import '../bookings/bookings_list_screen.dart';
import '../orders/admin_orders_screen.dart';
import '../../services/booking_api.dart';
import '../about/about_us_screen.dart';
import '../panchanga/panchanga_screen.dart';
import '../../services/panchanga_notifications.dart';
import '../../utils/app_share.dart';
import '../../utils/payment_contact.dart';
import '../../widgets/google_translate_button.dart';
import '../../widgets/mandala_card.dart';

class ProfileScreen extends StatefulWidget {
  final bool showBackButton;

  const ProfileScreen({super.key, this.showBackButton = true});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserProfile? _userProfile;
  bool _isLoading = true;
  // Mode for Play Store screenshots: set true to show a clean dummy devotee name & email
  static bool usePlayStoreDummy = false;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  /// True when the role could not be loaded from the backend (server down, user not synced, ...).
  bool _roleLoadFailed = false;

  /// Unread booking-chat messages (badges on My Bookings / Bookings to handle).
  int _unreadMine = 0;
  int _unreadInbox = 0;

  /// Admin only: paid product orders not shipped yet.
  int _newOrders = 0;

  Future<void> _loadUnread() async {
    final u = await BookingApi.unreadSummary();
    if (!mounted || u == null) return;
    setState(() {
      _unreadMine = u.mine;
      _unreadInbox = u.inbox;
    });
  }

  Future<void> _loadNewOrders() async {
    final n = await BookingApi.adminNewOrdersCount();
    if (mounted && n != null) setState(() => _newOrders = n);
  }

  Future<void> _loadUserProfile() async {
    final fbUser = FirebaseAuth.instance.currentUser;
    if (fbUser != null) {
      _loadUnread();
      final profile = await ApiService.getUserRole(fbUser.uid);
      if (mounted) {
        setState(() {
          _userProfile = profile;
          _roleLoadFailed = profile == null;
          _isLoading = false;
        });
      }
      if (profile?.isAdmin == true) _loadNewOrders();
    } else {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  bool _isOpeningApply = false;

  /// Opens the "Become an Astrologer" web form in the browser with a short-lived signed link,
  /// so the user does not have to sign in again on the web.
  // Kept for when the "Become an Astrologer" menu item is shown again (commented out in build()).
  // ignore: unused_element
  Future<void> _openBecomeAstrologer() async {
    if (_isOpeningApply) return;
    setState(() => _isOpeningApply = true);

    final url = await ApiService.getAstrologerApplyUrl();
    var opened = false;
    if (url != null) {
      try {
        opened = await launchUrl(url, mode: LaunchMode.externalApplication);
      } catch (e) {
        debugPrint('Could not open astrologer form: $e');
      }
    }

    if (!mounted) return;
    setState(() => _isOpeningApply = false);
    if (!opened) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not open the application form. Please check your internet and try again.')));
    }
  }

  void _handleSignOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Sign Out', style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 18)),
        content: Text('Are you sure you want to sign out from Shrigiri Jyotishya?', style: Theme.of(context).textTheme.bodyMedium),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await AuthService().signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
      }
    }
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? iconColor,
    int badge = 0,
  }) {
    final color = iconColor ?? AppColors.primary;
    // A row inside the single "Account & Services" card (rows are separated by thin dividers)
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color.withValues(alpha: 0.10), color.withValues(alpha: 0.24)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, height: 1.2)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            if (badge > 0)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  badge > 99 ? '99+' : '$badge',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.surface, fontWeight: FontWeight.bold),
                ),
              ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  /// One white rounded card holding several menu rows, with thin dividers between them.
  Widget _menuGroup(String title, List<Widget> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.3),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.25)),
            boxShadow: [BoxShadow(color: AppColors.textPrimary.withValues(alpha: 0.07), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const Divider(height: 1, thickness: 1, indent: 72, endIndent: 14, color: AppColors.border),
                  rows[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    final fbUser = FirebaseAuth.instance.currentUser;
    final userName = usePlayStoreDummy ? 'Ananya Sharma' : (_userProfile?.name ?? fbUser?.displayName ?? 'Devotee');
    final userEmail = usePlayStoreDummy ? 'ananya.sharma@gmail.com' : (_userProfile?.email ?? fbUser?.email ?? '');
    final isAdmin = _userProfile?.isAdmin ?? false;
    final isAstrologer = _userProfile?.roleName.toLowerCase() == 'astrologer';
    final roleLabel = _roleLoadFailed ? 'Not loaded · tap to retry' : (_userProfile?.roleDisplayName ?? 'Devotee');
    final roleColor = _roleLoadFailed ? AppColors.textMuted : (isAdmin || isAstrologer ? AppColors.primary : AppColors.serviceRashiIcon);
    final roleIcon = _roleLoadFailed
        ? Icons.refresh_rounded
        : isAdmin
        ? Icons.verified_user_rounded
        : isAstrologer
        ? Icons.auto_awesome_rounded
        : Icons.spa_rounded;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background sacred image
          Positioned.fill(child: Image.asset('assets/images/navagrahBG.png', fit: BoxFit.cover)),

          SafeArea(
            child: Column(
              children: [
                // Top App Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (widget.showBackButton)
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Icon(Icons.arrow_back, color: AppColors.textPrimary, size: 20),
                          ),
                        )
                      else
                        const SizedBox(width: 36),
                      Text('Profile', style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 20)),
                      const GoogleTranslateButton(),
                    ],
                  ),
                ),

                // Main Scrollable Profile Details
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _loadUserProfile,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(16, 8, 16, widget.showBackButton ? 32 : 140),
                      children: [
                        // User Card Header
                        MandalaCard(
                          palette: CardPalette.panchanga,
                          gradientBegin: Alignment.topLeft,
                          gradientEnd: Alignment.bottomRight,
                          radius: 24,
                          mandalaSize: 210,
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                          child: SizedBox(
                            width: double.infinity,
                            child: Column(
                              children: [
                                // Avatar with a white + gold ring
                                Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(colors: [AppColors.surface, AppColors.gold]),
                                    boxShadow: [BoxShadow(color: AppColors.panchangaMandala.withValues(alpha: 0.3), blurRadius: 12)],
                                  ),
                                  child: CircleAvatar(
                                    radius: 44,
                                    backgroundColor: AppColors.surface,
                                    backgroundImage: (!usePlayStoreDummy && fbUser?.photoURL != null)
                                        ? NetworkImage(fbUser!.photoURL!)
                                        : null,
                                    child: (usePlayStoreDummy || fbUser?.photoURL == null)
                                        ? const Icon(Icons.person_rounded, size: 46, color: AppColors.primary)
                                        : null,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  userName,
                                  style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 18),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (userEmail.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    userEmail,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(fontSize: 13, color: AppColors.textPrimary.withValues(alpha: 0.75)),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                                const SizedBox(height: 10),
                                // Role Badge: Administrator / Astrologer / Devotee (tap to refresh)
                                InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: _loadUserProfile,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.surface.withValues(alpha: 0.92),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: roleColor.withValues(alpha: 0.6), width: 1),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(roleIcon, size: 14, color: roleColor),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            roleLabel,
                                            style: Theme.of(context).textTheme.bodySmall
                                                ?.copyWith(color: roleColor, fontWeight: FontWeight.bold, fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),

                        // All account & service links in one card
                        _menuGroup('Account & Services', [
                          if (isAdmin || isAstrologer)
                            _buildMenuTile(
                              icon: Icons.assignment_ind_outlined,
                              iconColor: AppColors.accent,
                              title: 'Bookings to handle',
                              subtitle: isAdmin ? 'All service bookings from devotees' : 'Service bookings assigned to you',
                              badge: _unreadInbox,
                              onTap: () async {
                                await Navigator.push(context, MaterialPageRoute(builder: (_) => const BookingsListScreen(inbox: true)));
                                _loadUnread();
                              },
                            ),
                          if (isAdmin)
                            _buildMenuTile(
                              icon: Icons.inventory_2_outlined,
                              iconColor: AppColors.serviceRashiMandala,
                              title: 'Orders to handle',
                              subtitle: 'Product orders to pack and ship, courier & tracking',
                              badge: _newOrders,
                              onTap: () async {
                                await Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminOrdersScreen()));
                                _loadNewOrders();
                              },
                            ),
                          _buildMenuTile(
                            icon: Icons.event_available_outlined,
                            iconColor: AppColors.serviceAstrologyMandala,
                            title: 'My Bookings',
                            subtitle: 'Services you booked, status and astrologer messages',
                            badge: _unreadMine,
                            onTap: () async {
                              await Navigator.push(context, MaterialPageRoute(builder: (_) => const BookingsListScreen()));
                              _loadUnread();
                            },
                          ),
                          _buildMenuTile(
                            icon: Icons.history_rounded,
                            iconColor: AppColors.serviceChandrodayaMandala,
                            title: 'Consultation History',
                            subtitle: 'View your Vedic astrology questions and replies',
                            onTap: () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const ConsultationHistoryScreen()));
                            },
                          ),
                          _buildMenuTile(
                            icon: Icons.shopping_bag_outlined,
                            iconColor: AppColors.serviceRashiMandala,
                            title: 'Shopping Cart',
                            subtitle: 'Review pooja essentials and purchase history',
                            onTap: () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen()));
                            },
                          ),
                          _buildMenuTile(
                            icon: Icons.local_shipping_outlined,
                            iconColor: AppColors.serviceNavagrahaMandala,
                            title: 'My Orders',
                            subtitle: 'Track product delivery, order status & tax invoice',
                            onTap: () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const MyOrdersScreen()));
                            },
                          ),
                          _buildMenuTile(
                            icon: Icons.phone_android_rounded,
                            iconColor: AppColors.serviceChandrodayaMandala,
                            title: 'Mobile Number',
                            subtitle: 'Used for payment receipts and UPI',
                            onTap: () => PaymentContact.editPhone(context),
                          ),
                          // "Become an Astrologer" is hidden for now. To show it again, uncomment these lines.
                          // if (_userProfile?.roleName.toLowerCase() != 'astrologer')
                          //   _buildMenuTile(
                          //     icon: Icons.auto_awesome_rounded,
                          //     iconColor: AppColors.accent,
                          //     title: 'Become an Astrologer',
                          //     subtitle: _isOpeningApply ? 'Opening secure form…' : 'Apply to consult devotees on Shrigiri Jyotishya',
                          //     onTap: _openBecomeAstrologer,
                          //   ),
                          // Panchanga reminders (Rahu Kala etc.) — same settings as the bell on the Panchanga screen
                          if (PanchangaNotifications.supported)
                            _buildMenuTile(
                              icon: Icons.notifications_active_outlined,
                              iconColor: AppColors.panchangaMandala,
                              title: 'Notifications',
                              subtitle: 'Panchanga reminders: Rahu Kala, Sri Giri Panchanga, Hora and more',
                              onTap: () => showPanchangaReminders(context),
                            ),
                          Builder(
                            builder: (tileContext) => _buildMenuTile(
                              icon: Icons.share_rounded,
                              iconColor: AppColors.serviceRashiMandala,
                              title: 'Share App',
                              subtitle: 'Invite family & friends to Shrigiri Jyotishya',
                              onTap: () => AppShare.shareApp(tileContext),
                            ),
                          ),
                          _buildMenuTile(
                            icon: Icons.info_outline_rounded,
                            iconColor: AppColors.serviceSpiritualMandala,
                            title: 'About Shrigiri Jyotishya',
                            subtitle: 'Our tradition, mission, and sacred temple services',
                            onTap: () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutUsScreen()));
                            },
                          ),
                        ]),
                        const SizedBox(height: 18),

                        // Sign Out Button
                        OutlinedButton.icon(
                          onPressed: _handleSignOut,
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          label: const Text('Sign Out'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.favorite,
                            side: const BorderSide(color: AppColors.favorite, width: 1.2),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
