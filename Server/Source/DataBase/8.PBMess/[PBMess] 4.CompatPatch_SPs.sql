USE [PBMess]
GO

/* ============================================================================
   Compatibility Patch for PBMess (MessengerServer login SPs)
   - Creates login-path Friend, Block, and Note SPs expected by PBMessengerDlg
   - Safe to re-run (idempotent)
   ============================================================================ */

IF OBJECT_ID(N'dbo.usp_FriendList_del_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_FriendList_del_All;
GO
CREATE PROCEDURE dbo.usp_FriendList_del_All
    @i32ThreadIdx INT,
    @i64UID       BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT 1 AS Result;
END
GO

IF OBJECT_ID(N'dbo.usp_FriendList_sel_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_FriendList_sel_All;
GO
CREATE PROCEDURE dbo.usp_FriendList_sel_All
    @i32ThreadIdx INT,
    @i64UID       BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 0
        1 AS Result,
        CAST(0 AS BIGINT) AS fuid,
        0 AS state,
        N'' AS nick,
        CAST(0 AS TINYINT) AS rank,
        CAST(0 AS TINYINT) AS nickcolor;
END
GO

IF OBJECT_ID(N'dbo.usp_BlockList_sel_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_BlockList_sel_All;
GO
CREATE PROCEDURE dbo.usp_BlockList_sel_All
    @i32ThreadIdx INT,
    @i64UID       BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 0
        1 AS Result,
        0 AS idx,
        CAST(0 AS BIGINT) AS buid,
        N'' AS nick,
        CAST(0 AS TINYINT) AS rank,
        N'' AS comment;
END
GO

IF OBJECT_ID(N'dbo.usp_NoteState_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_NoteState_sel;
GO
CREATE PROCEDURE dbo.usp_NoteState_sel
    @i64UID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT 1 AS Result, 0 AS SendCount, 0 AS SendDate;
END
GO

IF OBJECT_ID(N'dbo.usp_Note_sel_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Note_sel_All;
GO
CREATE PROCEDURE dbo.usp_Note_sel_All
    @i32ThreadIdx INT,
    @i64UID       BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 0
        1 AS Result,
        0 AS id,
        CAST(0 AS BIGINT) AS suid,
        CAST(0 AS TINYINT) AS type,
        CAST(0 AS TINYINT) AS state,
        0 AS remainDay,
        0 AS clanIdx,
        N'' AS sender,
        N'' AS message;
END
GO

PRINT N'PBMess compatibility patch applied successfully.';
GO
