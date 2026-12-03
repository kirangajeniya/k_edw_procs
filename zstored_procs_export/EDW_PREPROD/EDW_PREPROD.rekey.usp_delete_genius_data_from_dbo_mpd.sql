-- Database: EDW_PREPROD
-- Schema: rekey
-- Procedure: usp_delete_genius_data_from_dbo_mpd


CREATE PROCEDURE rekey.usp_delete_genius_data_from_dbo_mpd
AS

    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;
	DECLARE @RowCounts INT = 1
	WHILE (@RowCounts>0)
		BEGIN
			SET ROWCOUNT 25000
			BEGIN TRAN

			DELETE FROM edw_Preprod.dbo.map_policy_direct
			WHERE policy_source = 'genius'
			AND ISNUMERIC(substring(MSTR_PLCY_CD, 0, 9)) = 1
			AND MSTR_PLCY_CD NOT IN ('-9999')
			AND source_key = 2
			AND BE_ID NOT LIKE 'P%'

				SET @RowCounts = @@ROWCOUNT
			COMMIT
			SET ROWCOUNT 0
		END