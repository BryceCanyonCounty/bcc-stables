-- Alpha clean-install schema. One source for all Stables tables and catalog data.
-- CREATE IF NOT EXISTS makes repeated startup safe; no legacy conversions or drops.
local F=Stables.Feather
local D={}
Stables.Database=D
local tables={
    [=[CREATE TABLE IF NOT EXISTS `fs_character_stables` (
            `character_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `selected_horse_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,
            `revision` BIGINT UNSIGNED NOT NULL DEFAULT 0,
            PRIMARY KEY (`character_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS `fs_operations` (
            `operation_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `kind` VARCHAR(32) NOT NULL DEFAULT 'horse_purchase',
            `character_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `horse_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `quote_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `catalog_id` VARCHAR(64) NOT NULL,
            `catalog_revision` BIGINT UNSIGNED NOT NULL,
            `currency` VARCHAR(32) NOT NULL,
            `amount` BIGINT UNSIGNED NOT NULL,
            `wallet_account_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `sink_account_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `payment_key` VARCHAR(128) NOT NULL,
            `fingerprint` VARCHAR(768) NOT NULL,
            `state` VARCHAR(32) NOT NULL,
            `revision` BIGINT UNSIGNED NOT NULL,
            `payment_transaction_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,
            `refund_transaction_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,
            `record_json` LONGTEXT NOT NULL,
            `next_attempt_at` TIMESTAMP NULL,
            `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`operation_id`),
            UNIQUE KEY `fs_operation_horse` (`horse_id`),
            UNIQUE KEY `fs_payment_key` (`payment_key`),
            UNIQUE KEY `fs_payment_transaction` (`payment_transaction_id`),
            UNIQUE KEY `fs_refund_transaction` (`refund_transaction_id`),
            KEY `fs_operation_character` (`character_id`,`state`),
            KEY `fs_operation_retry` (`state`,`next_attempt_at`,`operation_id`),
            CHECK (`kind` = 'horse_purchase'),
            CHECK (`amount` BETWEEN 1 AND 9007199254740991),
            CHECK (`catalog_revision` BETWEEN 1 AND 9007199254740991),
            CHECK (`revision` <= 9007199254740991),
            CHECK (`state` IN ('reserved','payment_pending','paid','fulfilled','compensation_pending','refunded','cancelled','reconciliation_required')),
            CHECK (JSON_VALID(`record_json`))
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS `fs_horses` (
            `horse_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `owner_character_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `origin_operation_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `catalog_id` VARCHAR(64) NOT NULL,
            `catalog_revision` BIGINT UNSIGNED NOT NULL,
            `biological_state` VARCHAR(16) NOT NULL DEFAULT 'alive',
            `availability` VARCHAR(24) NOT NULL DEFAULT 'stored',
            `revision` BIGINT UNSIGNED NOT NULL DEFAULT 0,
            `acquired_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (`horse_id`),
            UNIQUE KEY `fs_horse_origin` (`origin_operation_id`),
            KEY `fs_horse_owner` (`owner_character_id`,`availability`),
            CONSTRAINT `fs_horse_operation` FOREIGN KEY (`origin_operation_id`) REFERENCES `fs_operations` (`operation_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS `fs_asset_registrations` (
            `operation_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `character_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `horse_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `request_id` VARCHAR(128) NOT NULL,
            `model_key` VARCHAR(100) NOT NULL,
            `fingerprint` VARCHAR(900) NOT NULL,
            `request_json` LONGTEXT NOT NULL,
            `state` VARCHAR(24) NOT NULL DEFAULT 'prepared',
            `asset_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,
            `asset_revision` BIGINT UNSIGNED NULL,
            `revision` BIGINT UNSIGNED NOT NULL DEFAULT 0,
            `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`operation_id`),
            UNIQUE KEY `fs_asset_request` (`request_id`),
            UNIQUE KEY `fs_asset_local_horse` (`horse_id`),
            UNIQUE KEY `fs_asset_identity` (`asset_id`),
            CONSTRAINT `fs_asset_operation` FOREIGN KEY (`operation_id`) REFERENCES `fs_operations` (`operation_id`),
            CHECK (`state` IN ('prepared','submitted','linked')),
            CHECK (`revision` <= 9007199254740991),
            CHECK ((`state` = 'linked' AND `asset_id` IS NOT NULL AND `asset_revision` IS NOT NULL AND `asset_revision` >= 1)
                OR (`state` <> 'linked' AND `asset_id` IS NULL AND `asset_revision` IS NULL)),
            CHECK (JSON_VALID(`request_json`))
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS `fs_call_leases` (
            `generation_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `character_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `horse_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `operation_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `asset_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `model_key` VARCHAR(100) NOT NULL,
            `session_id` VARCHAR(128) NOT NULL,
            `source_id` INT UNSIGNED NOT NULL,
            `selection_revision` BIGINT UNSIGNED NOT NULL,
            `process_epoch` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `observer_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,
            `network_id` INT UNSIGNED NULL,
            `reason` VARCHAR(48) NULL,
            `recovered_epoch` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,
            `recovery_prior_revision` INT UNSIGNED NULL,
            `recovery_prior_reason` VARCHAR(48) NULL,
            `state` VARCHAR(32) NOT NULL DEFAULT 'prepared',
            `revision` BIGINT UNSIGNED NOT NULL DEFAULT 0,
            `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`generation_id`),
            KEY `fs_call_horse_state` (`horse_id`,`state`), KEY `fs_call_character` (`character_id`,`state`),
            CONSTRAINT `fs_call_operation` FOREIGN KEY (`operation_id`) REFERENCES `fs_operations` (`operation_id`),
            CONSTRAINT `fs_call_horse` FOREIGN KEY (`horse_id`) REFERENCES `fs_horses` (`horse_id`),
            CHECK ((`observer_id` IS NULL AND `network_id` IS NULL) OR
                (`observer_id` IS NOT NULL AND `network_id` BETWEEN 1 AND 2147483647)),
            CHECK (`recovered_epoch` IS NULL OR (`recovered_epoch` <> `process_epoch` AND `state`='released' AND `revision`=5)),
            CHECK (`state` IN ('prepared','submitting','active','cleanup_pending','released','reconciliation_required')),
            CHECK (`selection_revision` <= 9007199254740991), CHECK (`revision` <= 9007199254740991)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS `fs_call_slots` (
            `character_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `horse_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `generation_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            PRIMARY KEY (`character_id`), UNIQUE KEY `fs_call_slot_horse` (`horse_id`),
            UNIQUE KEY `fs_call_slot_generation` (`generation_id`),
            CONSTRAINT `fs_call_slot_lease` FOREIGN KEY (`generation_id`) REFERENCES `fs_call_leases` (`generation_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS `fs_horse_condition` (
            `horse_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `health_core` TINYINT UNSIGNED NOT NULL,
            `stamina_core` TINYINT UNSIGNED NOT NULL,
            `policy_revision` INT UNSIGNED NOT NULL,
            `revision` BIGINT UNSIGNED NOT NULL,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`horse_id`),
            CONSTRAINT `fs_condition_horse` FOREIGN KEY (`horse_id`) REFERENCES `fs_horses` (`horse_id`),
            CHECK (`health_core` <= 100 AND `stamina_core` <= 100),
            CHECK (`policy_revision` > 0), CHECK (`revision` <= 9007199254740991)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS `fs_care_operations` (
            `operation_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `horse_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `character_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
            `fingerprint` VARCHAR(700) NOT NULL,
            `record_json` LONGTEXT NOT NULL,
            `state` VARCHAR(32) NOT NULL,
            `revision` BIGINT UNSIGNED NOT NULL,
            `condition_revision` BIGINT UNSIGNED NULL,
            `pending_horse_id` CHAR(36) CHARACTER SET ascii COLLATE ascii_bin
                GENERATED ALWAYS AS (CASE WHEN `state` NOT IN ('applied','cancelled') THEN RTRIM(`horse_id`) ELSE NULL END) STORED,
            `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (`operation_id`), KEY `fs_care_character_state` (`character_id`,`state`),
            UNIQUE KEY `fs_care_pending_horse` (`pending_horse_id`),
            UNIQUE KEY `fs_care_horse_revision` (`horse_id`,`condition_revision`),
            KEY `fs_care_horse_state` (`horse_id`,`state`),
            CONSTRAINT `fs_care_horse` FOREIGN KEY (`horse_id`) REFERENCES `fs_horses` (`horse_id`),
            CHECK (`state` IN ('prepared','consumed_effect_pending','applied','cancelled')),
            CHECK (`revision` <= 2)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS fs_tack_orders (
    operation_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL PRIMARY KEY,
    character_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    state ENUM('reserved','payment_pending','paid','fulfilled','cancelled') NOT NULL,
    record_json LONGTEXT NOT NULL,
    payment_transaction_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,
    instance_id BIGINT UNSIGNED NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE KEY fs_tack_payment (payment_transaction_id),
    UNIQUE KEY fs_tack_instance (instance_id),
    KEY fs_tack_recovery (state,updated_at),
    KEY fs_tack_character (character_id,state)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS fs_tack_sales (
    operation_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL PRIMARY KEY,
    character_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    state ENUM('quoted','retiring','paying','sold','cancelled') NOT NULL,
    record_json LONGTEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY fs_tack_sales_recovery(state,updated_at), KEY fs_tack_sales_character(character_id,state)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS fs_tack_trades (
    operation_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL PRIMARY KEY,
    seller_character_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    buyer_character_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    state VARCHAR(24) NOT NULL,
    record_json LONGTEXT NOT NULL,
    payment_transaction_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY fs_tack_trade_seller(seller_character_id,state),
    KEY fs_tack_trade_buyer(buyer_character_id,state),
    KEY fs_tack_trade_recovery(state,updated_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS fs_horse_bonding (
    horse_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL PRIMARY KEY,
    xp BIGINT UNSIGNED NOT NULL DEFAULT 0,
    revision BIGINT UNSIGNED NOT NULL DEFAULT 0,
    training_json LONGTEXT NULL,
    travel_generation CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,
    travel_sequence BIGINT UNSIGNED NOT NULL DEFAULT 0,
    last_feed_at BIGINT UNSIGNED NOT NULL DEFAULT 0,
    last_brush_at BIGINT UNSIGNED NOT NULL DEFAULT 0,
    last_drink_at BIGINT UNSIGNED NOT NULL DEFAULT 0,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS fs_horse_sales (
    operation_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL PRIMARY KEY,
    character_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    horse_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    state VARCHAR(24) NOT NULL,
    record_json LONGTEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY fs_horse_sales_recovery(state,updated_at),
    KEY fs_horse_sales_horse(horse_id,state)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS fs_horse_trades (
    operation_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL PRIMARY KEY,
    horse_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    seller_character_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    buyer_character_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    state VARCHAR(24) NOT NULL,
    record_json LONGTEXT NOT NULL,
    payment_transaction_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    KEY fs_horse_trade_recovery(state,updated_at),
    KEY fs_horse_trade_buyer(buyer_character_id,state),
    KEY fs_horse_trade_seller(seller_character_id,state),
    KEY fs_horse_trade_horse(horse_id,state)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin]=],
    [=[CREATE TABLE IF NOT EXISTS fs_training_sessions (
    operation_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL PRIMARY KEY,
    character_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    horse_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    state VARCHAR(24) NOT NULL,
    training_day CHAR(10) NOT NULL,
    earned_xp INT UNSIGNED NOT NULL DEFAULT 0,
    payment_transaction_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,
    record_json LONGTEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    KEY fs_training_character_state(character_id,state),
    KEY fs_training_horse_day(horse_id,training_day,state)
) ENGINE=InnoDB]=],
}
local items={
    {name="horsebrush",displayName="Horse Brush",description="A brush used for grooming horses.",maxQuantity=5,maxStackSize=1,weight=0.5,usable=true,instanceMode="stack",category="Stables"},
    {name="consumable_haycube",displayName="Haycube",description="A compact cube of hay.",maxQuantity=10,maxStackSize=10,weight=0.25,usable=true,instanceMode="stack",category="Stables"},
    {name="consumable_carrots",displayName="Carrots",description="Carrots for feeding horses.",maxQuantity=10,maxStackSize=10,weight=0.2,usable=true,instanceMode="stack",category="Stables"},
    {name="consumable_apple",displayName="Apple",description="An apple for feeding horses.",maxQuantity=10,maxStackSize=10,weight=0.2,usable=true,instanceMode="stack",category="Stables"},
    {name="oil_lantern",displayName="Oil Lantern",description="A portable light source.",maxQuantity=1,maxStackSize=1,weight=1.0,usable=false,instanceMode="stack",category="Stables"},
    {name="consumable_horse_reviver",displayName="Horse Reviver",description="Curative compound for an injured horse.",maxQuantity=3,maxStackSize=3,weight=0.5,usable=true,instanceMode="stack",category="Stables"},
    {name="diamond",displayName="Diamond",description="A precious gemstone.",maxQuantity=20,maxStackSize=10,weight=0.05,usable=false,instanceMode="stack",category="Stables"},
    {name="horse_saddle",displayName="Horse Saddle",description="A saddle owned by your character.",maxQuantity=50,maxStackSize=1,weight=1.0,usable=false,instanceMode="unique",category="Stables"},
    {name="horse_saddlecloth",displayName="Saddlecloth",description="A saddlecloth owned by your character.",maxQuantity=50,maxStackSize=1,weight=0.25,usable=false,instanceMode="unique",category="Stables"},
    {name="horse_stirrups",displayName="Stirrups",description="Stirrups owned by your character.",maxQuantity=50,maxStackSize=1,weight=0.5,usable=false,instanceMode="unique",category="Stables"},
    {name="horse_saddle_horn",displayName="Saddle Horn",description="A saddle horn owned by your character.",maxQuantity=50,maxStackSize=1,weight=0.25,usable=false,instanceMode="unique",category="Stables"},
    {name="horse_saddlebag",displayName="Saddlebag",description="Saddlebags owned by your character.",maxQuantity=50,maxStackSize=1,weight=0.5,usable=false,instanceMode="unique",category="Stables"},
    {name="horse_bedroll",displayName="Bedroll",description="Bedrolls owned by your character.",maxQuantity=50,maxStackSize=1,weight=0.5,usable=false,instanceMode="unique",category="Stables"},
    {name="horse_bridle",displayName="Bridle",description="Bridles owned by your character.",maxQuantity=50,maxStackSize=1,weight=0.25,usable=false,instanceMode="unique",category="Stables"},
    {name="horse_holster",displayName="Holster",description="Holsters owned by your character.",maxQuantity=50,maxStackSize=1,weight=0.25,usable=false,instanceMode="unique",category="Stables"},
    {name="horse_horseshoes",displayName="Horseshoe",description="Horseshoes owned by your character.",maxQuantity=50,maxStackSize=1,weight=0.5,usable=false,instanceMode="unique",category="Stables"},
    {name="horse_mask",displayName="Mask",description="Masks owned by your character.",maxQuantity=50,maxStackSize=1,weight=0.25,usable=false,instanceMode="unique",category="Stables"},
    {name="horse_mane",displayName="Mane",description="Manes owned by your character.",maxQuantity=50,maxStackSize=1,weight=0.1,usable=false,instanceMode="unique",category="Stables"},
    {name="horse_tail",displayName="Tail",description="Tails owned by your character.",maxQuantity=50,maxStackSize=1,weight=0.1,usable=false,instanceMode="unique",category="Stables"},
    {name="horse_mustache",displayName="Mustache",description="Mustaches owned by your character.",maxQuantity=50,maxStackSize=1,weight=0.1,usable=false,instanceMode="unique",category="Stables"},
}

function D.Start()
    local ready=F.Call('feather-inventory','AwaitReady',15000)
    if not ready.ok then return ready end
    local step='create tables'
    local ok,result=pcall(function()
        for _,sql in ipairs(tables) do
            step='create '..assert(sql:match('^CREATE TABLE IF NOT EXISTS `?(fs_[a-z_]+)'))
            DB.exec(sql)
        end
        step='install item definitions'
        local seeded=F.Call('feather-inventory','EnsureItemDefinitions',{items=items})
        if not seeded.ok then return seeded end
        return F.Ok({schemaVersion=1,tables=#tables,itemDefinitions=#items})
    end)
    if not ok then
        print(('[bcc-stables] database installation failed (%s): %s'):format(step,tostring(result)))
        return F.Error('database_install_failed','Stables database installation failed; startup remains disabled.')
    end
    return result
end
