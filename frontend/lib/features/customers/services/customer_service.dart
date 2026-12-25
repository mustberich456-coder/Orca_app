import '../models/customer_model.dart';
import 'package:orca_frontend/shared/services/api_service.dart';

class CustomerService {
  CustomerService({required this.apiService});

  final ApiService apiService;

  Future<List<Customer>> fetchCustomers() async {
    final users = await apiService.getAdminUsers(limit: 100, offset: 0);
    return users
        .map(
          (user) => Customer(
            id: (user.id ?? user.userId ?? '').toString(),
            name: user.fullName ?? user.username ?? 'Customer',
            email: user.email,
            phone: user.phone,
          ),
        )
        .toList();
  }
}
