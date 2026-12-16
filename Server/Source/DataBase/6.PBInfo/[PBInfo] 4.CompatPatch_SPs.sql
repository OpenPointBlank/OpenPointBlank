USE [PBInfo]
GO

/* ============================================================================
   Compatibility Patch for PBInfo (2015-02 SQL schema -> 2016 GameServer Source)
   - Ensures TEnv0..TEnv9 user environment/keybind tables exist
   - Creates usp_Environment_sel_Envdefault, usp_Environment_sel,
     usp_Environment_ins_UID, and usp_Environment_ins expected by
     GameServer (Server/Source/Game/Game/DataBase.cpp)
   - Safe to re-run (idempotent)
   ============================================================================ */

-------------------------------------------------------------------------------
-- 1. Ensure TEnv0..TEnv9 tables exist
-------------------------------------------------------------------------------
DECLARE @envIdx INT = 0, @envTbl NVARCHAR(32), @envSql NVARCHAR(MAX);
WHILE @envIdx < 10
BEGIN
    SET @envTbl = N'TEnv' + CAST(@envIdx AS NCHAR(1));
    IF OBJECT_ID(N'dbo.' + @envTbl, N'U') IS NULL
    BEGIN
        SET @envSql = N'
            CREATE TABLE dbo.' + @envTbl + N' (
                [UID]        BIGINT        NOT NULL CONSTRAINT PK_' + @envTbl + N' PRIMARY KEY,
                [Envdefault] TINYINT       NOT NULL CONSTRAINT DF_' + @envTbl + N'_Envdefault DEFAULT(1),
                [EnvBasic]   BINARY(32)    NULL,
                [Envkey]     BINARY(350)   NULL,
                [macrochat0] NVARCHAR(256) NULL,
                [macrochat1] NVARCHAR(256) NULL,
                [macrochat2] NVARCHAR(256) NULL,
                [macrochat3] NVARCHAR(256) NULL,
                [macrochat4] NVARCHAR(256) NULL
            );';
        EXEC sp_executesql @envSql;
    END
    SET @envIdx = @envIdx + 1;
END
GO

-------------------------------------------------------------------------------
-- 2. usp_Environment_sel_Envdefault (@i32TableIdx, @i64UID)
-------------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.usp_Environment_sel_Envdefault', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_Environment_sel_Envdefault;
GO
CREATE PROCEDURE dbo.usp_Environment_sel_Envdefault
    @i32TableIdx INT,
    @i64UID      BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @idx INT = ABS(@i32TableIdx) % 10;
    DECLARE @sql NVARCHAR(512) =
        N'SELECT Envdefault FROM dbo.TEnv' + CAST(@idx AS NCHAR(1)) + N' WHERE [UID] = @i64UID;';
    EXEC sp_executesql @sql, N'@i64UID BIGINT', @i64UID = @i64UID;
END
GO

-------------------------------------------------------------------------------
-- 3. usp_Environment_ins_UID (@i32TableIdx, @i64UID)
-------------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.usp_Environment_ins_UID', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_Environment_ins_UID;
GO
CREATE PROCEDURE dbo.usp_Environment_ins_UID
    @i32TableIdx INT,
    @i64UID      BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @idx INT = ABS(@i32TableIdx) % 10;
        DECLARE @tbl NVARCHAR(32) = N'dbo.TEnv' + CAST(@idx AS NCHAR(1));
        DECLARE @sql NVARCHAR(512) = N'
            IF NOT EXISTS (SELECT 1 FROM ' + @tbl + N' WHERE [UID] = @i64UID)
            BEGIN
                INSERT INTO ' + @tbl + N' ([UID], [Envdefault]) VALUES (@i64UID, 1);
            END';
        EXEC sp_executesql @sql, N'@i64UID BIGINT', @i64UID = @i64UID;
        SELECT 1 AS Result;
    END TRY
    BEGIN CATCH
        SELECT 0 AS Result;
    END CATCH
END
GO

-------------------------------------------------------------------------------
-- 4. usp_Environment_sel (@i32TableIdx, @i64UID)
-------------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.usp_Environment_sel', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_Environment_sel;
GO
CREATE PROCEDURE dbo.usp_Environment_sel
    @i32TableIdx INT,
    @i64UID      BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @idx INT = ABS(@i32TableIdx) % 10;
    DECLARE @sql NVARCHAR(1024) = N'
        SELECT
            ISNULL(EnvBasic,   CAST(0 AS BINARY(32)))  AS EnvBasic,
            ISNULL(Envkey,     CAST(0 AS BINARY(350))) AS Envkey,
            ISNULL(macrochat0, N'''')                  AS macrochat0,
            ISNULL(macrochat1, N'''')                  AS macrochat1,
            ISNULL(macrochat2, N'''')                  AS macrochat2,
            ISNULL(macrochat3, N'''')                  AS macrochat3,
            ISNULL(macrochat4, N'''')                  AS macrochat4
        FROM dbo.TEnv' + CAST(@idx AS NCHAR(1)) + N'
        WHERE [UID] = @i64UID;';
    EXEC sp_executesql @sql, N'@i64UID BIGINT', @i64UID = @i64UID;
END
GO

-------------------------------------------------------------------------------
-- 5. usp_Environment_ins (@i64UID, @ui8Envdefault, [optional binary/macros])
-------------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.usp_Environment_ins', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_Environment_ins;
GO
CREATE PROCEDURE dbo.usp_Environment_ins
    @i64UID        BIGINT,
    @ui8Envdefault TINYINT,
    @strEnvBasic   VARCHAR(256)  = NULL,
    @strEnvkey     VARCHAR(1024) = NULL,
    @strMacrochat0 NVARCHAR(256) = NULL,
    @strMacrochat1 NVARCHAR(256) = NULL,
    @strMacrochat2 NVARCHAR(256) = NULL,
    @strMacrochat3 NVARCHAR(256) = NULL,
    @strMacrochat4 NVARCHAR(256) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @idx INT = ABS(@i64UID) % 10;
        DECLARE @tbl NVARCHAR(32) = N'dbo.TEnv' + CAST(@idx AS NCHAR(1));
        DECLARE @binBasic BINARY(32)  = NULL;
        DECLARE @binKey   BINARY(350) = NULL;

        IF @strEnvBasic IS NOT NULL AND LEFT(@strEnvBasic, 2) = '0x'
            SET @binBasic = CAST(CONVERT(VARBINARY(32), @strEnvBasic, 1) AS BINARY(32));

        IF @strEnvkey IS NOT NULL AND LEFT(@strEnvkey, 2) = '0x'
            SET @binKey = CAST(CONVERT(VARBINARY(350), @strEnvkey, 1) AS BINARY(350));

        DECLARE @sql NVARCHAR(2000) = N'
            IF EXISTS (SELECT 1 FROM ' + @tbl + N' WHERE [UID] = @i64UID)
            BEGIN
                IF @ui8Envdefault = 0
                BEGIN
                    UPDATE ' + @tbl + N'
                    SET Envdefault = 0,
                        EnvBasic   = ISNULL(@binBasic,      EnvBasic),
                        Envkey     = ISNULL(@binKey,        Envkey),
                        macrochat0 = ISNULL(@strMacrochat0, macrochat0),
                        macrochat1 = ISNULL(@strMacrochat1, macrochat1),
                        macrochat2 = ISNULL(@strMacrochat2, macrochat2),
                        macrochat3 = ISNULL(@strMacrochat3, macrochat3),
                        macrochat4 = ISNULL(@strMacrochat4, macrochat4)
                    WHERE [UID] = @i64UID;
                END
                ELSE
                BEGIN
                    UPDATE ' + @tbl + N'
                    SET Envdefault = @ui8Envdefault
                    WHERE [UID] = @i64UID;
                END
            END
            ELSE
            BEGIN
                INSERT INTO ' + @tbl + N'
                    ([UID], Envdefault, EnvBasic, Envkey, macrochat0, macrochat1, macrochat2, macrochat3, macrochat4)
                VALUES
                    (@i64UID, @ui8Envdefault, @binBasic, @binKey, @strMacrochat0, @strMacrochat1, @strMacrochat2, @strMacrochat3, @strMacrochat4);
            END';

        EXEC sp_executesql
            @sql,
            N'@i64UID BIGINT, @ui8Envdefault TINYINT, @binBasic BINARY(32), @binKey BINARY(350),
              @strMacrochat0 NVARCHAR(256), @strMacrochat1 NVARCHAR(256), @strMacrochat2 NVARCHAR(256),
              @strMacrochat3 NVARCHAR(256), @strMacrochat4 NVARCHAR(256)',
            @i64UID        = @i64UID,
            @ui8Envdefault = @ui8Envdefault,
            @binBasic      = @binBasic,
            @binKey        = @binKey,
            @strMacrochat0 = @strMacrochat0,
            @strMacrochat1 = @strMacrochat1,
            @strMacrochat2 = @strMacrochat2,
            @strMacrochat3 = @strMacrochat3,
            @strMacrochat4 = @strMacrochat4;

        SELECT 1 AS Result;
    END TRY
    BEGIN CATCH
        SELECT 0 AS Result;
    END CATCH
END
GO

PRINT N'PBInfo Environment SP compatibility patch applied successfully.';
GO
