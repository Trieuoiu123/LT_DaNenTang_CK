import 'package:dngo/core/config/app_config.dart';
import 'package:dngo/core/models/mon_an_detail_model.dart';
import 'package:dngo/core/models/mon_an_model.dart';
import 'package:dngo/core/models/nguyen_lieu_model.dart';
import 'package:dngo/core/utils/catalog_image_resolver.dart';
import 'package:dngo/core/widgets/dngo_image.dart';
import 'package:dngo/core/widgets/ingredient_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CatalogImageResolver & Model Image Parsing', () {
    test('giữ nguyên đường dẫn assets/ và URL http(s)://', () {
      expect(
        CatalogImageResolver.resolveImagePath(
          'assets/img/catalog/grocery-ba-bo.jpg',
        ),
        'assets/img/catalog/grocery-ba-bo.jpg',
      );
      expect(
        CatalogImageResolver.resolveImagePath(
          'assets/img/catalog/bong-cai-xanh-sup-lo.jpg',
        ),
        'assets/img/catalog/bong-cai-xanh-sup-lo.jpg',
      );
      expect(
        CatalogImageResolver.resolveImagePath('null'),
        '',
      );
      expect(
        CatalogImageResolver.resolveImagePath('https://example.com/a.png'),
        'https://example.com/a.png',
      );
      expect(
        CatalogImageResolver.resolveImagePath(
          'data:image/png;base64,iVBORw0KGgo=',
        ),
        'data:image/png;base64,iVBORw0KGgo=',
      );
      expect(
        CatalogImageResolver.resolveImagePath('/uploads/fish.png'),
        '${AppConfig.imageBaseUrl}/uploads/fish.png',
      );
    });

    test('fallback đúng ảnh asset theo categoryId hoặc món ăn khi rỗng', () {
      expect(
        CatalogImageResolver.resolveImagePath('', categoryId: 'CAT03'),
        'assets/img/ingredient_category_thuy_san-42d575.png',
      );
      expect(
        CatalogImageResolver.resolveImagePath(null, isDish: true),
        'assets/img/order_dish_image.png',
      );
    });

    test('MonAnModel, MonAnDetailModel và NguyenLieuModel giữ nguyên path assets/',
        () {
      final dish = MonAnModel.fromJson({
        'ma_mon_an': 'MA25',
        'ten_mon_an': 'Gà luộc lá chanh',
        'hinh_anh': 'assets/img/catalog/recipe-ga-hap-hanh.jpg',
      });
      expect(dish.hinhAnh, 'assets/img/catalog/recipe-ga-hap-hanh.jpg');

      final detail = MonAnDetailModel.fromJson({
        'ma_mon_an': 'MA25',
        'ten_mon_an': 'Gà luộc lá chanh',
        'hinh_anh': 'assets/img/catalog/recipe-ga-hap-hanh.jpg',
      });
      expect(detail.hinhAnh, 'assets/img/catalog/recipe-ga-hap-hanh.jpg');

      final ing = NguyenLieuModel.fromJson({
        'ma_nguyen_lieu': 'NL01',
        'ten_nguyen_lieu': 'Thịt bò',
        'ma_nhom_nguyen_lieu': 'CAT01',
        'ten_nhom_nguyen_lieu': 'Thịt',
        'so_gian_hang': 1,
        'hinh_anh': 'assets/img/catalog/grocery-ba-bo.jpg',
      });
      expect(ing.hinhAnh, 'assets/img/catalog/grocery-ba-bo.jpg');
    });
  });

  testWidgets('DngoImage render Image.asset cho đường dẫn local và fallback khi rỗng',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              DngoImage(
                imagePath: 'assets/img/catalog/recipe-ga-hap-hanh.jpg',
                width: 100,
                height: 80,
              ),
              DngoImage(
                imagePath: '',
                width: 100,
                height: 80,
                fallbackAsset: 'assets/img/order_dish_image.png',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(Image), findsNWidgets(2));
  });

  testWidgets('IngredientCard render đúng AssetImage cho ảnh catalog local',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: IngredientCard(
            name: 'Bông cải xanh Súp lơ',
            price: '45.000đ',
            imagePath: 'assets/img/catalog/bong-cai-xanh-sup-lo.jpg',
            shopName: 'Rau củ quả',
          ),
        ),
      ),
    );

    final imageFinder = find.byType(Image);
    expect(imageFinder, findsOneWidget);
    final imageWidget = tester.widget<Image>(imageFinder);
    expect(
      imageWidget.image,
      const AssetImage('assets/img/catalog/bong-cai-xanh-sup-lo.jpg'),
    );
    expect(
      imageWidget.image,
      isNot(const AssetImage('assets/img/ingredient_product_1.png')),
    );
  });
}
