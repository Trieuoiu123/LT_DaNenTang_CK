/// Hợp đồng UseCase chuẩn trong tầng Domain (thuần Dart).
abstract interface class UseCase<T, Params> {
  Future<T> call(Params params);
}

/// Tham số rỗng cho các UseCase không cần đầu vào.
class NoParams {
  const NoParams();
}
