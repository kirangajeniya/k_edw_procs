-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_rs_accounting_period


CREATE 
PROCEDURE dbo.usp_update_rs_accounting_period
	@rs_table VARCHAR(15),	-- Acceptable values are 'UNDERWRITING', 'CLAIM','ACCOUNT'
	@source_key TINYINT,
	@audit_nbr VARCHAR(255),
	@accounting_period_date DATETIME,-- new accounting date that you would like the row set to
	@reason_desc VARCHAR(100)			-- why are we making this change as it's not ideal to alter accounting periods 
AS 
	/*****************************************************************************
	**		Name:	usp_update_rs_direct_underwriting_acc_dates
	**		Desc:	Takes a source key and audit number and updates the RSU/RSC/RSA table acc period 
					related dates to be the same as the accounting_period_date value.
					It will not allow dates to be pushed backwards to a prior period
	
	**		Tables:  
	**			dbo.IBNR_History_Balance
	**	 			
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2018-03-21	Gray Eastaugh	Initial version

	******************************************************************************/
BEGIN

	DECLARE @current_partition_date DATETIME
	SELECT @current_partition_date =current_partition_date FROM EDW_PREPROD.dbo.partition_manager

	IF @accounting_period_date<@current_partition_date
		BEGIN
			-- This isn't allowed as we've already recorded the financials for the prior month
			RAISERROR ('Unable to process as the provided accounting period date is prior to the current partition date.',16,1)
			RETURN
		END

	DECLARE @map_time_id VARCHAR(10)
	SELECT @map_time_id=be_id FROM EDW_PREPROD.dbo.MAP_TIME WHERE K2PERIOD_OF_TIME=@accounting_period_date
	
	IF @map_time_id IS NOT NULL  AND @rs_table IN ('UNDERWRITING','CLAIM','ACCOUNT')
		BEGIN	

		DECLARE @old_accounting_period_date DATETIME=NULL

			IF @rs_table='UNDERWRITING'
				BEGIN

					SELECT @old_accounting_period_date=accounting_period_date FROM EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING WHERE AUDIT_NBR=@audit_nbr
					-- TDS first 
					UPDATE 
						tds
					SET
						ACCOUNTING_PERIOD_MONTH=@map_time_id,
						tds.ACCOUNTING_DAY=@map_time_id,
						tds.REPORTING_DAY=@map_time_id,
						tds.ADJ_ACCT_PERIOD_MONTH=@map_time_id
					FROM
						EDW_PREPROD.edw2.tds_direct_underwriting tds 
					WHERE
						source_key=@source_key
						AND tds.AUDIT_NBR=@audit_nbr

					-- RS Table
					UPDATE 
						rs
					SET
						rs.accounting_period_date=@accounting_period_date,
						rs.ACCOUNTING_PERIOD_MONTH__=@map_time_id,
						rs.ACCOUNTING_DAY__OID=@map_time_id,
						rs.REPORTING_DAY__OID=@map_time_id,
						rs.ADJ_ACCT_PERIOD_MONTH__OI=@map_time_id
					FROM
						EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING rs
					WHERE
						source_key=@source_key
						AND rs.AUDIT_NBR=@audit_nbr
				END



			IF @rs_table='CLAIM'
				BEGIN

					SELECT @old_accounting_period_date=accounting_period_date FROM EDW_PREPROD.whsusr.RS_DIRECT_CLAIM WHERE audit_number=@audit_nbr

					-- TDS first 
					UPDATE 
						tds
					SET
						tds.accounting_period_key=@map_time_id,
						tds.REPORTING_DAY=@map_time_id
					FROM
						EDW_PREPROD.edw2.tds_direct_claim tds 
					WHERE
						source_key=@source_key
						AND tds.audit_number=@audit_nbr

					-- RS Table
					UPDATE 
						rs
					SET
						rs.accounting_period_date=@accounting_period_date,
						rs.REPORTING_DAY__OID=@map_time_id
					FROM
						EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rs
					WHERE
						source_key=@source_key
						AND rs.audit_number=@audit_nbr
				END

			IF @rs_table='ACCOUNT'
				BEGIN

					SELECT @old_accounting_period_date=accounting_period_date FROM EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT WHERE AuditNumber=@audit_nbr

					-- TDS first 
					UPDATE 
						tds
					SET
						ACCOUNTING_PERIOD_MONTH=@map_time_id,
						tds.ACCOUNTING_DAY=@map_time_id,
						tds.REPORTING_DAY=@map_time_id
					FROM
						EDW_PREPROD.edw2.tds_direct_account tds 
					WHERE
						source_key=@source_key
						AND tds.AuditNumber=@audit_nbr

					-- RS Table
					UPDATE 
						rs
					SET
						rs.accounting_period_date=@accounting_period_date,
						rs.ACCOUNTING_PERIOD_MONTH__=@map_time_id,
						rs.ACCOUNTING_DAY__OID=@map_time_id,
						rs.REPORTING_DAY__OID=@map_time_id
					FROM
						EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT rs
					WHERE
						source_key=@source_key
						AND rs.AuditNumber=@audit_nbr
				END

		-- Insert audit tracking row to record what has changed
		INSERT INTO EDW_Staging.dbo.audit_accounting_period_override
			(
			source_key,
			audit_nbr,
			RS_Table_Updated,
			old_accounting_period,
			new_accounting_period,
			Reason, 
			UpdatedDatetime
			)
		SELECT
			@source_key,
			@audit_nbr,
			@rs_table,
			@old_accounting_period_date,
			@accounting_period_date,
			@reason_desc, 
			GETDATE() as UpdatedDatetime
			
	
		


	END

END			






