import '../../../foundation/failure.dart';
import '../../../foundation/result.dart';
import '../../domain/repositories/photo_picker_repository.dart';
import '../datasources/photo_picker_data_source.dart';

class PhotoPickerRepositoryImpl implements PhotoPickerRepository {
  const PhotoPickerRepositoryImpl(this._picker);

  final PhotoPickerDataSource _picker;

  @override
  Future<Result<PickedPhoto?>> pickPhoto() async {
    try {
      final picked = await _picker.pickImage();
      if (picked == null) return const Ok(null);
      return Ok(
        PickedPhoto(filename: picked.name, location: picked.uri),
      );
    } catch (error) {
      return Err(StorageFailure('Could not open the picker ($error).'));
    }
  }
}
