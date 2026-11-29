import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../utils/app_colors.dart';

class HomeHeader extends StatelessWidget {
  final String userName;
  final String? photoUrl;
  final VoidCallback onLogout;

  const HomeHeader({
    super.key,
    required this.userName,
    this.photoUrl,
    required this.onLogout,
  });

  String _getGreetingKey() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 12) {
      return "greeting_morning";
    } else if (hour >= 12 && hour < 17) {
      return "greeting_afternoon";
    } else if (hour >= 17 && hour < 22) {
      return "greeting_evening";
    } else {
      return "greeting_night";
    }
  }

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 450.0,
      floating: false,
      pinned: true,
      backgroundColor: AppColors.surface,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/homescreen.png',
              fit: BoxFit.cover,
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: Colors.white,
                                backgroundImage: photoUrl != null ? NetworkImage(photoUrl!) : null,
                                child: photoUrl == null ? const Icon(Icons.person, color: AppColors.primary) : null,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _getGreetingKey().tr(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: Colors.white70,
                                        shadows: [const Shadow(color: Colors.black45, blurRadius: 4)],
                                      ),
                                    ),
                                    Text(
                                      userName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        shadows: [const Shadow(color: Colors.black45, blurRadius: 4)],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Stack(
                              children: [
                                const Icon(Icons.notifications_none, size: 28, color: Colors.white),
                                Positioned(
                                  right: 2,
                                  top: 2,
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                )
                              ],
                            ),
                            const SizedBox(width: 16),
                            const Icon(Icons.search, size: 28, color: Colors.white),
                            const SizedBox(width: 16),
                            GestureDetector(
                              onTap: onLogout,
                              child: const Icon(Icons.logout, size: 24, color: Colors.white),
                            ),
                          ],
                        )
                      ],
                    ),
                    // App header background displays sacred temple sanctum
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
