import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/price_formatter.dart';

/// Dialog hiển thị mã VietQR động đúng số tiền và nội dung chuyển khoản `DNGO <MaDon>`.
Future<void> showVietQrPaymentDialog(
  BuildContext context, {
  required String orderId,
  required double amount,
  required String qrUrl,
  required String transferContent,
  required String bankLabel,
  required String accountNumber,
  required String accountName,
  required VoidCallback onConfirmTransferred,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogCtx) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.qr_code_2_rounded, color: AppColors.primaryLight),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Quét mã VietQR để thanh toán',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.forestInk,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.mintBorder),
                ),
                child: Image.network(
                  qrUrl,
                  width: 220,
                  height: 220,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const SizedBox(
                      width: 220,
                      height: 220,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  },
                  errorBuilder: (_, __, ___) => const SizedBox(
                    width: 220,
                    height: 160,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.qr_code_2,
                            size: 64,
                            color: AppColors.primaryLight,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Không tải được ảnh VietQR.\nVui lòng chuyển khoản thủ công theo STK bên dưới.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                PriceFormatter.formatPrice(amount),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.accentOrange,
                ),
              ),
              const SizedBox(height: 10),
              _copyRow(dialogCtx, 'Ngân hàng', bankLabel, canCopy: false),
              _copyRow(dialogCtx, 'Số tài khoản', accountNumber),
              _copyRow(dialogCtx, 'Chủ tài khoản', accountName, canCopy: false),
              _copyRow(dialogCtx, 'Nội dung CK', transferContent),
              const SizedBox(height: 8),
              const Text(
                'Sau khi chuyển khoản thành công, bấm "Tôi đã chuyển khoản" để sạp và quản lý xác nhận đơn ngay.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Để sau'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              onConfirmTransferred();
            },
            icon: const Icon(Icons.check_circle, size: 18, color: Colors.white),
            label: const Text(
              'Tôi đã chuyển khoản',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      );
    },
  );
}

Widget _copyRow(
  BuildContext context,
  String label,
  String value, {
  bool canCopy = true,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Text(
          '$label:',
          style: const TextStyle(fontSize: 12.5, color: Colors.black54),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.forestInk,
            ),
          ),
        ),
        if (canCopy)
          InkWell(
            onTap: () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Đã sao chép $label: $value'),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            child: const Padding(
              padding: EdgeInsets.only(left: 6),
              child: Icon(Icons.copy, size: 15, color: AppColors.primaryLight),
            ),
          ),
      ],
    ),
  );
}
