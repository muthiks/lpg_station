// lib/config/role_config.dart
class RoleConfig {
  static const String superAdmin = 'SuperAdmin'; // everything Admin can do, and more
  static const String admin = 'Admin';
  static const String driver = 'Driver';
  static const String user = 'User'; // station manager
  //static const String manager = 'Manager';

  /// Maps whatever the server sends ("SuperAdmin", "super admin", "Super_Admin",
  /// "ADMIN", "driver" ...) to one of the constants above. Comparison ignores
  /// case, spaces, '_' and '-'. Unknown roles come back unchanged.
  static String normalize(String? role) {
    final r = (role ?? '').toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');
    switch (r) {
      case 'superadmin':
      case 'super':
        return superAdmin;
      case 'admin':
        return admin;
      case 'driver':
        return driver;
      case 'user':
        return user;
      default:
        return role ?? '';
    }
  }

  static bool isSuperAdmin(String? role) => normalize(role) == superAdmin;

  /// Admin rights: Admin or SuperAdmin.
  static bool isAdmin(String? role) {
    final r = normalize(role);
    return r == admin || r == superAdmin;
  }

  static bool isDriver(String? role) => normalize(role) == driver;
  static bool isUser(String? role) => normalize(role) == user;

  /// Label for the role badge ("Super Admin", "Admin", ...).
  static String label(String? role) {
    final r = normalize(role);
    if (r == superAdmin) return 'Super Admin';
    return r.isEmpty ? 'User' : r;
  }

  // Page numbers (index into MainLayout's screen list).
  static const int deliveriesPage = 0;
  static const int stockPage = 1;
  static const int returnsPage = 2;
  static const int salesPage = 3;
  static const int reportsPage = 4;
  static const int profilePage = 5;
  static const int homePage = 6;

  // Define which pages each role can access
  static Map<String, List<int>> rolePages = {
    superAdmin: [0, 1, 2, 3, 4, 5, 6], // All pages
    admin: [0, 1, 2, 3, 4, 5, 6], // All pages
    driver: [0, 2, 5],
    user: [0, 1, 2, 3, 4, 5, 6],
    //manager: [0, 1, 2, 3, 4, 5], // Only home and delivery
  };

  // Define default page for each role after login
  static Map<String, int> roleDefaultPage = {
    superAdmin: homePage,
    admin: homePage,
    driver: deliveriesPage,
    user: homePage,
    // manager: 3, // Delivery
  };

  // Get accessible page indices for a role
  static List<int> getAccessiblePages(String? role) {
    return rolePages[normalize(role)] ?? [5]; // Default to just home if role not found
  }

  // Get default page for a role
  static int getDefaultPage(String? role) {
    return roleDefaultPage[normalize(role)] ?? 4; // Default to home
  }

  // Check if user has access to a specific page
  static bool hasAccessToPage(String? role, int pageIndex) {
    return rolePages[normalize(role)]?.contains(pageIndex) ?? false;
  }
}
