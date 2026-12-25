/// ORCA Financing - Dashboard Models
library orca_frontend.features.dashboard.models.dashboard_stats;

class DashboardStats {
  final int totalUsers;
  final int totalDevices;
  final int totalLoans;
  final double outstanding;
  final double confirmedPayments;

  DashboardStats({
    required this.totalUsers,
    required this.totalDevices,
    required this.totalLoans,
    required this.outstanding,
    required this.confirmedPayments,
  });

  factory DashboardStats.fromSummary(Map<String, dynamic> map) {
    return DashboardStats(
      totalUsers: (map['users'] ?? 0) as int,
      totalDevices: (map['devices'] ?? 0) as int,
      totalLoans: (map['loans'] ?? 0) as int,
      outstanding: (map['outstanding'] ?? 0) as double,
      confirmedPayments: (map['confirmed_payments'] ?? 0) as double,
    );
  }
}
