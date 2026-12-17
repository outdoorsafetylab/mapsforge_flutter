// Renders the labels of a 5×5 tile block of an OpenAndroMaps map with the
// Elevate theme, as the separate label layer draws them, over the faded tiles,
// and counts how many pairs of painted labels overlap. Not part of the PR.
//
//   MAP=/path/Japan_oam.osm.map THEME=/path/elevate/Elevate.xml OUT=/path/out \
//   LABEL=master flutter test test/render_test.dart
//
// flutter test has no fonts and draws every letter as a box, so a caption shows
// as a row of boxes where it is painted.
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
import 'package:mapsforge_flutter_rendertheme/model.dart';
import 'package:mapsforge_flutter_rendertheme/renderinstruction.dart';
import 'package:mapsforge_flutter_rendertheme/rendertheme.dart';
import 'package:mapsforge_flutter_rendertheme/src/renderinstruction/base_src_mixin.dart';

/// Where the painters put a label (independent of the collision box under test): node labels at the node + dy,
/// way captions at the way's label position (else its bounding-box centre) + dy, way symbols and icons there
/// without dy. Null for labels that follow the way.
MapRectangle? paintedBox(RenderInfo info, PixelProjection projection) {
  final instruction = info.renderInstruction;
  final double dy = instruction is BaseSrcMixin ? (instruction as BaseSrcMixin).dy : 0;
  final box = instruction.getBoundary(info);
  if (info is RenderInfoNode) {
    final a = info.nodeProperties.getCoordinatesAbsolute();
    return box.shift(Mappoint(a.x, a.y + dy));
  }
  if (info is RenderInfoWay) {
    final way = info.wayProperties.way;
    final c = way.labelPosition != null ? projection.latLonToPixel(way.labelPosition!) : info.wayProperties.getBoundaryAbsolute().getCenter();
    if (instruction is RenderinstructionCaption) return box.shift(Mappoint(c.x, c.y + dy));
    if (instruction is RenderinstructionSymbol || instruction is RenderinstructionIcon) return box.shift(c);
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final env = Platform.environment;
  final places = {
    'tokyo-z13': (35.6800, 139.7600, 13),
    'osaka-z14': (34.7000, 135.5000, 14),
    'kyoto-z15': (35.0050, 135.7650, 15),
  };

  for (final entry in places.entries) {
    testWidgets(entry.key, (tester) async {
      await tester.runAsync(() async {
        MapsforgeSettingsMgr().setDeviceScaleFactor(2);
        MapsforgeSettingsMgr().tileSize = 512;
        final theme = File(env['THEME']!);
        SymbolCacheMgr().symbolCache = FileSymbolCache();
        SymbolCacheMgr().addLoader('file:', ImageFileLoader(pathPrefix: '${theme.parent.path}/'));
        final rendertheme = RenderThemeBuilder.createFromString(await theme.readAsString());
        final mapfile = await Mapfile.createFromFile(filename: env['MAP']!);
        final renderer = DatastoreRenderer(mapfile, rendertheme, useSeparateLabelLayer: true);
        final (lat, lon, zoom) = entry.value;
        final projection = PixelProjection(zoom);
        final cx = projection.longitudeToTileX(lon), cy = projection.latitudeToTileY(lat);
        final size = projection.tileSize.round();
        const n = 5, h = 2;
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        for (int dy = -h; dy <= h; dy++) {
          for (int dx = -h; dx <= h; dx++) {
            final result = await renderer.executeJob(JobRequest(Tile(cx + dx, cy + dy, zoom, 0)));
            final TilePicture? picture = result.picture;
            if (picture == null) continue;
            final ui.Image image = picture.getImage() ?? picture.getPicture()!.toImageSync(size, size);
            canvas.drawImage(image, ui.Offset((dx + h) * size.toDouble(), (dy + h) * size.toDouble()), ui.Paint());
            image.dispose();
            picture.dispose();
          }
        }
        // fade the map so the labels stand out
        canvas.drawRect(ui.Rect.fromLTWH(0, 0, n * size.toDouble(), n * size.toDouble()), ui.Paint()..color = const ui.Color(0xB0FFFFFF));
        final labels = await renderer.retrieveLabels(JobRequest(Tile(cx - h, cy - h, zoom, 0), Tile(cx + h, cy + h, zoom, 0)));
        final infos = labels.renderInfo!.renderInfos;
        final origin = Tile(cx - h, cy - h, zoom, 0).getLeftUpper();
        final reference = Mappoint(origin.x, origin.y);
        final uiCanvas = UiCanvas(canvas, ui.Size(n * size.toDouble(), n * size.toDouble()));
        final context = UiRenderContext(canvas: uiCanvas, reference: reference, projection: projection, rotationRadian: 0);
        for (final info in infos) {
          info.render(context);
        }
        final boxes = [
          for (final info in infos)
            if (info.renderInstruction.display != MapDisplay.ALWAYS) paintedBox(info, projection),
        ].whereType<MapRectangle>().toList();
        int overlaps = 0;
        for (int i = 0; i < boxes.length; i++) {
          for (int j = i + 1; j < boxes.length; j++) {
            if (boxes[i].intersects(boxes[j])) overlaps++;
          }
        }
        // ignore: avoid_print
        print('${env['LABEL']} ${entry.key}: ${infos.length} labels, ${boxes.length} placed at a point, $overlaps overlapping pairs');
        final out = await recorder.endRecording().toImage(size * n, size * n);
        final ByteData png = (await out.toByteData(format: ui.ImageByteFormat.png))!;
        File('${env['OUT']}/${entry.key}-${env['LABEL']}.png').writeAsBytesSync(png.buffer.asUint8List());
        renderer.dispose();
        mapfile.dispose();
      });
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
