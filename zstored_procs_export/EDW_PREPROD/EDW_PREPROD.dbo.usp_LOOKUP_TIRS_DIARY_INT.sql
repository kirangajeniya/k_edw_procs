-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_LOOKUP_TIRS_DIARY_INT


CREATE PROCEDURE dbo.usp_LOOKUP_TIRS_DIARY_INT
AS
--------------------------------------------------------------------------------
-- Date        Author      Description
--------------------------------------------------------------------------------
-- ????-??-??  ???         Created
-- 2022-05-18  ststeedman  SD-160116 DUPLICATION TIRS DIARY LETTERS
--------------------------------------------------------------------------------
BEGIN
    SET NOCOUNT ON;

    DECLARE @reported_date DATETIME;
    SET @reported_date = GETDATE();

    CREATE TABLE #temptirsdiaryint (ClaimKey VARCHAR(10) COLLATE Latin1_General_CI_AI);

    INSERT INTO #temptirsdiaryint (claimkey)
    SELECT MIN(ClaimKey)
      FROM edw_preprod.dbo.lookup_tirs_diary_int
     WHERE reported_flag = 0;

    --set the reported flag to true for the earliest claim per examimer
    UPDATE edw_preprod.dbo.lookup_tirs_diary_int
       SET reported_flag = 1,
           reported_date = @reported_date
     WHERE claimkey IN ( SELECT ClaimKey FROM #temptirsdiaryint )
       AND reported_flag = 0; -- SD-160116 ststeedman

    --return the records set above
    SELECT *
      FROM edw_preprod.dbo.lookup_tirs_diary_int
     WHERE claimkey IN ( SELECT ClaimKey FROM #temptirsdiaryint )
       AND reported_date = @reported_date; -- SD-160116 ststeedman

END;
