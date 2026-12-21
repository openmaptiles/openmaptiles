-- Checks to ensure that test data was imported correctly
DO $$

DECLARE
  cnt integer;

BEGIN

  -- Clear prior results
  DELETE FROM omt_test_failures WHERE test_type='update';

  -- Test 100: Verify re-tag of national_park to protected_area worked
  SELECT COUNT(*) INTO cnt FROM osm_park_polygon_gen_z5 WHERE boundary='national_park';
  IF cnt <> 0 THEN
    INSERT INTO omt_test_failures VALUES(100, 'update', 'osm_park_polygon_gen_z5 national_park expected 0, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_park_polygon_gen_z5 WHERE boundary='protected_area';
  IF cnt <> 2 THEN
    INSERT INTO omt_test_failures VALUES(100, 'update', 'osm_park_polygon_gen_z5 protected_area expected 2, got ' || cnt);
  END IF;

  -- Test 200: Verify aerodrome deleted and modified
  SELECT COUNT(*) INTO cnt FROM osm_aerodrome_label_point;
  IF cnt <> 2 THEN
    INSERT INTO omt_test_failures VALUES(200, 'update', 'osm_aerodrome_label_point expected 2, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_aerodrome_label_point WHERE icao='KOMT' AND ele='124' AND name='OpenMapTiles International Airport';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(200, 'update', 'osm_aerodrome_label_point failed to update attributes');
  END IF;

 -- Test 300: Verify landcover modified
  SELECT COUNT(*) INTO cnt FROM osm_landcover_polygon WHERE mapping_key='natural' AND subclass='scrub';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(300, 'update', 'osm_landcover_polygon natural=scrub expected 1, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_landcover_polygon WHERE mapping_key='natural' AND subclass='wood';
  IF cnt <> 0 THEN
    INSERT INTO omt_test_failures VALUES(300, 'update', 'osm_landcover_polygon natural=wood expected 0, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_landcover_polygon WHERE mapping_key='leisure' AND subclass='dog_park';
  IF cnt <> 2 THEN
    INSERT INTO omt_test_failures VALUES(300, 'update', 'osm_landcover_polygon leisure=dog_park expected 2, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt
  FROM layer_landcover(ST_MakeEnvelope(-20037508, -20037508, 20037508, 20037508, 3857), 14)
  WHERE class='grass' AND subclass='dog_park';
  IF cnt <> 2 THEN
    INSERT INTO omt_test_failures VALUES(300, 'update', 'layer_landcover grass/dog_park expected 2, got ' || cnt);
  END IF;

  SELECT COUNT(*) INTO cnt FROM osm_landuse_polygon WHERE leisure='playground';
  IF cnt <> 0 THEN
    INSERT INTO omt_test_failures VALUES(300, 'update', 'osm_landuse_polygon leisure=playground expected 0, got ' || cnt);
  END IF;

  -- Test 400: Verify new city added
  SELECT COUNT(DISTINCT relation_id) INTO cnt FROM osm_border_linestring WHERE admin_level=8;
  IF cnt <> 2 THEN
    INSERT INTO omt_test_failures VALUES(400, 'update', 'osm_border_linestring city count expected 2, got ' || cnt);
  END IF;

  -- Test 500: Highways
  -- Same-named road previous split into 3 parts, now merged because the middle segment had toll=yes removed
  SELECT COUNT(*) INTO cnt FROM osm_transportation_name_linestring WHERE tags->'name' = 'OpenMapTiles Secondary 3';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'update', 'osm_transportation_linestring unsplit road count expected 1, got ' || cnt);
  END IF;

  -- Verify expressway tag updated
  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z9
    WHERE highway = 'primary'
      AND expressway = TRUE;
  IF cnt < 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'update', 'osm_transportation_linestring z9 update expressway expected >=1, got ' || cnt);
  END IF;

  -- Verify tags changed
  SELECT COUNT(*) INTO cnt FROM osm_transportation_merge_linestring_gen_z9
    WHERE is_tunnel = TRUE
      AND is_bridge = FALSE
      AND toll = FALSE
      AND layer = -1
      AND bicycle = 'yes'
      AND foot = 'yes'
      AND horse = 'yes';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(500, 'update', 'osm_transportation_linestring z9 update tags expected 1, got ' || cnt);
  END IF;

  -- Test 600

  -- check if name was applied correctly
  -- for atm
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'atm'
      AND tags->'name' = 'OpenMapTiles ATM';
  IF cnt <> 2 THEN
    INSERT INTO omt_test_failures VALUES(600, 'update', 'osm_poi_point atm with name "OpenMapTiles ATM" expected 2, got ' || cnt);
  END IF;
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'atm'
      AND tags->'name' = 'New name';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(600, 'update', 'osm_poi_point atm with name "New name" expected 1, got ' || cnt);
  END IF;
  
  -- for parcel_locker
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'parcel_locker'
      AND tags->'name' like 'OpenMapTiles Parcel Locker%';
  IF cnt <> 2 THEN
    INSERT INTO omt_test_failures VALUES(600, 'update', 'osm_poi_point atm with name "OpenMapTiles Parcel Locker%" expected 2, got ' || cnt);
  END IF;
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'parcel_locker'
      AND tags->'name' = 'Different operator PL001';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(600, 'update', 'osm_poi_point parcel_locker with name "Different operator PL001" expected 1, got ' || cnt);
  END IF;

  -- for charging_station
  SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'charging_station'
      AND tags->'name' = 'OpenMapTiles Charging Station';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(600, 'update', 'osm_poi_point charging_station with name "OpenMapTiles Charging Station" expected 1, got ' || cnt);
  END IF;
    SELECT COUNT(*) INTO cnt FROM osm_poi_point
    WHERE subclass = 'charging_station'
      AND tags->'name' = 'OpenMapTiles Charging Station Brand';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(600, 'update', 'osm_poi_point charging_station with name "OpenMapTiles Charging Station Brand" expected 1, got ' || cnt);
  END IF;
  SELECT COUNT(*) INTO cnt FROM osm_poi_polygon
    WHERE subclass = 'charging_station'
      AND tags->'name' = 'OpenMapTiles Charging Station';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(600, 'update', 'osm_poi_polygon charging_station with name "OpenMapTiles Charging Station" expected 1, got ' || cnt);
  END IF;

  -- Test 700
  SELECT COUNT(*) INTO cnt FROM osm_all_buildings WHERE hide_3d AND height = 32;
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(700, 'update', 'osm_all_buildings hide_3d for a building covered by parts expected 1, got ' || cnt);
  END IF;

  -- Test 800: Verify landuse created, modified and deleted.
  -- The import test above already asserted that the prison and landfill objects exist,
  -- so the "expected 0" checks below cannot pass just because the data was never there.
  -- Note: deleting the prison way also removes its POI; that side effect is not asserted here.

  -- Created way 8002: landuse=railway
  SELECT COUNT(*) INTO cnt FROM osm_landuse_polygon WHERE landuse = 'railway';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(800, 'update', 'osm_landuse_polygon landuse=railway expected 1, got ' || cnt);
  END IF;

  -- Modified way 8001: landfill -> quarry
  SELECT COUNT(*) INTO cnt FROM osm_landuse_polygon WHERE landuse = 'quarry';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(800, 'update', 'osm_landuse_polygon landuse=quarry expected 1, got ' || cnt);
  END IF;
  SELECT COUNT(*) INTO cnt FROM osm_landuse_polygon WHERE landuse = 'landfill';
  IF cnt <> 0 THEN
    INSERT INTO omt_test_failures VALUES(800, 'update', 'osm_landuse_polygon landuse=landfill expected 0, got ' || cnt);
  END IF;

  -- Deleted way 8000: amenity=prison
  SELECT COUNT(*) INTO cnt FROM osm_landuse_polygon WHERE amenity = 'prison';
  IF cnt <> 0 THEN
    INSERT INTO omt_test_failures VALUES(800, 'update', 'osm_landuse_polygon amenity=prison expected 0, got ' || cnt);
  END IF;

  -- Final layer output at z14, where layer_landuse reads osm_landuse_polygon directly
  SELECT COUNT(*) INTO cnt
  FROM layer_landuse(ST_Transform(ST_MakeEnvelope(-79.3, 32.9, -78.9, 33.2, 4326), 3857), 14)
  WHERE class = 'railway';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(800, 'update', 'layer_landuse railway expected 1, got ' || cnt);
  END IF;
  SELECT COUNT(*) INTO cnt
  FROM layer_landuse(ST_Transform(ST_MakeEnvelope(-79.3, 32.9, -78.9, 33.2, 4326), 3857), 14)
  WHERE class = 'quarry';
  IF cnt <> 1 THEN
    INSERT INTO omt_test_failures VALUES(800, 'update', 'layer_landuse quarry expected 1, got ' || cnt);
  END IF;
  SELECT COUNT(*) INTO cnt
  FROM layer_landuse(ST_Transform(ST_MakeEnvelope(-79.3, 32.9, -78.9, 33.2, 4326), 3857), 14)
  WHERE class IN ('landfill', 'prison');
  IF cnt <> 0 THEN
    INSERT INTO omt_test_failures VALUES(800, 'update', 'layer_landuse stale landfill/prison expected 0, got ' || cnt);
  END IF;

END;

$$;


DO $$

DECLARE
  cnt integer;
BEGIN
  SELECT COUNT(*) INTO cnt FROM omt_test_failures;
  IF cnt > 0 THEN
    RAISE '% unit test(s) failed on updates.  Details can be found in table omt_test_failures.', cnt USING ERRCODE = '0Z000';
  END IF;
END;

$$;
