import 'package:equatable/equatable.dart';

class PendingAccountEntity extends Equatable {
  final String uid;
  final String username;
  final String fullName;
  final String role;
  final String phone;
  final String? stallName;
  final String? marketId;
  final DateTime? createdAt;

  const PendingAccountEntity({
    required this.uid,
    required this.username,
    required this.fullName,
    required this.role,
    required this.phone,
    this.stallName,
    this.marketId,
    this.createdAt,
  });

  String get roleLabel {
    switch (role) {
      case 'nguoi_ban':
        return 'Người bán';
      case 'shipper':
        return 'Shipper';
      default:
        return role;
    }
  }

  String get marketName {
    switch (marketId) {
      case 'DN01':
        return 'Chợ Hàn';
      case 'DN02':
        return 'Chợ Bắc Mỹ An';
      case 'C01':
      default:
        return marketId == null || marketId!.isEmpty ? 'Chợ Bến Thành' : 'Chợ Bến Thành ($marketId)';
    }
  }

  @override
  List<Object?> get props => [
        uid,
        username,
        fullName,
        role,
        phone,
        stallName,
        marketId,
        createdAt,
      ];
}
