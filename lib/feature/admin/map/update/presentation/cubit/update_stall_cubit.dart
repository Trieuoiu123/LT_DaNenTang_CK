import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../../core/dependency/injection.dart';
import '../../../../../../core/models/market_map_model.dart';
import '../../../../../../core/services/market_manager_service.dart';
import 'update_stall_state.dart';

class UpdateStallCubit extends Cubit<UpdateStallState> {
  final MarketManagerService _marketManagerService;

  UpdateStallCubit({
    MapStoreInfo? store,
    MarketManagerService? marketManagerService,
  })  : _marketManagerService = marketManagerService ??
            (isDependencyRegistered<MarketManagerService>()
                ? getIt<MarketManagerService>()
                : MarketManagerService()),
        super(store != null
            ? UpdateStallState.fromStore(store)
            : UpdateStallState.newStall());

  void updateName(String name) {
    emit(state.copyWith(name: name));
  }

  void updateViTri(String? viTri) {
    emit(state.copyWith(viTri: viTri));
  }

  void updateGridPosition(int? row, int? col) {
    emit(state.copyWith(gridRow: row, gridCol: col));
  }

  Future<bool> saveStall() async {
    if (!state.isValid) {
      emit(state.copyWith(errorMessage: 'Vui lòng điền đầy đủ thông tin'));
      return false;
    }

    emit(state.copyWith(isLoading: true));

    try {
      final stallId = state.store?.maGianHang;
      if (stallId != null &&
          stallId.isNotEmpty &&
          state.gridRow != null &&
          state.gridCol != null) {
        final ok = await _marketManagerService.updateStorePosition(
          maGianHang: stallId,
          gridRow: state.gridRow!,
          gridCol: state.gridCol!,
          gridFloor: state.store?.gridFloor ?? 1,
        );
        if (!ok) {
          throw Exception('Server từ chối cập nhật vị trí gian hàng');
        }
      }

      emit(state.copyWith(isLoading: false));
      return true;
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Không thể lưu gian hàng: $e',
      ));
      return false;
    }
  }
}
