import 'package:mapsforge_flutter_core/model.dart';
import 'package:mapsforge_flutter_core/projection.dart';
import 'package:mapsforge_flutter_rendertheme/model.dart';
import 'package:test/test.dart';

void main() {
  final projection = PixelProjection(7);

  Way wayFromPixels(List<Mappoint> points) => Way(
    0,
    const [Tag('highway', 'primary')],
    [
      points
          .map((point) => projection.pixelToLatLong(point.x, point.y))
          .toList(),
    ],
    null,
  );

  group('WayProperties small geometry', () {
    for (final width in [4.99, 5.0, 5.01]) {
      test('default filter for a $width pixel open way', () {
        final way = wayFromPixels([
          const Mappoint(1024, 1024),
          Mappoint(1024 + width, 1024),
        ]);
        final properties = WayProperties(way, projection);

        expect(
          properties.getBoundaryAbsolute().getWidth(),
          closeTo(width, 1e-8),
        );
        expect(properties.getCoordinatesAbsolute().isEmpty, width <= 5);
      });

      test('keeps a $width pixel open way when requested', () {
        final way = wayFromPixels([
          const Mappoint(1024, 1024),
          Mappoint(1024 + width, 1024),
        ]);
        final properties = WayProperties(
          way,
          projection,
          keepSmallOpenWays: true,
        );

        expect(properties.getCoordinatesAbsolute().single, hasLength(2));
      });
    }

    test('a tall narrow way is not filtered', () {
      final way = wayFromPixels([
        const Mappoint(1024, 1024),
        const Mappoint(1025, 1030),
      ]);
      expect(
        WayProperties(way, projection).getCoordinatesAbsolute(),
        hasLength(1),
      );
    });

    test('keeping open ways does not keep tiny closed areas', () {
      final way = wayFromPixels([
        const Mappoint(1024, 1024),
        const Mappoint(1028, 1024),
        const Mappoint(1028, 1028),
        const Mappoint(1024, 1024),
      ]);
      for (final keep in [false, true]) {
        final properties = WayProperties(
          way,
          projection,
          keepSmallOpenWays: keep,
        );
        expect(properties.isClosedWay, isTrue);
        expect(properties.getCoordinatesAbsolute(), isEmpty);
      }
    });
  });

  group('WayProperties simplification', () {
    final points = List.generate(
      9,
      (i) => Mappoint(1024 + i * 4.0, 1024 + (i.isOdd ? 3.0 : 0)),
    );

    test('default tolerance is 5 pixels and preserves endpoints', () {
      final way = wayFromPixels(points);
      final properties = WayProperties(way, projection);
      final coordinates = properties.getCoordinatesAbsolute().single;

      expect(properties.simplificationTolerance, 5);
      expect(coordinates, hasLength(2));
      expect(
        coordinates.first,
        projection.latLonToPixel(way.latLongs.first.first),
      );
      expect(
        coordinates.last,
        projection.latLonToPixel(way.latLongs.first.last),
      );
    });

    test('1 pixel tolerance preserves visible bends', () {
      final way = wayFromPixels(points);
      final coordinates = WayProperties(
        way,
        projection,
        simplificationTolerance: 1,
      ).getCoordinatesAbsolute().single;

      expect(coordinates.length, greaterThan(2));
      expect(
        coordinates.first,
        projection.latLonToPixel(way.latLongs.first.first),
      );
      expect(
        coordinates.last,
        projection.latLonToPixel(way.latLongs.first.last),
      );
    });

    test('zero tolerance leaves every coordinate unchanged', () {
      final way = wayFromPixels(points);
      final coordinates = WayProperties(
        way,
        projection,
        simplificationTolerance: 0,
      ).getCoordinatesAbsolute().single;
      expect(
        coordinates,
        way.latLongs.first.map(projection.latLonToPixel).toList(),
      );
    });
  });

  group('WayProperties simplification tolerance', () {
    // A line 200 px long whose points step 2 px up and down: the shape of
    // a dense contour.
    List<Mappoint> zigzag() => [
      for (var i = 0; i <= 40; i++)
        Mappoint(1024 + i * 5.0, 1024 + (i.isEven ? 0.0 : 2.0)),
    ];

    test('5 px flattens a 2 px zigzag, 1 px keeps it', () {
      final way = wayFromPixels(zigzag());
      final at5 = WayProperties(
        way,
        projection,
        simplificationTolerance: 5,
      ).getCoordinatesAbsolute().single;
      final at1 = WayProperties(
        way,
        projection,
        simplificationTolerance: 1,
      ).getCoordinatesAbsolute().single;
      expect(at5.length, lessThan(5));
      expect(at1.length, 41);
    });
  });
}
