-- Database: ETL
-- Schema: lloyds
-- Procedure: usp_Check_Lloyds_Master_Procedure


CREATE PROCEDURE lloyds.usp_Check_Lloyds_Master_Procedure
AS
BEGIN

	DECLARE @run_id BIGINT = REPLACE(REPLACE(REPLACE(convert(varchar, getdate(), 120),'-',''), ' ', ''),':','')
	DECLARE @date_offset INT = 0

	-- Delete records from previous run in the same day
	--DELETE FROM  lloyds.LLoyds_EDW_Checks_Data WHERE CONVERT(VARCHAR, insert_datetime, 105) = CONVERT(VARCHAR, GETDATE(), 105)
	--DELETE FROM  lloyds.LLoyds_EDW_Checks_Summary WHERE CONVERT(VARCHAR, insert_datetime, 105) = CONVERT(VARCHAR, GETDATE(), 105)

	-- Delete records older than one month
	DELETE FROM  lloyds.LLoyds_EDW_Checks_Data WHERE insert_datetime < DATEADD(MONTH, -1, GETDATE())
	DELETE FROM  lloyds.LLoyds_EDW_Checks_Summary WHERE insert_datetime < DATEADD(MONTH, -1, GETDATE())

	WHILE (@date_offset > -2)
	BEGIN

		EXEC lloyds.usp_Check_Lloyds_Net_Premiums_vs_Reg_EDW_Direct_And_Assumed @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Claims_vs_Openbox_Claims_Lookup @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Claims_vs_Reg_EDW_Direct_Claims @date_offset, @run_id
		EXEC lloyds.usp_Check_Missing_T2_T9 @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Claims_vs_TIRS_Internal_Claims @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Net_Premiums_vs_Reg_EDW_Direct_excl_CutOff_MTD @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Net_Premiums_vs_Reg_EDW_Direct_excl_CutOff_YTD @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Premium_Progression_excl_CutOff_ITD @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Premium_Progression_excl_CutOff_YTD @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Net_Premiums_vs_Reg_EDW_Direct_incl_CutOff_MTD @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Net_Premiums_vs_Reg_EDW_Direct_incl_CutOff_YTD @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Premium_Progression_incl_CutOff_ITD @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Premium_Progression_incl_CutOff_YTD @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Net_Premium_and_Earned_Unearned_vs_Reg_EWD_Direct_Earnings @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Earned_Unearned @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Net_Premiums_vs_Lloyds_Earning @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Claims_Currency @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Claims_Currency_Prior_Month_Check @date_offset, @run_id
		EXEC lloyds.usp_Check_Lloyds_Claims_Currency_Current_Month_Check @date_offset, @run_id

		SET @date_offset = @date_offset-1

	END

END
