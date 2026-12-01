import 'package:mapsforge_flutter_renderer/src/util/datastore_reader_impl.dart';
import 'package:test/test.dart';

void main() {
  test('ways from the datastore are simplified at 1 px', () {
    expect(DatastoreReaderImpl.lineSimplificationTolerance, 1);
  });
}
