-- Home Assistant SQLite query: Tuya entity info for dashboard creation
-- Database: home-assistant_v2.db  (HA 2022.4+, schema v23+)
-- Run: sqlite3 home-assistant_v2.db < tuya_entities_dashboard.sql

SELECT
    -- Identity
    s.entity_id,
    SUBSTR(s.entity_id, 1, INSTR(s.entity_id, '.') - 1)           AS domain,

    -- Current state
    s.state,
    datetime(s.last_updated_ts, 'unixepoch', 'localtime')          AS last_updated,
    datetime(s.last_changed_ts, 'unixepoch', 'localtime')          AS last_changed,

    -- Display / dashboard essentials
    json_extract(sa.shared_attrs, '$.friendly_name')               AS friendly_name,
    json_extract(sa.shared_attrs, '$.icon')                        AS icon,
    json_extract(sa.shared_attrs, '$.device_class')                AS device_class,
    json_extract(sa.shared_attrs, '$.unit_of_measurement')         AS unit_of_measurement,
    json_extract(sa.shared_attrs, '$.state_class')                 AS state_class,

    -- Feature flags (bitmask — relevant for lights, media players, covers)
    json_extract(sa.shared_attrs, '$.supported_features')          AS supported_features,
    json_extract(sa.shared_attrs, '$.supported_color_modes')       AS supported_color_modes,

    -- Light-specific
    json_extract(sa.shared_attrs, '$.brightness')                  AS brightness,
    json_extract(sa.shared_attrs, '$.color_mode')                  AS color_mode,
    json_extract(sa.shared_attrs, '$.color_temp')                  AS color_temp,
    json_extract(sa.shared_attrs, '$.min_mireds')                  AS min_mireds,
    json_extract(sa.shared_attrs, '$.max_mireds')                  AS max_mireds,
    json_extract(sa.shared_attrs, '$.hs_color')                    AS hs_color,
    json_extract(sa.shared_attrs, '$.rgb_color')                   AS rgb_color,

    -- Climate-specific
    json_extract(sa.shared_attrs, '$.current_temperature')         AS current_temperature,
    json_extract(sa.shared_attrs, '$.temperature')                 AS target_temperature,
    json_extract(sa.shared_attrs, '$.hvac_modes')                  AS hvac_modes,
    json_extract(sa.shared_attrs, '$.hvac_action')                 AS hvac_action,
    json_extract(sa.shared_attrs, '$.preset_mode')                 AS preset_mode,
    json_extract(sa.shared_attrs, '$.preset_modes')                AS preset_modes,

    -- Cover-specific
    json_extract(sa.shared_attrs, '$.current_position')            AS cover_position,
    json_extract(sa.shared_attrs, '$.current_tilt_position')       AS cover_tilt_position,

    -- Fan-specific
    json_extract(sa.shared_attrs, '$.percentage')                  AS fan_percentage,
    json_extract(sa.shared_attrs, '$.preset_mode')                 AS fan_preset_mode,

    -- Raw attributes blob (useful for debugging / additional fields)
    sa.shared_attrs                                                 AS raw_attributes

FROM states s
LEFT JOIN state_attributes sa ON s.attributes_id = sa.attributes_id

WHERE
    -- Only the latest state snapshot per entity
    s.state_id IN (
        SELECT MAX(state_id)
        FROM states
        GROUP BY entity_id
    )
    -- Exclude unavailable / unknown entities (remove these lines to include them)
    AND s.state NOT IN ('unavailable', 'unknown')
    -- Match Tuya entities: entity_id naming convention OR platform tag in attributes
    AND (
        s.entity_id LIKE '%tuya%'
        OR json_extract(sa.shared_attrs, '$.platform') = 'tuya'
    )

ORDER BY domain, friendly_name, s.entity_id;
