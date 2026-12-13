import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dngo/core/services/chat_ai_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirestore extends Mock implements FirebaseFirestore {}

// ignore: subtype_of_sealed_class
class _MockCollectionRef extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockQuery extends Mock implements Query<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockQuerySnap extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockQueryDocSnap extends Mock
    implements QueryDocumentSnapshot<Map<String, dynamic>> {}

QuerySnapshot<Map<String, dynamic>> _buildSnap(
  List<({String id, Map<String, dynamic> data})> entries,
) {
  final snap = _MockQuerySnap();
  final docs = entries.map((e) {
    final doc = _MockQueryDocSnap();
    when(() => doc.id).thenReturn(e.id);
    when(() => doc.data()).thenReturn(e.data);
    return doc;
  }).toList();
  when(() => snap.docs).thenReturn(docs);
  return snap;
}

void main() {
  group('ChatAIService tiếng Việt & gợi ý đúng món Canh chua', () {
    test('extractMeaningfulTokens loại bỏ stop-word và giữ từ khóa món ăn', () {
      expect(
        ChatAIService.extractMeaningfulTokens('mình muốn nấu canh chua'),
        ['canh', 'chua'],
      );
      expect(
        ChatAIService.extractMeaningfulTokens('Hướng dẫn cách làm cơm tấm sườn nướng'),
        ['com', 'tam', 'suon', 'nuong'],
      );
    });

    test('trả lời đúng món Canh chua kèm công thức nấu và đúng nguyên liệu của món',
        () async {
      final firestore = _MockFirestore();
      final dishesCol = _MockCollectionRef();
      final ingsCol = _MockCollectionRef();
      final stallsCol = _MockCollectionRef();
      final dishesQuery = _MockQuery();
      final ingsQuery = _MockQuery();
      final stallsQuery = _MockQuery();

      when(() => firestore.collection('dishes')).thenReturn(dishesCol);
      when(() => firestore.collection('ingredients')).thenReturn(ingsCol);
      when(() => firestore.collection('stalls')).thenReturn(stallsCol);

      when(() => dishesCol.limit(any())).thenReturn(dishesQuery);
      when(() => ingsCol.limit(any())).thenReturn(ingsQuery);
      when(() => stallsCol.limit(any())).thenReturn(stallsQuery);

      final dishSnap = _buildSnap([
        (
          id: 'MA01',
          data: {
            'ma_mon_an': 'MA01',
            'ten_mon_an': 'Cơm tấm sườn nướng mật ong',
            'so_che': 'Sườn non rửa muối thấm khô; hành lá thái nhỏ.',
            'cach_thuc_hien': 'Bước 1: Ướp sườn 30 phút.',
            'nguyen_lieu_ids': ['NL38'],
            'nguyen_lieu': [
              {'ma_nguyen_lieu': 'NL38', 'dinh_luong': '550', 'don_vi': 'g'},
            ],
          },
        ),
        (
          id: 'MA10',
          data: {
            'ma_mon_an': 'MA10',
            'ten_mon_an': 'Canh chua cá lóc Nam Bộ',
            'khoang_thoi_gian': 30,
            'khau_phan_tieu_chuan': 4,
            'do_kho': 'Dễ',
            'so_che': 'Cá lóc cắt khoanh vừa ăn; dứa, cà chua và đậu bắp thái miếng.',
            'cach_thuc_hien':
                'Bước 1: Đun sôi nước dùng cùng nước cốt me chua.\nBước 2: Cho cá lóc vào nấu 10 phút.\nBước 3: Thêm cà chua, dứa và đậu bắp nấu thêm 3 phút.',
            'cach_dung': 'Chấm cá với nước mắm ớt nguyên chất.',
            'nguyen_lieu_ids': ['NL55', 'NL04', 'NL50'],
            'nguyen_lieu': [
              {'ma_nguyen_lieu': 'NL55', 'dinh_luong': '600', 'don_vi': 'g'},
              {'ma_nguyen_lieu': 'NL04', 'dinh_luong': '200', 'don_vi': 'g'},
              {'ma_nguyen_lieu': 'NL50', 'dinh_luong': '150', 'don_vi': 'g'},
            ],
          },
        ),
        (
          id: 'MA09',
          data: {
            'ma_mon_an': 'MA09',
            'ten_mon_an': 'Canh chua tôm nấu cà chua dứa',
            'nguyen_lieu_ids': ['NL05', 'NL04'],
          },
        ),
      ]);

      final ingSnap = _buildSnap([
        (
          id: 'NL38',
          data: {
            'ma_nguyen_lieu': 'NL38',
            'ten_nguyen_lieu': 'Sườn non heo',
            'don_vi': 'Kg',
            'gia_cuoi': 165000,
            'ma_gian_hang': 'GH01',
          },
        ),
        (
          id: 'NL55',
          data: {
            'ma_nguyen_lieu': 'NL55',
            'ten_nguyen_lieu': 'Cá lóc đồng tươi',
            'don_vi': 'Kg',
            'gia_cuoi': 95000,
            'ma_gian_hang': 'GH02',
          },
        ),
        (
          id: 'NL04',
          data: {
            'ma_nguyen_lieu': 'NL04',
            'ten_nguyen_lieu': 'Cà chua bi Đà Lạt',
            'don_vi': 'Kg',
            'gia_cuoi': 34000,
            'ma_gian_hang': 'GH03',
          },
        ),
        (
          id: 'NL50',
          data: {
            'ma_nguyen_lieu': 'NL50',
            'ten_nguyen_lieu': 'Đậu bắp tươi',
            'don_vi': 'Gói',
            'gia_cuoi': 15000,
            'ma_gian_hang': 'GH03',
          },
        ),
      ]);

      final stallSnap = _buildSnap([
        (id: 'GH02', data: {'ten_gian_hang': 'Vựa Cá Miền Tây', 'vi_tri': 'Khu B'}),
        (id: 'GH03', data: {'ten_gian_hang': 'Sạp Rau Cô Tư', 'vi_tri': 'Khu C'}),
      ]);

      when(() => dishesQuery.get()).thenAnswer((_) async => dishSnap);
      when(() => ingsQuery.get()).thenAnswer((_) async => ingSnap);
      when(() => stallsQuery.get()).thenAnswer((_) async => stallSnap);

      final service = ChatAIService(firestore: firestore);
      final res = await service.sendMessage(message: 'mình muốn nấu canh chua');

      expect(res.success, isTrue);
      expect(res.message, contains('Canh chua cá lóc Nam Bộ'));
      expect(res.message, contains('Bước 1: Đun sôi nước dùng'));
      expect(res.suggestions?.monAn, isNotEmpty);
      expect(res.suggestions!.monAn.first.tenMonAn, contains('Canh chua'));
      expect(
        res.suggestions!.nguyenLieu.map((e) => e.tenNguyenLieu),
        containsAll(['Cá lóc đồng tươi', 'Cà chua bi Đà Lạt', 'Đậu bắp tươi']),
      );
      expect(
        res.suggestions!.nguyenLieu.map((e) => e.tenNguyenLieu),
        isNot(contains('Sườn non heo')),
      );
    });
  });
}
