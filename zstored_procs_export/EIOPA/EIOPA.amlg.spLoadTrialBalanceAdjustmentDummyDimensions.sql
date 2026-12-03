-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadTrialBalanceAdjustmentDummyDimensions


CREATE PROCEDURE [amlg].[spLoadTrialBalanceAdjustmentDummyDimensions]
	(
		@vchJurisdictionCode VARCHAR(255) = NULL,
		@intAuditKey INT
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-07-04	Max Hill			Adding to dbo.etl_controller
	**		2021-04-01  Colin Daley         SD-145060: As part of automating adjustment upload, use latest set of data from staging tables
	******************************************************************************/

DECLARE @vs_process_name VARCHAR(100),
		@vn_last_processed_event_id BIGINT,
		@vn_max_event_id BIGINT,
		@vdt_process_start_datetime DATETIME,
		@vdt_process_end_datetime DATETIME,
		@vn_rows_processed BIGINT,
		@vdt_data_datetime DATETIME,
		@vs_user_message VARCHAR(8000),
		@vn_error INT,
		@vn_error_severity INT,
		@vn_error_state INT,
		@vs_object_name VARCHAR(50);
	
SELECT	@vn_error = 0,
		@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@vn_rows_processed = 0,
		@vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		DECLARE @DataSourceKey INT,
				@stgTrialBalanceAdjustmentEtlLogId int = (SELECT ISNULL(MAX(stg.[EtlLogId]),0) FROM stg.TrialBalanceAdjustment stg WHERE stg.[JurisdictionCode] = @vchJurisdictionCode)

		SELECT	@DataSourceKey = [DataSourceKey]
		FROM	[amlg].[dimDataSource]
		WHERE	[DataSourceName] = 'Trial Balance Adjustment'


		-- Ledger Code dummy record from Trial Balance Adjustment

		INSERT INTO [amlg].[dimLedgerCode]
		(
			[InsertAuditKey],
			[L01],
			[L02],
			[L03],
			[L04],
			[L05],
			[L06],
			[L07],
			[L08],
			[L09],
			[L10],
			[L01_Description], 
			[L02_Description], 
			[L03_Description],
			[L04_Description],
			[L05_Description],
			[L06_Description],
			[L07_Description],
			[L08_Description],
			[L09_Description],
			[L10_Description],
			[JurisdictionKey],
			[HashValue]
		)
		SELECT  
			@intAuditKey,
			[L01],
			[L02],
			[L03],
			[L04],
			[L05],
			[L06],
			[L07],
			[L08],
			[L09],
			[L10],
			[L01_Description], 
			[L02_Description], 
			[L03_Description],
			[L04_Description],
			[L05_Description],
			[L06_Description],
			[L07_Description],
			[L08_Description],
			[L09_Description],
			[L10_Description],
			[JurisdictionKey],
			[HashValue]
		FROM 
		(
			SELECT  
				stg.[L01],
				stg.[L02],
				stg.[L03],
				stg.[L04],
				stg.[L05],
				stg.[L06],
				stg.[L07],
				stg.[L08],
				stg.[L09],
				stg.[L10],
				stg.[L01_Description], 
				stg.[L02_Description], 
				stg.[L03_Description],
				stg.[L04_Description],
				stg.[L05_Description],
				stg.[L06_Description],
				stg.[L07_Description],
				stg.[L08_Description],
				stg.[L09_Description],
				stg.[L10_Description],
				ISNULL(ldg.JurisdictionKey, -1) JurisdictionKey,
				CONVERT(VARCHAR(36), HASHBYTES('SHA1',
							'Trial Balance Adjustment|' +
							stg.[L01] + '|' +
							stg.[L03] + '|' +
							stg.[L06] + '|' +
							stg.[L10] + '|' +
							ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
								)) [HashValue]
			FROM 
			(	
				SELECT  DISTINCT ISNULL([L01], '') COLLATE DATABASE_DEFAULT [L01] ,
						'Trial Balance Adjustment' [L02],
						ISNULL([L03], '') COLLATE DATABASE_DEFAULT [L03],
						'Trial Balance Adjustment' [L04],
						'Trial Balance Adjustment' [L05],
						ISNULL([L06], '') COLLATE DATABASE_DEFAULT [L06],
						'Trial Balance Adjustment' [L07],
						'Trial Balance Adjustment' [L08],
						'Trial Balance Adjustment' [L09],
						ISNULL([UnderwritingYear], '') COLLATE DATABASE_DEFAULT [L10],
						COALESCE(l1.[NAME], [L01], '') COLLATE DATABASE_DEFAULT  [L01_Description], 
						'Trial Balance Adjustment' [L02_Description], 
						COALESCE(l3.[NAME], [L03], '') COLLATE DATABASE_DEFAULT  [L03_Description],
						'Trial Balance Adjustment' [L04_Description],
						'Trial Balance Adjustment' [L05_Description],
						COALESCE(l6.[NAME], [L06], '') COLLATE DATABASE_DEFAULT [L06_Description],
						'Trial Balance Adjustment' [L07_Description],
						'Trial Balance Adjustment' [L08_Description],
						'Trial Balance Adjustment' [L09_Description],
						ISNULL([UnderwritingYear], '') COLLATE DATABASE_DEFAULT [L10_Description]
				FROM    [stg].[TrialBalanceAdjustment] tba
				LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l1 ON l1.[ANL_CODE] = tba.[L01] AND l1.[ANL_CAT_ID] = '01'
				LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l3 ON l3.[ANL_CODE] = tba.[L03] AND l3.[ANL_CAT_ID] = '03'
				LEFT JOIN     [AW_SRC].[sun].[EUC_ANL_CODE] l6 ON l6.[ANL_CODE] = tba.[L06] AND l6.[ANL_CAT_ID] = '06'
				WHERE	tba.[JurisdictionCode] = @vchJurisdictionCode
				AND		tba.EtlLogId = @stgTrialBalanceAdjustmentEtlLogId
			) stg
			JOIN [amlg].[dimLedger] ldg ON stg.[L01] = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
			JOIN [amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		) src
		WHERE NOT EXISTS
		(
			SELECT	1
			FROM	[amlg].[dimLedgerCode] trg
			WHERE	trg.[HashValue] = src.[HashValue]
		)
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		
		--------------------------------------------------------------------------------------------
		
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id =  ETL.dbo.get_day_key(GETDATE()) --ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id,
			@pn_max_external_event_id  = @vn_max_event_id,
			@ps_parameter = @vchJurisdictionCode			
						
    COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE() ;
    SET @vn_error_severity = ERROR_SEVERITY() ;
    SET @vn_error_state = ERROR_STATE() ;

	/*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id,
		@ps_parameter = @vchJurisdictionCode
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

