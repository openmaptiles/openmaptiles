-- Store test results

DROP TABLE IF EXISTS omt_test_failures;
CREATE TABLE omt_test_failures(
  test_id integer,
  test_type varchar(6),
  error_message text
);

-- Checks to ensure that test data was imported correctly
DO $$

DECLARE
  cnt integer;

BEGIN

  -- Test 100
  SELECT COUNT(*) INTO cnt FROM osm_park_polygon;
  IF cnt <> 3 THEN
    INSERT INTO omt_test_failures VALUES(100, 'import', 'osm_park_polygon expected 3, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_park_polygon_gen_z5;
  IF cnt <> 3 THEN
    INSERT INTO omt_test_failures VALUES(100, 'import', 'osm_park_polygon_gen_z5 expected 3, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_park_polygon_gen_z5 WHERE leisure='nature_reserve';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(100, 'import', 'osm_park_polygon_gen_z5 nature_reserve expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_park_polygon_gen_z5 WHERE boundary='protected_area';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(100, 'import', 'osm_park_polygon_gen_z5 protected_area expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_park_polygon_gen_z5 WHERE boundary='national_park';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(100, 'import', 'osm_park_polygon_gen_z5 national_park expected 1, got ' || cnt);
  END IF;

  -- Test 200
  SELECT COUNT(*) INTO cnt FROM osm_aerodrome_label_point;
  IF cnt <> 3 THEN
    INSERT INTO omt_test_failures VALUES(200, 'import', 'osm_aerodrome_label expected 3, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_aerodrome_label_point WHERE ele='123';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(200, 'import', 'osm_aerodrome_label ele=123 expected 1, got ' || cnt);
  END IF;

  -- Test 300
  SELECT COUNT(*) INTO cnt FROM osm_landcover_polygon WHERE mapping_key='natural' AND subclass='wood';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(300, 'import', 'osm_landcover_polygon natural=wood expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_landcover_polygon WHERE mapping_key='leisure' AND subclass='dog_park';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(300, 'import', 'osm_landcover_polygon leisure=dog_park expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt
  FROM layer_landcover(ST_MakeEnvelope(-20037508, -20037508, 20037508, 20037508, 3857), 14)
  WHERE class='grass' AND subclass='dog_park';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(300, 'import', 'layer_landcover grass/dog_park expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_landcover_polygon WHERE mapping_key='leisure' AND subclass='playground';
  IF cnt <> 0 THEN
    INSERT INTO omt_test_failures VALUES(300, 'import', 'osm_landcover_polygon leisure=playground expected 0, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_landuse_polygon WHERE leisure='playground';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(300, 'import', 'osm_landuse_polygon leisure=playground expected 1, got ' || cnt);
  END IF;

  -- Test 800
  SELECT COUNT(*) INTO cnt FROM osm_landuse_polygon WHERE amenity='prison';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(800, 'import', 'osm_landuse_polygon amenity=prison expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_landuse_polygon WHERE landuse='landfill';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(800, 'import', 'osm_landuse_polygon landuse=landfill expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt
    FROM layer_landuse(ST_Transform(ST_MakeEnvelope(-79.3, 32.9, -78.9, 33.2, 4326), 3857), 14)
    WHERE class IN ('prison', 'landfill');
  IF cnt <> 2 THEN
    INSERT INTO omt_test_failures VALUES(800, 'import', 'layer_landuse z14 prison and landfill expected 2, got ' || cnt);
  END IF;

  -- Test 400
  SELECT COUNT(DISTINCT relation_id) INTO cnt FROM osm_border_linestring WHERE admin_level=8;
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(400, 'import', 'osm_border_linestring city count expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(DISTINCT relation_id) INTO cnt FROM osm_border_linestring WHERE admin_level=2;
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(400, 'import', 'osm_border_linestring country count expected 1, got ' || cnt);
  END IF;

  -- Test 500

  -- Verify that road classifications show up at the right zoom level
  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z4 WHERE osm_national_network(network);
  IF cnt < 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring z4 national network count expected >=1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z4 WHERE NOT osm_national_network(network);
  IF cnt <> 0 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring z4 not national network count expected 0, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z5 WHERE highway='motorway';
  IF cnt < 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring z5 motorway count expected >=1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z5 WHERE highway='trunk' AND osm_national_network(network);
  IF cnt < 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring z5 trunk and national network count expected >=1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z6 WHERE highway='primary';
  IF cnt <> 0 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring z6 primary count expected 0, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z7 WHERE highway='primary';
  IF cnt < 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring z7 primary count expected >=1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z8 WHERE highway='secondary';
  IF cnt <> 0 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring z8 secondary count expected 0, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z9 WHERE highway='secondary';
  IF cnt < 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring z9 secondary count expected >=1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z10 WHERE highway='tertiary';
  IF cnt <> 0 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring z10 tertiary count expected 0, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z11 WHERE highway='tertiary';
  IF cnt < 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring z11 tertiary count expected >=1, got ' || cnt);
  END IF;

  -- service values kept in the transportation layer (#1774)
  SELECT COUNT(*) INTO cnt
    FROM unnest(ARRAY['driveway', 'alley', 'parking_aisle', 'drive-through', 'emergency_access', 'slipway']) AS t(service)
    WHERE service_value(t.service) IS DISTINCT FROM t.service;
  IF cnt <> 0 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'service_value() dropped ' || cnt || ' supported service values');
  END IF;

  IF service_value('unknown_value') IS NOT NULL THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'service_value() expected NULL for unsupported service values');
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z11 WHERE highway IN ('service', 'track');
  IF cnt <> 0 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring z11 minor road count expected 0, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z9
    WHERE is_bridge = TRUE
      AND toll = TRUE
      AND layer = 1
      AND bicycle = 'no'
      AND foot = 'no'
      AND horse = 'no';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring z9 import tags expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z9
    WHERE highway = 'trunk'
      AND expressway = TRUE;
  IF cnt < 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring z9 import expressway expected >=1, got ' || cnt);
  END IF;

  -- Same-named road split into 3 parts, because the middle segment is tagged toll=yes
  SELECT COUNT(*) INTO cnt FROM osm_transportation_name_linestring WHERE tags->'name' = 'OpenMapTiles Secondary 3';
  IF cnt <> 2 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_linestring split road count expected 2, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_name_linestring
    WHERE tags->'name' = 'OpenMapTiles Path z13'
      AND route_rank = 2;
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_name_linestring z13 route_rank expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_transportation_name_linestring
    WHERE tags->'name' = 'OpenMapTiles Track z12'
      AND route_rank = 1;
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'osm_transportation_name_linestring z12 route_rank expected 1, got ' || cnt);
  END IF;

  -- Duplicate route concurrencies collapsed
  SELECT COUNT(*) INTO cnt FROM transportation_route_member_coalesced
    WHERE network='US:I' AND ref='95';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'import', 'transportation_route_member_coalesced 1 route membership expected, got ' || cnt);
  END IF;

  -- Test 600

  -- verify that atms are imported with correct name which can come from tags like operator or network
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'atm'
      AND tags->'name' = 'OpenMapTiles ATM';
  IF cnt <> 3 THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'osm_poi_point atm with name "OpenMapTiles ATM" expected 3, got ' || cnt);
  END IF;

  -- verify that parcel lockers are imported with correct name which can come from tags like brand or operator and can contain ref
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'parcel_locker'
      AND tags->'name' like 'OpenMapTiles Parcel Locker%';
  IF cnt <> 3 THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'osm_poi_point parcel_locker with name like "OpenMapTiles Parcel Locker%" expected 3, got ' || cnt);
  END IF;
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'parcel_locker'
      AND tags->'name' like 'OpenMapTiles Parcel Locker PL00%';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'osm_poi_point parcel_locker with name like "OpenMapTiles Parcel Locker PL00%" expected 1, got ' || cnt);
  END IF;
  
  -- verify that charging stations are imported with correct name which can come from tags like brand or operator and can contain ref
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'charging_station'
      AND tags->'name' = 'OpenMapTiles Charging Station';
  IF cnt <> 2 THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'osm_poi_point charging_station with name "OpenMapTiles Charging Station" expected 2, got ' || cnt);
  END IF;
  SELECT COUNT(*) INTO cnt FROM osm_poi_polygon
    WHERE subclass = 'charging_station'
      AND tags->'name' = 'OpenMapTiles Charging Station Brand';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'osm_poi_polygon charging_station with name "OpenMapTiles Charging Station Brand" expected 1, got ' || cnt);
  END IF;

  -- verify that farm shops are imported and classified as shops
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'farm'
      AND mapping_key = 'shop'
      AND tags->'name' = 'OpenMapTiles Farm Shop';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'osm_poi_point farm shop expected 1, got ' || cnt);
  END IF;
  IF poi_class('farm', 'shop') <> 'shop' THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'poi_class expected shop for shop=farm');
  END IF;

  -- verify that tea shops are imported and classified as shops
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'tea'
      AND mapping_key = 'shop'
      AND tags->'name' = 'OpenMapTiles Tea Shop';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'osm_poi_point tea shop expected 1, got ' || cnt);
  END IF;
  IF poi_class('tea', 'shop') <> 'shop' THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'poi_class expected shop for shop=tea');
  END IF;

  -- verify that boat and seafood shops are imported and classified as shops (#1800)
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE mapping_key = 'shop'
      AND (subclass, tags->'name') IN (('boat', 'OpenMapTiles Boat Shop'),
                                       ('seafood', 'OpenMapTiles Seafood Shop'));
  IF cnt <> 2 THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'osm_poi_point boat and seafood shops expected 2, got ' || cnt);
  END IF;
  IF poi_class('boat', 'shop') <> 'shop' THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'poi_class expected shop for shop=boat');
  END IF;
  IF poi_class('seafood', 'shop') <> 'shop' THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'poi_class expected shop for shop=seafood');
  END IF;

  -- verify that every zoo=* value is classified as zoo
  IF poi_class('enclosure', 'zoo') <> 'zoo' THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'poi_class expected zoo for zoo=enclosure, got ' || poi_class('enclosure', 'zoo'));
  END IF;

  -- verify that banks with an address are imported as bank POIs
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'bank'
      AND mapping_key = 'amenity'
      AND tags->'name' = 'OpenMapTiles Bank';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'osm_poi_point bank expected 1, got ' || cnt);
  END IF;
  IF poi_class('bank', 'amenity') <> 'bank' THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'poi_class expected bank for amenity=bank');
  END IF;

  -- verify that fountains are imported as POIs
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'fountain'
      AND mapping_key = 'amenity'
      AND tags->'name' = 'OpenMapTiles Fountain';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(600, 'import', 'osm_poi_point fountain expected 1, got ' || cnt);
  END IF;

  -- Test 700
  SELECT COUNT(*) INTO cnt FROM osm_all_buildings WHERE hide_3d;
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(700, 'import', 'osm_all_buildings hide_3d expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_all_buildings WHERE hide_3d AND height = 31;
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(700, 'import', 'osm_all_buildings hide_3d for a building covered by parts expected 1, got ' || cnt);
  END IF;

  -- Test 900
  SELECT COUNT(*) INTO cnt FROM layer_mountain_peak(ST_Transform(ST_MakeEnvelope(-71, 39, -69, 41, 4326), 3857), 14, 1)
    WHERE class = 'mountain_pass';
  IF cnt <> 4 THEN
    INSERT INTO omt_test_failures VALUES(900, 'import', 'mountain_peak mountain_pass expected 4, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM layer_mountain_peak(ST_Transform(ST_MakeEnvelope(-71, 39, -69, 41, 4326), 3857), 14, 1)
    WHERE class = 'saddle';
  IF cnt <> 2 THEN
    INSERT INTO omt_test_failures VALUES(900, 'import', 'mountain_peak saddle expected 2, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM layer_mountain_peak(ST_Transform(ST_MakeEnvelope(-71, 39, -69, 41, 4326), 3857), 14, 1)
    WHERE name = 'East-west pass' AND direction = 90;
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(900, 'import', 'mountain_peak direction of a pass on a highway expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM layer_mountain_peak(ST_Transform(ST_MakeEnvelope(-71, 39, -69, 41, 4326), 3857), 14, 1)
    WHERE name = 'North-south saddle' AND direction = 0;
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(900, 'import', 'mountain_peak direction of a saddle that is a pass expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM layer_mountain_peak(ST_Transform(ST_MakeEnvelope(-71, 39, -69, 41, 4326), 3857), 14, 1)
    WHERE name = 'Railway pass' AND direction = 90;
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(900, 'import', 'mountain_peak direction of a pass at the end of a railway expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM layer_mountain_peak(ST_Transform(ST_MakeEnvelope(-71, 39, -69, 41, 4326), 3857), 14, 1)
    WHERE name = 'Pass at a crossing' AND direction = 90;
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(900, 'import', 'mountain_peak direction of a pass on the more important highway expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM layer_mountain_peak(ST_Transform(ST_MakeEnvelope(-71, 39, -69, 41, 4326), 3857), 14, 1)
    WHERE name IN ('Pass without a way', 'Saddle without a pass') AND direction IS NULL;
  IF cnt <> 2 THEN
    INSERT INTO omt_test_failures VALUES(900, 'import', 'mountain_peak without a direction expected 2, got ' || cnt);
  END IF;

END;

$$
LANGUAGE plpgsql;

DO $$

DECLARE
  cnt integer;
BEGIN
  SELECT COUNT(*) INTO cnt FROM omt_test_failures;
  IF cnt > 0 THEN
    RAISE '% unit test(s) failed on imports.  Details can be found in table omt_test_failures.', cnt USING ERRCODE = '0Z000';
  END IF;
END;

$$;
