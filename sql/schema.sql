-- =====================================================================
-- DBA Mini-Project - REWATER - schema.sql
-- Individual project: RAHMANI Sara
-- 32 tables, constraints, triggers, indexes and views (PostgreSQL).
-- Must run on an EMPTY PostgreSQL database.
-- =====================================================================

-- 1. Tables (referenced tables come first)

-- Organizations that own sites
CREATE TABLE client (
    client_id              INTEGER      PRIMARY KEY,
    name                   VARCHAR(100) NOT NULL,
    contact                VARCHAR(150) NOT NULL
);

-- Users (USER is a reserved word, hence app_user)
CREATE TABLE app_user (
    user_id                INTEGER      PRIMARY KEY,
    email                  VARCHAR(150) NOT NULL UNIQUE,
    password_hash          VARCHAR(255) NOT NULL,
    language               VARCHAR(2)   NOT NULL DEFAULT 'fr' CHECK (language IN ('fr', 'ar')),
    user_role              VARCHAR(20)  NOT NULL DEFAULT 'administrator' CHECK (user_role IN ('administrator')),
    client_id              INTEGER      NOT NULL,
    FOREIGN KEY (client_id) REFERENCES client (client_id) ON DELETE RESTRICT
);

-- Sites: archived with is_active, never deleted
CREATE TABLE site (
    site_id                INTEGER      PRIMARY KEY,
    name                   VARCHAR(100) NOT NULL,
    city                   VARCHAR(80)  NOT NULL,
    address                VARCHAR(200) NOT NULL,
    is_active              BOOLEAN      NOT NULL DEFAULT TRUE,
    disconnect_timeout_sec INTEGER      NOT NULL DEFAULT 120 CHECK (disconnect_timeout_sec > 0),
    client_id              INTEGER      NOT NULL,
    FOREIGN KEY (client_id) REFERENCES client (client_id) ON DELETE RESTRICT
);

-- Water tanks of a site
CREATE TABLE tank (
    tank_id                INTEGER      PRIMARY KEY,
    tank_type              VARCHAR(40)  NOT NULL,
    site_id                INTEGER      NOT NULL,
    UNIQUE (tank_id, site_id),
    FOREIGN KEY (site_id) REFERENCES site (site_id) ON DELETE RESTRICT
);

-- Dimension history of a tank (weak entity)
CREATE TABLE tank_configuration (
    tank_id                INTEGER,
    effective_from         DATE,
    capacity_l             NUMERIC(10,2) NOT NULL CHECK (capacity_l > 0),
    height_cm              NUMERIC(7,2) NOT NULL CHECK (height_cm > 0),
    width_cm               NUMERIC(7,2) NOT NULL CHECK (width_cm > 0),
    PRIMARY KEY (tank_id, effective_from),
    FOREIGN KEY (tank_id) REFERENCES tank (tank_id) ON DELETE CASCADE
);

-- ESP32 devices installed on a site
CREATE TABLE device (
    device_id              INTEGER      PRIMARY KEY,
    connection_mode        VARCHAR(12)  NOT NULL CHECK (connection_mode IN ('Simulation', 'Bluetooth')),
    connection_status      VARCHAR(12)  NOT NULL CHECK (connection_status IN ('Online', 'Offline')),
    last_seen              TIMESTAMP,
    valve_state            VARCHAR(8)   NOT NULL CHECK (valve_state IN ('Open', 'Closed')),
    site_id                INTEGER      NOT NULL,
    FOREIGN KEY (site_id) REFERENCES site (site_id) ON DELETE RESTRICT
);

-- Unit of each sensor parameter (from 3NF)
CREATE TABLE sensor_parameter (
    parameter              VARCHAR(20)  PRIMARY KEY CHECK (parameter IN ('level', 'tds', 'turbidity', 'conductivity', 'temperature', 'flow')),
    unit                   VARCHAR(10)  NOT NULL
);

-- Sensors carried by a device, possibly monitoring a tank
CREATE TABLE sensor (
    sensor_id              INTEGER      PRIMARY KEY,
    parameter              VARCHAR(20)  NOT NULL,
    installed_on           DATE         NOT NULL,
    status                 VARCHAR(10)  NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Faulty', 'Retired')),
    device_id              INTEGER      NOT NULL,
    tank_id                INTEGER,
    FOREIGN KEY (parameter) REFERENCES sensor_parameter (parameter) ON DELETE RESTRICT,
    FOREIGN KEY (device_id) REFERENCES device (device_id) ON DELETE RESTRICT,
    FOREIGN KEY (tank_id) REFERENCES tank (tank_id) ON DELETE RESTRICT
);

-- Filters: a replacement is a new row
CREATE TABLE filter (
    filter_id              INTEGER      PRIMARY KEY,
    filter_type            VARCHAR(40)  NOT NULL,
    installed_on           DATE         NOT NULL,
    retired_on             DATE,
    status                 VARCHAR(10)  NOT NULL CHECK (status IN ('Active', 'Retired')),
    site_id                INTEGER      NOT NULL,
    CHECK (retired_on IS NULL OR retired_on >= installed_on),
    CHECK ((status = 'Retired') = (retired_on IS NOT NULL)),
    FOREIGN KEY (site_id) REFERENCES site (site_id) ON DELETE RESTRICT
);

-- Media history of a filter
CREATE TABLE filter_media (
    media_id               INTEGER      PRIMARY KEY,
    media_type             VARCHAR(40)  NOT NULL,
    installed_on           DATE         NOT NULL,
    replaced_on            DATE,
    media_condition        VARCHAR(30)  NOT NULL,
    notes                  TEXT,
    filter_id              INTEGER      NOT NULL,
    CHECK (replaced_on IS NULL OR replaced_on >= installed_on),
    FOREIGN KEY (filter_id) REFERENCES filter (filter_id) ON DELETE RESTRICT
);

-- Batches of water produced by a filter
CREATE TABLE batch (
    batch_id               INTEGER      PRIMARY KEY,
    start_time             TIMESTAMP    NOT NULL,
    end_time               TIMESTAMP,
    volume_l               NUMERIC(10,2) NOT NULL CHECK (volume_l >= 0),
    status                 VARCHAR(10)  NOT NULL CHECK (status IN ('Running', 'Completed', 'Stopped')),
    stopped_by_alert       BOOLEAN      NOT NULL DEFAULT FALSE,
    filter_id              INTEGER      NOT NULL,
    CHECK (end_time IS NULL OR end_time >= start_time),
    FOREIGN KEY (filter_id) REFERENCES filter (filter_id) ON DELETE RESTRICT
);

-- Sensor readings: never edited (FR-08)
CREATE TABLE sensor_reading (
    reading_id             INTEGER      PRIMARY KEY,
    measured_at            TIMESTAMP    NOT NULL,
    reading_value          NUMERIC(10,3) NOT NULL CHECK (reading_value >= 0),
    sensor_id              INTEGER      NOT NULL,
    batch_id               INTEGER,
    FOREIGN KEY (sensor_id) REFERENCES sensor (sensor_id) ON DELETE RESTRICT,
    FOREIGN KEY (batch_id) REFERENCES batch (batch_id) ON DELETE RESTRICT
);

-- Battery history of a device (weak entity)
CREATE TABLE battery_status (
    device_id              INTEGER,
    recorded_at            TIMESTAMP,
    percent                NUMERIC(5,2) NOT NULL CHECK (percent BETWEEN 0 AND 100),
    voltage                NUMERIC(5,2) NOT NULL CHECK (voltage >= 0),
    PRIMARY KEY (device_id, recorded_at),
    FOREIGN KEY (device_id) REFERENCES device (device_id) ON DELETE CASCADE
);

-- Calibration history of a sensor (weak entity)
CREATE TABLE sensor_calibration (
    sensor_id              INTEGER,
    cal_date               DATE,
    reference_value        NUMERIC(10,3) NOT NULL,
    measured_value         NUMERIC(10,3) NOT NULL,
    technician             VARCHAR(80)  NOT NULL,
    next_due_date          DATE         NOT NULL,
    PRIMARY KEY (sensor_id, cal_date),
    CHECK (next_due_date > cal_date),
    FOREIGN KEY (sensor_id) REFERENCES sensor (sensor_id) ON DELETE CASCADE
);

-- STOP and RESUME commands and their responses
CREATE TABLE device_command (
    command_id             INTEGER      PRIMARY KEY,
    command_type           VARCHAR(6)   NOT NULL CHECK (command_type IN ('STOP', 'RESUME')),
    issued_at              TIMESTAMP    NOT NULL,
    response               VARCHAR(10)  NOT NULL DEFAULT 'pending' CHECK (response IN ('pending', 'confirmed', 'failed', 'refused', 'timed_out')),
    responded_at           TIMESTAMP,
    issued_by              INTEGER      NOT NULL,
    device_id              INTEGER      NOT NULL,
    CHECK (responded_at IS NULL OR responded_at >= issued_at),
    FOREIGN KEY (issued_by) REFERENCES app_user (user_id) ON DELETE RESTRICT,
    FOREIGN KEY (device_id) REFERENCES device (device_id) ON DELETE RESTRICT
);

-- Category of each alert type (from 3NF)
CREATE TABLE alert_type (
    alert_type             VARCHAR(30)  PRIMARY KEY,
    category               VARCHAR(12)  NOT NULL CHECK (category IN ('Reading', 'Lab', 'Device', 'Maintenance'))
);

-- Alerts (superclass of the specialization)
CREATE TABLE alert (
    alert_id               INTEGER      PRIMARY KEY,
    alert_type             VARCHAR(30)  NOT NULL,
    severity               VARCHAR(8)   NOT NULL CHECK (severity IN ('Info', 'Warning', 'Critical')),
    raised_at              TIMESTAMP    NOT NULL,
    status                 VARCHAR(12)  NOT NULL DEFAULT 'Open' CHECK (status IN ('Open', 'Acknowledged', 'Cleared')),
    cleared_at             TIMESTAMP,
    site_id                INTEGER      NOT NULL,
    batch_id               INTEGER,
    cleared_by             INTEGER,
    CHECK ((cleared_at IS NULL) = (cleared_by IS NULL)),
    CHECK ((status = 'Cleared') = (cleared_at IS NOT NULL)),
    CHECK (cleared_at >= raised_at),
    FOREIGN KEY (alert_type) REFERENCES alert_type (alert_type) ON DELETE RESTRICT,
    FOREIGN KEY (site_id) REFERENCES site (site_id) ON DELETE RESTRICT,
    FOREIGN KEY (batch_id) REFERENCES batch (batch_id) ON DELETE RESTRICT,
    FOREIGN KEY (cleared_by) REFERENCES app_user (user_id) ON DELETE RESTRICT
);

-- Alerts raised by a sensor reading
CREATE TABLE reading_alert (
    alert_id               INTEGER      PRIMARY KEY,
    reading_id             INTEGER      NOT NULL,
    FOREIGN KEY (alert_id) REFERENCES alert (alert_id) ON DELETE CASCADE,
    FOREIGN KEY (reading_id) REFERENCES sensor_reading (reading_id) ON DELETE RESTRICT
);

-- Alerts raised by a device
CREATE TABLE device_alert (
    alert_id               INTEGER      PRIMARY KEY,
    device_id              INTEGER      NOT NULL,
    FOREIGN KEY (alert_id) REFERENCES alert (alert_id) ON DELETE CASCADE,
    FOREIGN KEY (device_id) REFERENCES device (device_id) ON DELETE RESTRICT
);

-- At most one acknowledgement per alert
CREATE TABLE alert_acknowledgement (
    alert_id               INTEGER      PRIMARY KEY,
    ack_time               TIMESTAMP    NOT NULL,
    notes                  TEXT,
    acknowledged_by        INTEGER      NOT NULL,
    FOREIGN KEY (alert_id) REFERENCES alert (alert_id) ON DELETE CASCADE,
    FOREIGN KEY (acknowledged_by) REFERENCES app_user (user_id) ON DELETE RESTRICT
);

-- Alert limits set for a site (weak entity)
CREATE TABLE alert_threshold (
    site_id                INTEGER,
    parameter              VARCHAR(20),
    severity               VARCHAR(8)   CHECK (severity IN ('Info', 'Warning', 'Critical')),
    limit_value            NUMERIC(10,3) NOT NULL,
    PRIMARY KEY (site_id, parameter, severity),
    FOREIGN KEY (site_id) REFERENCES site (site_id) ON DELETE CASCADE
);

-- Places where lab samples are taken
CREATE TABLE sampling_point (
    sampling_point_id      INTEGER      PRIMARY KEY,
    name                   VARCHAR(80)  NOT NULL,
    description            TEXT,
    site_id                INTEGER      NOT NULL,
    tank_id                INTEGER,
    FOREIGN KEY (site_id) REFERENCES site (site_id) ON DELETE RESTRICT,
    -- Composite key: the tank must belong to the same site
    FOREIGN KEY (tank_id, site_id) REFERENCES tank (tank_id, site_id) ON DELETE RESTRICT
);

-- Samples sent to a laboratory
CREATE TABLE lab_sample (
    sample_code            VARCHAR(20)  PRIMARY KEY,
    collection_date        DATE         NOT NULL,
    laboratory             VARCHAR(100) NOT NULL,
    analysis_date          DATE,
    sampling_point_id      INTEGER      NOT NULL,
    entered_by             INTEGER      NOT NULL,
    batch_id               INTEGER,
    CHECK (analysis_date >= collection_date),
    FOREIGN KEY (sampling_point_id) REFERENCES sampling_point (sampling_point_id) ON DELETE RESTRICT,
    FOREIGN KEY (entered_by) REFERENCES app_user (user_id) ON DELETE RESTRICT,
    FOREIGN KEY (batch_id) REFERENCES batch (batch_id) ON DELETE RESTRICT
);

-- Water quality parameters measured by laboratories
CREATE TABLE quality_parameter (
    param_code             VARCHAR(10)  PRIMARY KEY,
    name                   VARCHAR(60)  NOT NULL UNIQUE,
    category               VARCHAR(30)  NOT NULL,
    standard_unit          VARCHAR(15)  NOT NULL
);

-- Lab results: never edited, corrected through supersedes
CREATE TABLE lab_result (
    result_id              INTEGER      PRIMARY KEY,
    result_value           NUMERIC(12,4) NOT NULL,
    unit                   VARCHAR(15)  NOT NULL,
    test_method            VARCHAR(80)  NOT NULL,
    detection_limit        NUMERIC(12,4) CHECK (detection_limit >= 0),
    notes                  TEXT,
    recorded_at            TIMESTAMP    NOT NULL,
    sample_code            VARCHAR(20)  NOT NULL,
    param_code             VARCHAR(10)  NOT NULL,
    FOREIGN KEY (sample_code) REFERENCES lab_sample (sample_code) ON DELETE RESTRICT,
    FOREIGN KEY (param_code) REFERENCES quality_parameter (param_code) ON DELETE RESTRICT
);

-- Alerts raised by a lab result
CREATE TABLE lab_alert (
    alert_id               INTEGER      PRIMARY KEY,
    result_id              INTEGER      NOT NULL,
    FOREIGN KEY (alert_id) REFERENCES alert (alert_id) ON DELETE CASCADE,
    FOREIGN KEY (result_id) REFERENCES lab_result (result_id) ON DELETE RESTRICT
);

-- Correction of a lab result by a newer one
CREATE TABLE supersedes (
    new_result_id          INTEGER      PRIMARY KEY,
    original_result_id     INTEGER      NOT NULL UNIQUE,
    correction_reason      TEXT         NOT NULL,
    CHECK (new_result_id <> original_result_id),
    FOREIGN KEY (new_result_id) REFERENCES lab_result (result_id) ON DELETE RESTRICT,
    FOREIGN KEY (original_result_id) REFERENCES lab_result (result_id) ON DELETE RESTRICT
);

-- Quality limits per intended use (weak entity)
CREATE TABLE quality_limit (
    param_code             VARCHAR(10),
    intended_use           VARCHAR(12)  CHECK (intended_use IN ('Bathing', 'Dishwashing')),
    effective_from         DATE,
    min_value              NUMERIC(12,4),
    max_value              NUMERIC(12,4),
    limit_source           VARCHAR(150) NOT NULL,
    effective_to           DATE,
    PRIMARY KEY (param_code, intended_use, effective_from),
    CHECK (min_value IS NOT NULL OR max_value IS NOT NULL),
    CHECK (min_value <= max_value),
    CHECK (effective_to >= effective_from),
    FOREIGN KEY (param_code) REFERENCES quality_parameter (param_code) ON DELETE RESTRICT
);

-- Scheduled maintenance tasks of a site
CREATE TABLE maintenance_task (
    task_id                INTEGER      PRIMARY KEY,
    description            VARCHAR(200) NOT NULL,
    equipment              VARCHAR(80)  NOT NULL,
    frequency_days         INTEGER      NOT NULL CHECK (frequency_days > 0),
    next_due_date          DATE         NOT NULL,
    site_id                INTEGER      NOT NULL,
    FOREIGN KEY (site_id) REFERENCES site (site_id) ON DELETE RESTRICT
);

-- Alerts raised by an overdue task
CREATE TABLE maintenance_alert (
    alert_id               INTEGER      PRIMARY KEY,
    task_id                INTEGER      NOT NULL,
    FOREIGN KEY (alert_id) REFERENCES alert (alert_id) ON DELETE CASCADE,
    FOREIGN KEY (task_id) REFERENCES maintenance_task (task_id) ON DELETE RESTRICT
);

-- Completed maintenance work
CREATE TABLE maintenance_log (
    log_id                 INTEGER      PRIMARY KEY,
    performed_on           DATE         NOT NULL,
    notes                  TEXT,
    task_id                INTEGER      NOT NULL,
    performed_by           INTEGER      NOT NULL,
    FOREIGN KEY (task_id) REFERENCES maintenance_task (task_id) ON DELETE RESTRICT,
    FOREIGN KEY (performed_by) REFERENCES app_user (user_id) ON DELETE RESTRICT
);

-- Quality decision for a site, possibly for one batch
CREATE TABLE quality_assessment (
    assessment_id          INTEGER      PRIMARY KEY,
    assessed_at            TIMESTAMP    NOT NULL,
    bathing_result         VARCHAR(12)  NOT NULL CHECK (bathing_result IN ('PASS', 'FAIL', 'NOT_ASSESSED')),
    dishwashing_result     VARCHAR(12)  NOT NULL CHECK (dishwashing_result IN ('PASS', 'FAIL', 'NOT_ASSESSED')),
    site_id                INTEGER      NOT NULL,
    batch_id               INTEGER,
    FOREIGN KEY (site_id) REFERENCES site (site_id) ON DELETE RESTRICT,
    FOREIGN KEY (batch_id) REFERENCES batch (batch_id) ON DELETE RESTRICT
);

-- 2. Rules that foreign keys cannot express (triggers)

-- The batch of an alert or assessment must belong to the same site
CREATE FUNCTION check_batch_site() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.batch_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM batch b JOIN filter f ON f.filter_id = b.filter_id
        WHERE b.batch_id = NEW.batch_id AND f.site_id = NEW.site_id) THEN
        RAISE EXCEPTION 'batch % does not belong to site %', NEW.batch_id, NEW.site_id;
    END IF;
    RETURN NEW;
END $$;

-- Apply the batch/site rule to alerts
CREATE TRIGGER alert_batch_site BEFORE INSERT OR UPDATE ON alert
    FOR EACH ROW EXECUTE FUNCTION check_batch_site();
-- Apply the batch/site rule to quality assessments
CREATE TRIGGER assessment_batch_site BEFORE INSERT OR UPDATE ON quality_assessment
    FOR EACH ROW EXECUTE FUNCTION check_batch_site();

-- A subclass row must match the category of its alert (disjoint specialization)
CREATE FUNCTION check_alert_category() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM alert a JOIN alert_type t ON t.alert_type = a.alert_type
        WHERE a.alert_id = NEW.alert_id AND t.category = TG_ARGV[0]) THEN
        RAISE EXCEPTION 'alert % is not a % alert', NEW.alert_id, TG_ARGV[0];
    END IF;
    RETURN NEW;
END $$;

-- One category check per subclass table
CREATE TRIGGER reading_alert_category BEFORE INSERT OR UPDATE ON reading_alert
    FOR EACH ROW EXECUTE FUNCTION check_alert_category('Reading');
CREATE TRIGGER lab_alert_category BEFORE INSERT OR UPDATE ON lab_alert
    FOR EACH ROW EXECUTE FUNCTION check_alert_category('Lab');
CREATE TRIGGER device_alert_category BEFORE INSERT OR UPDATE ON device_alert
    FOR EACH ROW EXECUTE FUNCTION check_alert_category('Device');
CREATE TRIGGER maintenance_alert_category BEFORE INSERT OR UPDATE ON maintenance_alert
    FOR EACH ROW EXECUTE FUNCTION check_alert_category('Maintenance');

-- Readings and lab results are never edited or deleted (FR-08, NFR-02)
CREATE FUNCTION forbid_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION '% rows cannot be updated or deleted', TG_TABLE_NAME;
END $$;

-- Protect sensor readings
CREATE TRIGGER reading_protected BEFORE UPDATE OR DELETE ON sensor_reading
    FOR EACH ROW EXECUTE FUNCTION forbid_change();
-- Protect lab results
CREATE TRIGGER result_protected BEFORE UPDATE OR DELETE ON lab_result
    FOR EACH ROW EXECUTE FUNCTION forbid_change();

-- 3. Indexes (Ch. 2: internal level)

-- History of one sensor over time
CREATE INDEX idx_reading_sensor_time ON sensor_reading (sensor_id, measured_at);
-- Readings of one batch
CREATE INDEX idx_reading_batch ON sensor_reading (batch_id);
-- Alerts of one site by status
CREATE INDEX idx_alert_site_status ON alert (site_id, status);
-- Batches of one filter over time
CREATE INDEX idx_batch_filter_time ON batch (filter_id, start_time);
-- Results of one sample
CREATE INDEX idx_result_sample ON lab_result (sample_code);

-- 4. Views (Ch. 2: external level, for the administrator)

-- Alerts that are not cleared yet
CREATE VIEW v_open_alerts AS
SELECT a.alert_id, s.name AS site_name, t.category, a.alert_type,
       a.severity, a.raised_at, a.status
FROM alert a
JOIN site s ON s.site_id = a.site_id
JOIN alert_type t ON t.alert_type = a.alert_type
WHERE a.status <> 'Cleared';

-- Derived attributes of a batch (computed, not stored)
CREATE VIEW v_batch_summary AS
SELECT b.batch_id, b.volume_l, b.status,
       ROUND(AVG(r.reading_value) FILTER (WHERE s.parameter = 'tds'), 2) AS avg_tds,
       ROUND(AVG(r.reading_value) FILTER (WHERE s.parameter = 'turbidity'), 2) AS avg_turbidity,
       COUNT(r.reading_id) AS reading_count
FROM batch b
LEFT JOIN sensor_reading r ON r.batch_id = b.batch_id
LEFT JOIN sensor s ON s.sensor_id = r.sensor_id
GROUP BY b.batch_id, b.volume_l, b.status;

-- Assessments with the derived combined result
CREATE VIEW v_quality_decision AS
SELECT assessment_id, site_id, batch_id, assessed_at, bathing_result, dishwashing_result,
       CASE WHEN bathing_result = 'PASS' AND dishwashing_result = 'PASS'
            THEN 'ACCEPT' ELSE 'REJECT' END AS combined_result
FROM quality_assessment;
