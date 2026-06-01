import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/ratings_provider.dart';
import '../providers/wishlist_provider.dart';
import 'home_screen.dart';
import 'favorites_screen.dart';
import 'wishlist_screen.dart';
import 'ratings_screen.dart';
import 'login_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  static const _screens = [
    HomeScreen(),
    FavoritesScreen(),
    WishlistScreen(),
    RatingsScreen(),
  ];

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da conta'),
        content: const Text('Deseja encerrar sua sessão?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Sair'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      context.read<FavoritesProvider>().clear();
      context.read<WishlistProvider>().clear();
      context.read<RatingsProvider>().clear();
      context.read<AuthProvider>().logout();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final favorites = context.watch<FavoritesProvider>();
    final wishlist = context.watch<WishlistProvider>();
    final ratings = context.watch<RatingsProvider>();
    final initial = auth.currentUser?.name.isNotEmpty == true
        ? auth.currentUser!.name[0].toUpperCase()
        : '?';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLogout();
      },
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            if (index == 4) {
              _confirmLogout();
              return;
            }
            setState(() => _currentIndex = index);
          },
          indicatorColor: const Color(0xFF00A290).withValues(alpha: 0.15),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.kitchen_outlined),
              selectedIcon: Icon(Icons.kitchen_rounded),
              label: 'Geladeira',
            ),
            NavigationDestination(
              icon: _badge(
                count: favorites.favorites.length,
                child: const Icon(Icons.favorite_border_rounded),
              ),
              selectedIcon: const Icon(Icons.favorite_rounded),
              label: 'Salvos',
            ),
            NavigationDestination(
              icon: _badge(
                count: wishlist.wishlist.length,
                child: const Icon(Icons.bookmark_border_rounded),
              ),
              selectedIcon: const Icon(Icons.bookmark_rounded),
              label: 'Próximos',
            ),
            NavigationDestination(
              icon: _badge(
                count: ratings.ratings.length,
                child: const Icon(Icons.star_border_rounded),
              ),
              selectedIcon: const Icon(Icons.star_rounded),
              label: 'Avaliações',
            ),
            NavigationDestination(
              icon: CircleAvatar(
                radius: 14,
                backgroundColor: const Color(0xFF00A290).withValues(alpha: 0.15),
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00A290),
                  ),
                ),
              ),
              label: auth.currentUser?.name.split(' ').first ?? 'Perfil',
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge({required int count, required Widget child}) {
    if (count == 0) return child;
    return Badge(
      label: Text('$count'),
      isLabelVisible: count > 0,
      child: child,
    );
  }
}
