// Renders a 3×3 block of tiles of an OpenAndroMaps map with the Elevate theme
// and writes it as PNG. Not part of the PR; used to make the comparison images.
//
//   MAP=/path/Japan_oam.osm.map THEME=/path/elevate/Elevate.xml OUT=/path/out \
//   LABEL=master flutter test test/render_test.dart
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:mapsforge_flutter_core/model.dart';
import 'package:mapsforge_flutter_core/projection.dart';
import 'package:mapsforge_flutter_core/utils.dart';
import 'package:mapsforge_flutter_mapfile/mapfile.dart';
import 'package:mapsforge_flutter_renderer/cache.dart';
import 'package:mapsforge_flutter_renderer/offline_renderer.dart';
import 'package:mapsforge_flutter_renderer/ui.dart';
import 'package:mapsforge_flutter_rendertheme/rendertheme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final env = Platform.environment;
  final places = {
    'kyushu': (32.3353, 130.7917, 9),
    'fuchu': (34.6033, 133.2192, 14),
    'fuchu15': (34.5700, 133.2350, 15),
    'fuchu16': (34.5690, 133.2360, 16),
  };

  for (final entry in places.entries) {
    testWidgets(entry.key, (tester) async {
      await tester.runAsync(() async {
        MapsforgeSettingsMgr().setDeviceScaleFactor(2);
        MapsforgeSettingsMgr().tileSize = 512;
        final theme = File(env['THEME']!);
        SymbolCacheMgr().symbolCache = FileSymbolCache();
        SymbolCacheMgr().addLoader('file:', ImageFileLoader(pathPrefix: '${theme.parent.path}/'));
        // Upstream master rejects Elevate's <hillshading cat="..."/> (a separate
        // issue); it draws nothing here, so it is removed before parsing.
        // Text is removed too: flutter test has no fonts and draws every
        // letter as a box, which hides the symbols this is about.
        final xml = (await theme.readAsString())
            .replaceAll(RegExp(r'<hillshading[^>]*/>'), '')
            .replaceAll(RegExp(r'<(caption|pathText)\b[^>]*/>'), '');
        final rendertheme = RenderThemeBuilder.createFromString(xml);
        final mapfile = await Mapfile.createFromFile(filename: env['MAP']!);
        final renderer = DatastoreRenderer(mapfile, rendertheme, useSeparateLabelLayer: false);
        final (lat, lon, zoom) = entry.value;
        final projection = PixelProjection(zoom);
        final cx = projection.longitudeToTileX(lon), cy = projection.latitudeToTileY(lat);
        final size = projection.tileSize.round();
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        for (int dy = -1; dy <= 1; dy++) {
          for (int dx = -1; dx <= 1; dx++) {
            final result = await renderer.executeJob(JobRequest(Tile(cx + dx, cy + dy, zoom, 0)));
            final TilePicture? picture = result.picture;
            if (picture == null) continue;
            final ui.Image image = picture.getImage() ?? picture.getPicture()!.toImageSync(size, size);
            canvas.drawImage(image, ui.Offset((dx + 1) * size.toDouble(), (dy + 1) * size.toDouble()), ui.Paint());
            image.dispose();
            picture.dispose();
          }
        }
        final out = await recorder.endRecording().toImage(size * 3, size * 3);
        final ByteData png = (await out.toByteData(format: ui.ImageByteFormat.png))!;
        File('${env['OUT']}/${entry.key}-${env['LABEL']}.png').writeAsBytesSync(png.buffer.asUint8List());
        renderer.dispose();
        mapfile.dispose();
      });
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
