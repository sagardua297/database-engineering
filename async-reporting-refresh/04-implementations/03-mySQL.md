### 9.3. MySQL (8.4+ InnoDB)

#### 9.3.1. Create Tables and Queue

```sql
CREATE TABLE inventory_source 
(
    item_id  VARCHAR(30) PRIMARY KEY,
    quantity INT NOT NULL CHECK (quantity >= 0)
) ENGINE=InnoDB;

CREATE TABLE inventory_report
(
    item_id  VARCHAR(30) PRIMARY KEY,
    quantity INT NOT NULL CHECK (quantity >= 0)
) ENGINE=InnoDB;

CREATE TABLE report_refresh_queue 
(
    queue_id      BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    request_key   VARCHAR(100) NOT NULL UNIQUE,
    payload       JSON NOT NULL,
    status        VARCHAR(7) NOT NULL DEFAULT 'PENDING'
                  CHECK (status IN ('PENDING', 'DONE', 'FAILED')),
    created_at    DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    completed_at  DATETIME(6),
    error_message TEXT,
    INDEX report_refresh_poll_idx (status, created_at, queue_id)
) ENGINE=InnoDB;

INSERT INTO inventory_source (item_id, quantity) VALUES ('E101', 100), ('E102', 200);
INSERT INTO inventory_report (item_id, quantity) SELECT item_id, quantity FROM inventory_source;
```

#### 9.3.2. Create the Worker and Slot Wrapper

```sql
DELIMITER $$

CREATE PROCEDURE refresh_inventory_once()
worker: BEGIN
    DECLARE v_queue_id BIGINT DEFAULT NULL;
    DECLARE v_payload  JSON;
    DECLARE v_error    TEXT DEFAULT NULL;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_queue_id = NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT q.queue_id, q.payload
      INTO v_queue_id, v_payload
      FROM report_refresh_queue AS q
     WHERE q.status = 'PENDING'
     ORDER BY q.created_at, q.queue_id
     LIMIT 1
       FOR UPDATE SKIP LOCKED;

    IF v_queue_id IS NULL THEN
        ROLLBACK;
        LEAVE worker;
    END IF;

    SAVEPOINT refresh_work;

    BEGIN
        DECLARE EXIT HANDLER FOR SQLSTATE '45000'
        BEGIN
            GET STACKED DIAGNOSTICS CONDITION 1 v_error = MESSAGE_TEXT;
            ROLLBACK TO SAVEPOINT refresh_work;
        END;

        IF COALESCE(JSON_TYPE(JSON_EXTRACT(v_payload, '$.entity_ids')), '') <> 'ARRAY'
           OR JSON_LENGTH(v_payload, '$.entity_ids') = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'entity_ids must be a nonempty array';
        END IF;

        UPDATE inventory_report AS r
          JOIN inventory_source AS s ON s.item_id = r.item_id
          JOIN JSON_TABLE(
                   v_payload, '$.entity_ids[*]'
                   COLUMNS (item_id VARCHAR(30) PATH '$' ERROR ON ERROR)
               ) AS ids ON ids.item_id = s.item_id
           SET r.quantity = s.quantity;

        IF EXISTS (
            SELECT 1
              FROM JSON_TABLE(
                       v_payload, '$.entity_ids[*]'
                       COLUMNS (item_id VARCHAR(30) PATH '$' ERROR ON ERROR)
                   ) AS ids
              LEFT JOIN inventory_source AS s ON s.item_id = ids.item_id
              LEFT JOIN inventory_report AS r ON r.item_id = ids.item_id
             WHERE s.item_id IS NULL OR r.item_id IS NULL
        ) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'At least one item is missing from the source or reporting table';
        END IF;
    END;

    UPDATE report_refresh_queue
       SET status        = IF(v_error IS NULL, 'DONE', 'FAILED'),
           completed_at  = CURRENT_TIMESTAMP(6),
           error_message = v_error
     WHERE queue_id = v_queue_id;

    COMMIT;
END$$

CREATE PROCEDURE refresh_inventory_slot(IN p_slot INT)
BEGIN
    DECLARE v_lock_name VARCHAR(64);
    DECLARE v_acquired  INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_acquired = 1 THEN
            DO RELEASE_LOCK(v_lock_name);
        END IF;
        RESIGNAL;
    END;

    IF p_slot IS NULL OR p_slot NOT BETWEEN 1 AND 3 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Worker slot must be between 1 and 3';
    END IF;

    SET v_lock_name = CONCAT('inventory_refresh_', LEFT(SHA2(DATABASE(), 256), 32), '_', p_slot);
    SET v_acquired  = GET_LOCK(v_lock_name, 0);

    IF v_acquired IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Could not acquire the worker-slot lock';
    END IF;

    IF v_acquired = 1 THEN
        CALL refresh_inventory_once();
        DO RELEASE_LOCK(v_lock_name);
    END IF;
END$$

DELIMITER ;
```

#### 9.3.3. Schedule via MySQL Event Scheduler

```sql
SHOW VARIABLES LIKE 'event_scheduler';

CREATE EVENT inventory_refresh_1
    ON SCHEDULE EVERY 15 SECOND DISABLE
    DO CALL refresh_inventory_slot(1);

CREATE EVENT inventory_refresh_2
    ON SCHEDULE EVERY 15 SECOND DISABLE
    DO CALL refresh_inventory_slot(2);

CREATE EVENT inventory_refresh_3
    ON SCHEDULE EVERY 15 SECOND DISABLE
    DO CALL refresh_inventory_slot(3);

-- Enable Slot 1 after manual testing
ALTER EVENT inventory_refresh_1 ENABLE;

-- Scale up after overlap validation
-- ALTER EVENT inventory_refresh_2 ENABLE;
-- ALTER EVENT inventory_refresh_3 ENABLE;
```
---