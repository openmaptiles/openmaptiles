-- etldoc: osm_peak_point -> peak_point
-- etldoc: ne_10m_admin_0_countries -> peak_point
CREATE OR REPLACE VIEW peak_point AS
(
SELECT pp.osm_id,
       pp.geometry,
       pp.name,
       pp.name_en,
       pp.name_de,
       pp.tags,
       pp.ele,
       ne.iso_a2,
       pp.wikipedia
FROM osm_peak_point pp
         LEFT JOIN ne_10m_admin_0_countries ne
                   ON ST_Intersects(pp.geometry, ne.geometry)
    );



-- Direction of the most important highway or railway through a mountain pass,
-- in degrees clockwise from north (0-179). It is measured between the points
-- 20 (projected) meters before and after the pass, to even out short segments.
CREATE OR REPLACE FUNCTION mountain_pass_direction(pass geometry) RETURNS int AS
$$
SELECT round(degrees(ST_Azimuth(
               ST_LineInterpolatePoint(geometry, GREATEST(position - 20 / length, 0)),
               ST_LineInterpolatePoint(geometry, LEAST(position + 20 / length, 1))
           )))::int % 180
FROM (
         SELECT osm_id, geometry, z_order,
                ST_Length(geometry) AS length,
                ST_LineLocatePoint(geometry, pass) AS position
         FROM (
                  -- etldoc: osm_highway_linestring -> layer_mountain_peak:z7_
                  SELECT osm_id, geometry, z_order FROM osm_highway_linestring
                  UNION ALL
                  -- etldoc: osm_railway_linestring -> layer_mountain_peak:z7_
                  SELECT osm_id, geometry, z_order FROM osm_railway_linestring
              ) AS ways
         WHERE ST_DWithin(geometry, pass, 0.1)
     ) AS crossing_ways
ORDER BY z_order DESC, osm_id
LIMIT 1;
$$ LANGUAGE SQL STABLE
                STRICT
                PARALLEL SAFE;

-- etldoc: layer_mountain_peak[shape=record fillcolor=lightpink,
-- etldoc:     style="rounded,filled", label="layer_mountain_peak | <z7_> z7+ | <z13_> z13+" ] ;

CREATE OR REPLACE FUNCTION layer_mountain_peak(bbox geometry,
                                               zoom_level integer,
                                               pixel_width numeric)
    RETURNS TABLE
            (
                osm_id          bigint,
                geometry        geometry,
                name            text,
                name_en         text,
                name_de         text,
                class           text,
                tags            hstore,
                ele             int,
                ele_ft          int,
                customary_ft    int,
                direction       int,
                "rank"          int
            )
AS
$$
SELECT
    -- etldoc: peak_point -> layer_mountain_peak:z7_
    osm_id,
    geometry,
    name,
    name_en,
    name_de,
    CASE
        WHEN tags->'natural' IN ('peak', 'volcano', 'saddle') THEN tags->'natural'
        ELSE 'mountain_pass'
    END AS class,
    tags,
    ele::int,
    ele_ft::int,
    customary_ft,
    CASE WHEN tags->'mountain_pass' = 'yes' THEN mountain_pass_direction(geometry) END AS direction,
    rank::int
FROM (
         SELECT osm_id,
                geometry,
                NULLIF(name, '') as name,
                COALESCE(NULLIF(name_en, ''), NULLIF(name, '')) AS name_en,
                COALESCE(NULLIF(name_de, ''), NULLIF(name, ''), NULLIF(name_en, '')) AS name_de,
                tags,
                substring(ele FROM E'^(-?\\d+)(\\D|$)')::int AS ele,
                round(substring(ele FROM E'^(-?\\d+)(\\D|$)')::int * 3.2808399)::int AS ele_ft,
                CASE WHEN iso_a2 = 'US' THEN 1 END AS customary_ft,
                row_number() OVER (
                    PARTITION BY LabelGrid(geometry, 100 * pixel_width)
                    ORDER BY (
                            (CASE WHEN ele <> '' THEN substring(ele FROM E'^(-?\\d+)(\\D|$)')::int ELSE 0 END) +
                            (CASE WHEN wikipedia <> '' THEN 10000 ELSE 0 END) +
                            (CASE WHEN name <> '' THEN 10000 ELSE 0 END)
                        ) DESC
                    )::int AS "rank"
         FROM peak_point
         WHERE geometry && bbox
           AND (
            (ele <> '' AND ele ~ E'^-?\\d{1,4}(\\D|$)')
            OR name <> ''
           )
     ) AS ranked_peaks
WHERE zoom_level >= 7
  AND (rank <= 5 OR zoom_level >= 14)

UNION ALL

SELECT
    -- etldoc: osm_mountain_linestring -> layer_mountain_peak:z13_
    osm_id,
    geometry,
    name,
    name_en,
    name_de,
    tags->'natural' AS class,
    tags,
    NULL AS ele,
    NULL AS ele_ft,
    NULL AS customary_ft,
    NULL AS direction,
    rank::int
FROM (
         SELECT osm_id,
                geometry,
                name,
                COALESCE(NULLIF(name_en, ''), name) AS name_en,
                COALESCE(NULLIF(name_de, ''), name, name_en) AS name_de,
                tags,
                row_number() OVER (
                    PARTITION BY LabelGrid(geometry, 100 * pixel_width)
                    ORDER BY (
                            (CASE WHEN wikipedia <> '' THEN 10000 ELSE 0 END) +
                            (CASE WHEN name <> '' THEN 10000 ELSE 0 END)
                        ) DESC
                    )::int AS "rank"
         FROM osm_mountain_linestring
         WHERE geometry && bbox
     ) AS ranked_mountain_linestring
WHERE zoom_level >= 13
ORDER BY "rank" ASC;

$$ LANGUAGE SQL STABLE
                PARALLEL SAFE;
-- TODO: Check if the above can be made STRICT -- i.e. if pixel_width could be NULL
