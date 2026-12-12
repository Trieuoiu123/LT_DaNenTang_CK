import 'package:flutter/material.dart';
import '../../../../../core/dependency/injection.dart';
import '../../../../../core/services/flash_sale_service.dart';
import '../../../../../core/services/nhom_nguyen_lieu_service.dart';
import '../../../../../core/theme/app_colors.dart';

/// Bottom sheet cho phép Tiểu thương chọn nguyên liệu của sạp để đăng Flash Sale giờ chót lên Firestore.
Future<void> showCreateFlashSaleSheet(
  BuildContext context, {
  String? stallId,
  String? stallName,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _CreateFlashSaleSheet(
      stallId: stallId,
      stallName: stallName,
    ),
  );
}

class _CreateFlashSaleSheet extends StatefulWidget {
  final String? stallId;
  final String? stallName;

  const _CreateFlashSaleSheet({this.stallId, this.stallName});

  @override
  State<_CreateFlashSaleSheet> createState() => _CreateFlashSaleSheetState();
}

class _CreateFlashSaleSheetState extends State<_CreateFlashSaleSheet> {
  List<Map<String, dynamic>> _products = [];
  Map<String, dynamic>? _selectedProduct;
  int _discountPercent = 25;
  int _durationHours = 3;
  final _stockController = TextEditingController(text: '5');
  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final res = await NhomNguyenLieuService.getSellerProducts(limit: 40);
    if (!mounted) return;
    setState(() {
      _products = res.data;
      if (_products.isNotEmpty) {
        _selectedProduct = _products.first;
      }
      _isLoading = false;
    });
  }

  Future<void> _submit() async {
    final prod = _selectedProduct;
    if (prod == null || _isSubmitting) return;
    final stock = int.tryParse(_stockController.text.trim()) ?? 5;
    if (stock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Số lượng Flash Sale phải lớn hơn 0'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final service = isDependencyRegistered<FlashSaleService>()
          ? getIt<FlashSaleService>()
          : FlashSaleService();
      final price =
          (prod['gia_cuoi'] as num?)?.toDouble() ??
          (prod['gia_goc'] as num?)?.toDouble() ??
          50000;
      await service.createFlashSale(
        ingredientId: (prod['ma_nguyen_lieu'] ?? '').toString(),
        name: (prod['ten_nguyen_lieu'] ?? 'Nguyên liệu tươi').toString(),
        unit: (prod['don_vi_ban'] ?? prod['don_vi'] ?? 'Kg').toString(),
        imageUrl: (prod['hinh_anh'] ?? '').toString(),
        originalPrice: price,
        discountPercent: _discountPercent,
        remainingStock: stock,
        durationHours: _durationHours,
        stallId: widget.stallId,
        stallName: widget.stallName,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã đăng Flash Sale -$_discountPercent% cho ${prod['ten_nguyen_lieu']}!',
          ),
          backgroundColor: AppColors.primaryLight,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Không thể đăng Flash Sale: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _stockController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: _isLoading
          ? const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            )
          : _products.isEmpty
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department_outlined,
                      size: 44,
                      color: AppColors.accentOrange,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Bạn chưa có sản phẩm nào trong gian hàng để tạo Flash Sale.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Đóng'),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.local_fire_department,
                          color: AppColors.accentOrange,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Tạo Flash Sale giờ chót',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.forestInk,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<Map<String, dynamic>>(
                      initialValue: _selectedProduct,
                      decoration: const InputDecoration(
                        labelText: 'Chọn nguyên liệu của sạp',
                        border: OutlineInputBorder(),
                      ),
                      items: _products
                          .map((p) => DropdownMenuItem(
                                value: p,
                                child: Text(
                                  '${p['ten_nguyen_lieu'] ?? ''} (${p['gia_cuoi'] ?? p['gia_goc'] ?? 0}đ)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (val) => setState(() => _selectedProduct = val),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Mức giảm giá:',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [15, 25, 35, 50].map((pct) {
                        final selected = _discountPercent == pct;
                        return ChoiceChip(
                          label: Text('-$pct%'),
                          selected: selected,
                          selectedColor: AppColors.accentOrange,
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : AppColors.forestInk,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) =>
                              setState(() => _discountPercent = pct),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _stockController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Suất mở bán',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: _durationHours,
                            decoration: const InputDecoration(
                              labelText: 'Thời lượng',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(value: 1, child: Text('1 giờ')),
                              DropdownMenuItem(value: 2, child: Text('2 giờ')),
                              DropdownMenuItem(value: 3, child: Text('3 giờ')),
                              DropdownMenuItem(value: 6, child: Text('6 giờ')),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _durationHours = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submit,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.flash_on, color: Colors.white),
                        label: Text(
                          _isSubmitting ? 'Đang đăng...' : 'Đăng Flash Sale ngay',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accentOrange,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
