USE [PBOption];
GO

-- Idempotent upsert of all sequential RuleIdx 1..20 (ControlServer indexes m_aRuleData[RuleIdx])
MERGE INTO dbo.MapRule AS target
USING (VALUES
    (1,  N'Deathmatch',    1,  0, 0, 1, 0, 1,  0,  N'Team Deathmatch'),
    (2,  N'Bomb Mission',  2,  0, 0, 1, 1, 12, 0,  N'Bomb Mission'),
    (3,  N'Destroy',       3,  0, 0, 1, 1, 17, 0,  N'Destroy'),
    (4,  N'Annihilation',  4,  0, 0, 1, 1, 1,  0,  N'Elimination'),
    (5,  N'Tutorial',      10, 0, 0, 0, 0, 57, 0,  N'Tutorial'),
    (6,  N'Defense',       5,  0, 0, 1, 1, 52, 0,  N'Defense'),
    (7,  N'Dino Escape',   7,  0, 0, 0, 1, 53, 0,  N'Boss Battle (Escape)'),
    (8,  N'Cross Counter', 12, 0, 0, 0, 1, 54, 0,  N'Cross Counter'),
    (9,  N'Convoy',        13, 0, 0, 0, 1, 40, 0,  N'Convoy Mode'),
    (10, N'AI Challenge',  1,  0, 1, 0, 0, 1,  0,  N'AI Mode (Challenge)'),
    (11, N'AI DieHard',    1,  0, 2, 0, 0, 1,  0,  N'AI Mode (DieHard)'),
    (12, N'AI Madness',    1,  0, 3, 0, 0, 1,  0,  N'AI Mode (Madness)'),
    (13, N'Head Hunter',   1,  0, 0, 0, 0, 1,  32, N'Head Hunter'),
    (14, N'Chaos Mode',    1,  0, 0, 0, 0, 1,  80, N'Chaos Mode'),
    (15, N'Space Mode',    1,  0, 0, 0, 0, 1,  8,  N'Space Mode'),
    (16, N'Sniper Mode',   1,  3, 0, 1, 0, 1,  0,  N'Sniper Mode'),
    (17, N'Shotgun Mode',  1,  4, 0, 1, 0, 1,  0,  N'Shotgun Mode'),
    (18, N'Knuckle Mode',  1,  7, 0, 0, 0, 1,  0,  N'Knuckle Mode'),
    (19, N'Pistol Mode',   1,  6, 0, 0, 0, 1,  0,  N'Pistol Mode'),
    (20, N'RPG Mode',      1,  8, 0, 0, 0, 1,  0,  N'RPG Mode')
) AS src (RuleIdx, RuleName, StageMode, WeaponRestriction, AIUse, ClanMatch, AtkDefChange, DefaultStage, MinorRules, RuleLabel)
ON target.RuleIdx = src.RuleIdx
WHEN MATCHED THEN
    UPDATE SET
        RuleName          = src.RuleName,
        StageMode         = src.StageMode,
        WeaponRestriction = src.WeaponRestriction,
        AIUse             = src.AIUse,
        ClanMatch         = src.ClanMatch,
        AtkDefChange      = src.AtkDefChange,
        DefaultStage      = src.DefaultStage,
        MinorRules        = src.MinorRules,
        RuleLabel         = src.RuleLabel
WHEN NOT MATCHED THEN
    INSERT (RuleIdx, RuleName, StageMode, WeaponRestriction, AIUse, ClanMatch, AtkDefChange, DefaultStage, MinorRules, RuleLabel)
    VALUES (src.RuleIdx, src.RuleName, src.StageMode, src.WeaponRestriction, src.AIUse, src.ClanMatch, src.AtkDefChange, src.DefaultStage, src.MinorRules, src.RuleLabel);
GO

-- Ensure all StageUID 1..57 exist in dbo.MapStage
MERGE INTO dbo.MapStage AS target
USING (VALUES
    (1,  N'Port Akaba',       N'PORT_AKABA',       1),
    (2,  N'Red Rock',         N'RED_ROCK',         2),
    (3,  N'Library',          N'LIBRARY',          3),
    (4,  N'MStation',         N'MSTATION',         4),
    (5,  N'Midnight Zone',    N'MIDNIGHT_ZONE',    5),
    (6,  N'Uptown',           N'UPTOWN',           6),
    (7,  N'Burning Hall',     N'BURNINGHALL',      7),
    (8,  N'DSquad',           N'DSQUAD',           8),
    (9,  N'Crackdown',        N'CRACKDOWN',        9),
    (10, N'Saint Mansion',    N'SAINTMANSION',    10),
    (11, N'Eastern Road',     N'EASTERNROAD',     11),
    (12, N'Downtown',         N'DOWNTOWN',        12),
    (13, N'Luxville',         N'LUXVILLE',        13),
    (14, N'Blow City',        N'BLOWCITY',        14),
    (15, N'Stormtube',        N'STORMTUBE',       15),
    (16, N'Giran2',           N'GIRAN2',          16),
    (17, N'Breakdown',        N'BREAKDOWN',       17),
    (18, N'Training Camp',    N'TRAININGCAMP',    18),
    (19, N'Sentry Base',      N'SENTRYBASE',      19),
    (20, N'Desert Camp',      N'DESERTCAMP',      20),
    (21, N'Kick Point',       N'KICKPOINT',       21),
    (22, N'Face Rock',        N'FACEROCK',        22),
    (23, N'Supply Base',      N'SUPPLYBASE',      23),
    (24, N'Sandstorm',        N'SANDSTORM',       24),
    (25, N'Shopping Center',  N'SHOPPINGCENTER',  25),
    (26, N'Safari',           N'SAFARI',          26),
    (27, N'Dragon Alley',     N'DRAGONALLEY',     27),
    (28, N'Machu Picchu',     N'MACHUPICHU',      28),
    (29, N'Two Towers',       N'TWOTOWERS',       29),
    (30, N'Angkor',           N'ANGKOR',          30),
    (31, N'Ghost Town',       N'GHOSTTOWN',       31),
    (32, N'Grand Bazaar',     N'GRANDBAZAAR',     32),
    (33, N'Under23',          N'UNDER23',         33),
    (34, N'Taipei City Mall', N'TAIPEICITYMALL',  34),
    (35, N'Safari2',          N'SAFARI2',         35),
    (36, N'Metro',            N'METRO',           36),
    (37, N'Rush Hour',        N'RUSHHOUR',        37),
    (38, N'Cargo Port',       N'CARGOPORT',       38),
    (39, N'Black Mamba',      N'BLACKMAMBA',      39),
    (40, N'Holiday',          N'HOLIDAY',         40),
    (41, N'West Station',     N'WESTSTATION',     41),
    (42, N'House Museum',     N'HOUSEMUSEUM',     42),
    (43, N'Outpost',          N'OUTPOST',         43),
    (44, N'Hospital',         N'HOSPITAL',        44),
    (45, N'Downtown2',        N'DOWNTOWN2',       45),
    (46, N'Cargo Ship',       N'CARGOSHIP',       46),
    (47, N'Airport',          N'AIRPORT',         47),
    (48, N'Safe House',       N'SAFEHOUSE',       48),
    (49, N'Hard Rock',        N'HARDROCK',        49),
    (50, N'Giran',            N'GIRAN',           50),
    (51, N'Helispot',         N'HELISPOT',        51),
    (52, N'Black Panther',    N'BLACKPANTHER',    52),
    (53, N'Breeding Nest',    N'BREEDING_NEST',   53),
    (54, N'DUptown',          N'DUPTOWN',         54),
    (55, N'Dino Breakdown',   N'DINOBREAKDOWN',   55),
    (56, N'Dino Lab',         N'DINOLAB',         56),
    (57, N'Tutorial',         N'TUTORIAL',        57)
) AS src (StageUID, StageName, CodeName, Priority)
ON target.StageUID = src.StageUID
WHEN NOT MATCHED THEN
    INSERT (StageUID, StageName, CodeName, Priority)
    VALUES (src.StageUID, src.StageName, src.CodeName, src.Priority);
GO

-- Idempotent upsert of stage matchings for all 20 modes
MERGE INTO dbo.MapRuleStageMatching AS target
USING (VALUES
    -- 1: Team Deathmatch (Default: 1 Port Akaba)
    (1, 1,  16, 0, 0, 1), (1, 2,  16, 0, 0, 1), (1, 3,  16, 0, 0, 1), (1, 4,  16, 0, 0, 1),
    (1, 5,  16, 0, 0, 1), (1, 6,  16, 0, 0, 1), (1, 7,  16, 0, 0, 1), (1, 8,  16, 0, 0, 1),
    (1, 9,  16, 0, 0, 1), (1, 10, 16, 0, 0, 1), (1, 11, 16, 0, 0, 1), (1, 12, 16, 0, 0, 1),
    (1, 13, 16, 0, 0, 1), (1, 18, 16, 0, 0, 1), (1, 19, 16, 0, 0, 1), (1, 20, 16, 0, 0, 1),
    (1, 21, 16, 0, 0, 1), (1, 22, 16, 0, 0, 1), (1, 25, 16, 0, 0, 1), (1, 26, 16, 0, 0, 1),
    (1, 27, 16, 0, 0, 1), (1, 28, 16, 0, 0, 1), (1, 29, 16, 0, 0, 1), (1, 30, 16, 0, 0, 1),
    (1, 31, 16, 0, 0, 1), (1, 32, 16, 0, 0, 1), (1, 33, 16, 0, 0, 1), (1, 34, 16, 0, 0, 1),
    (1, 35, 16, 0, 0, 1), (1, 36, 16, 0, 0, 1), (1, 37, 16, 0, 0, 1), (1, 38, 16, 0, 0, 1),
    (1, 39, 16, 0, 0, 1), (1, 41, 16, 0, 0, 1), (1, 42, 16, 0, 0, 1),
    -- 2: Bomb Mission (Default: 12 Downtown)
    (2, 12, 16, 0, 0, 1), (2, 13, 16, 0, 0, 1), (2, 14, 16, 0, 0, 1), (2, 15, 16, 0, 0, 1),
    (2, 23, 16, 0, 0, 1), (2, 24, 16, 0, 0, 1), (2, 43, 16, 0, 0, 1), (2, 44, 16, 0, 0, 1),
    (2, 45, 16, 0, 0, 1), (2, 46, 16, 0, 0, 1), (2, 47, 16, 0, 0, 1), (2, 48, 16, 0, 0, 1),
    (2, 49, 16, 0, 0, 1),
    -- 3: Destroy (Default: 17 Breakdown)
    (3, 16, 16, 0, 0, 1), (3, 17, 16, 0, 0, 1), (3, 50, 16, 0, 0, 1), (3, 51, 16, 0, 0, 1),
    -- 4: Elimination / Annihilation (Default: 1 Port Akaba)
    (4, 1,  16, 0, 0, 1), (4, 2,  16, 0, 0, 1), (4, 3,  16, 0, 0, 1), (4, 4,  16, 0, 0, 1),
    (4, 7,  16, 0, 0, 1), (4, 9,  16, 0, 0, 1), (4, 12, 16, 0, 0, 1), (4, 13, 16, 0, 0, 1),
    (4, 14, 16, 0, 0, 1), (4, 15, 16, 0, 0, 1), (4, 18, 16, 0, 0, 1), (4, 20, 16, 0, 0, 1),
    (4, 23, 16, 0, 0, 1), (4, 24, 16, 0, 0, 1),
    -- 5: Tutorial (Default: 57 Tutorial)
    (5, 57,  1, 0, 0, 1),
    -- 6: Defense (Default: 52 Black Panther)
    (6, 52, 16, 0, 0, 1),
    -- 7: Boss Battle / Dino Escape (Default: 53 Breeding Nest)
    (7, 53, 16, 0, 0, 1), (7, 55, 16, 0, 0, 1), (7, 56, 16, 0, 0, 1),
    -- 8: Cross Counter (Default: 54 DUptown)
    (8, 53, 16, 0, 0, 1), (8, 54, 16, 0, 0, 1), (8, 55, 16, 0, 0, 1), (8, 56, 16, 0, 0, 1),
    -- 9: Convoy Mode (Default: 40 Holiday)
    (9, 38, 16, 0, 0, 1), (9, 40, 16, 0, 0, 1),
    -- 10: AI Mode - Challenge (Default: 1 Port Akaba)
    (10, 1,  16, 0, 0, 1), (10, 2,  16, 0, 0, 1), (10, 3,  16, 0, 0, 1), (10, 4,  16, 0, 0, 1),
    (10, 5,  16, 0, 0, 1), (10, 6,  16, 0, 0, 1), (10, 7,  16, 0, 0, 1), (10, 9,  16, 0, 0, 1),
    (10, 10, 16, 0, 0, 1), (10, 11, 16, 0, 0, 1), (10, 18, 16, 0, 0, 1), (10, 20, 16, 0, 0, 1),
    (10, 22, 16, 0, 0, 1), (10, 25, 16, 0, 0, 1), (10, 27, 16, 0, 0, 1), (10, 28, 16, 0, 0, 1),
    (10, 36, 16, 0, 0, 1), (10, 37, 16, 0, 0, 1),
    -- 11: AI Mode - DieHard (Default: 1 Port Akaba)
    (11, 1,  16, 0, 0, 1), (11, 2,  16, 0, 0, 1), (11, 3,  16, 0, 0, 1), (11, 4,  16, 0, 0, 1),
    (11, 7,  16, 0, 0, 1), (11, 9,  16, 0, 0, 1), (11, 10, 16, 0, 0, 1), (11, 18, 16, 0, 0, 1),
    (11, 20, 16, 0, 0, 1),
    -- 12: AI Mode - Madness (Default: 1 Port Akaba)
    (12, 1,  16, 0, 0, 1), (12, 3,  16, 0, 0, 1), (12, 7,  16, 0, 0, 1), (12, 10, 16, 0, 0, 1),
    (12, 44, 16, 0, 0, 1),
    -- 13: Head Hunter (Default: 1 Port Akaba)
    (13, 1,  16, 0, 0, 1), (13, 2,  16, 0, 0, 1), (13, 3,  16, 0, 0, 1), (13, 4,  16, 0, 0, 1),
    (13, 6,  16, 0, 0, 1), (13, 7,  16, 0, 0, 1), (13, 9,  16, 0, 0, 1), (13, 10, 16, 0, 0, 1),
    (13, 18, 16, 0, 0, 1), (13, 20, 16, 0, 0, 1), (13, 25, 16, 0, 0, 1), (13, 29, 16, 0, 0, 1),
    -- 14: Chaos Mode (Default: 1 Port Akaba)
    (14, 1,  16, 0, 0, 1), (14, 2,  16, 0, 0, 1), (14, 3,  16, 0, 0, 1), (14, 4,  16, 0, 0, 1),
    (14, 7,  16, 0, 0, 1), (14, 9,  16, 0, 0, 1), (14, 10, 16, 0, 0, 1), (14, 12, 16, 0, 0, 1),
    (14, 13, 16, 0, 0, 1), (14, 18, 16, 0, 0, 1), (14, 20, 16, 0, 0, 1),
    -- 15: Space Mode (Default: 1 Port Akaba)
    (15, 1,  16, 0, 0, 1), (15, 2,  16, 0, 0, 1), (15, 4,  16, 0, 0, 1), (15, 7,  16, 0, 0, 1),
    (15, 10, 16, 0, 0, 1), (15, 18, 16, 0, 0, 1), (15, 29, 16, 0, 0, 1),
    -- 16: Sniper Mode (Default: 1 Port Akaba)
    (16, 1,  16, 0, 0, 1), (16, 2,  16, 0, 0, 1), (16, 3,  16, 0, 0, 1), (16, 4,  16, 0, 0, 1),
    (16, 6,  16, 0, 0, 1), (16, 7,  16, 0, 0, 1), (16, 10, 16, 0, 0, 1), (16, 11, 16, 0, 0, 1),
    (16, 12, 16, 0, 0, 1), (16, 13, 16, 0, 0, 1), (16, 18, 16, 0, 0, 1), (16, 20, 16, 0, 0, 1),
    (16, 22, 16, 0, 0, 1), (16, 24, 16, 0, 0, 1), (16, 29, 16, 0, 0, 1),
    -- 17: Shotgun Mode (Default: 1 Port Akaba)
    (17, 1,  16, 0, 0, 1), (17, 2,  16, 0, 0, 1), (17, 3,  16, 0, 0, 1), (17, 4,  16, 0, 0, 1),
    (17, 5,  16, 0, 0, 1), (17, 7,  16, 0, 0, 1), (17, 9,  16, 0, 0, 1), (17, 10, 16, 0, 0, 1),
    (17, 12, 16, 0, 0, 1), (17, 13, 16, 0, 0, 1), (17, 18, 16, 0, 0, 1), (17, 25, 16, 0, 0, 1),
    (17, 36, 16, 0, 0, 1),
    -- 18: Knuckle Mode (Default: 1 Port Akaba)
    (18, 1,  16, 0, 0, 1), (18, 2,  16, 0, 0, 1), (18, 3,  16, 0, 0, 1), (18, 4,  16, 0, 0, 1),
    (18, 7,  16, 0, 0, 1), (18, 9,  16, 0, 0, 1), (18, 10, 16, 0, 0, 1), (18, 18, 16, 0, 0, 1),
    (18, 21, 16, 0, 0, 1), (18, 29, 16, 0, 0, 1),
    -- 19: Pistol Mode (Default: 1 Port Akaba)
    (19, 1,  16, 0, 0, 1), (19, 2,  16, 0, 0, 1), (19, 3,  16, 0, 0, 1), (19, 4,  16, 0, 0, 1),
    (19, 7,  16, 0, 0, 1), (19, 9,  16, 0, 0, 1), (19, 10, 16, 0, 0, 1), (19, 12, 16, 0, 0, 1),
    (19, 13, 16, 0, 0, 1), (19, 18, 16, 0, 0, 1),
    -- 20: RPG Mode (Default: 1 Port Akaba)
    (20, 1,  16, 0, 0, 1), (20, 2,  16, 0, 0, 1), (20, 4,  16, 0, 0, 1), (20, 6,  16, 0, 0, 1),
    (20, 7,  16, 0, 0, 1), (20, 10, 16, 0, 0, 1), (20, 11, 16, 0, 0, 1), (20, 18, 16, 0, 0, 1),
    (20, 20, 16, 0, 0, 1), (20, 29, 16, 0, 0, 1)
) AS src (RuleIdx, StageUID, MaxPerson, Event, Mark, IsOpen)
ON target.RuleIdx = src.RuleIdx AND target.StageUID = src.StageUID
WHEN MATCHED THEN
    UPDATE SET
        MaxPerson = src.MaxPerson,
        Event     = src.Event,
        Mark      = src.Mark,
        IsOpen    = src.IsOpen
WHEN NOT MATCHED THEN
    INSERT (RuleIdx, StageUID, MaxPerson, Event, Mark, IsOpen)
    VALUES (src.RuleIdx, src.StageUID, src.MaxPerson, src.Event, src.Mark, src.IsOpen);
GO
