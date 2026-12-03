-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadClaimDetail


CREATE PROCEDURE [amlg].[spLoadClaimDetail]
	(
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME,
		@vchJurisdictionCode VARCHAR(255)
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
		@vdt_process_start_datetime = CURRENT_TIMESTAMP,
		@vdt_data_datetime = @dtPeriodEnd

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		INSERT INTO [amlg].[dimClaimDetail]
		(
			[InsertAuditKey],
			[IsCurrent],
			[src_Code],
			[ClaimStatus],
			[ClaimCode],
			[AccidentYearKey],
			[HashValue]
		)
		SELECT	@intAuditKey,
				1,
				src.[src_Code],
				src.[ClaimStatus],
				src.[ClaimCode],
				ISNULL(yr.YearKey, 0) [AccidentYearKey],
				[HashValue]
		FROM
			(
				SELECT	stg.[src_Code],
						stg.[ClaimStatus],
						stg.[ClaimCode],
						ISNULL(stg.[AccidentYearKey], -1) [AccidentYearKey],
						CONVERT(VARCHAR(36), HASHBYTES('SHA1',
							CONVERT(VARCHAR(255), ISNULL(stg.[src_Code], '')) + '|' +
							CONVERT(VARCHAR(255), ISNULL(stg.[ClaimStatus], '')) + '|' +
							CONVERT(VARCHAR(255), ISNULL(stg.[ClaimCode], '')) + '|' +
							CONVERT(VARCHAR(255), ISNULL(stg.[AccidentYearKey], -1)) 
								)) [HashValue]
				FROM
					(
						SELECT	CONVERT(VARCHAR(255), clm.[BE_ID]) COLLATE DATABASE_DEFAULT [src_Code],
								CONVERT(VARCHAR(255), clm.[CLM_STAT_NAME]) COLLATE DATABASE_DEFAULT [ClaimStatus],
								CONVERT(VARCHAR(255), clm.[CLM_MSTR_REF]) COLLATE DATABASE_DEFAULT [ClaimCode],
								ISNULL(YEAR(clm.[ACCIDENT_DATE]), -1) [AccidentYearKey]
						FROM	[EDW_PREPROD].[dbo].[MAP_CLM_EDW] clm
						WHERE	clm.[START_DATE] BETWEEN @dtPeriodStart AND @dtPeriodEnd
						AND		clm.BE_ID IN (
									SELECT	[CLM_SECT_OID]
									FROM	[EDW_PREPROD].[WHSUSR].[RS_DIRECT_CLAIM] dc
									JOIN	[amlg].[dimLedger] ldg ON dc.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
									JOIN	[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
									)
						AND		clm.[END_DATE] = '9999-12-31'
						UNION ALL
						SELECT  CONVERT(VARCHAR(255), clm.[ID]) COLLATE DATABASE_DEFAULT [src_Code],
								'TIRS Claim Status not found' [ClaimStatus],
								CONVERT(VARCHAR(255), clm.[Claim_NBR]) COLLATE DATABASE_DEFAULT [ClaimCode],
								clm.[AccidentYear] [AccidentYearKey]
						FROM	[EDW_PREPROD].[dbo].[RS_TIRS_CLAIMS] clm
						JOIN	[amlg].[dimLedger] ldg ON clm.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
						JOIN	[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
						WHERE	clm.reg_date BETWEEN @dtPeriodStart AND @dtPeriodEnd
					) stg
			) src
		LEFT JOIN [amlg].[dimYear] yr ON yr.YearKey = src.[AccidentYearKey]
		WHERE NOT EXISTS
		(
			SELECT	1
			FROM	[amlg].[dimClaimDetail] trg
			WHERE	trg.[src_Code] = src.[src_Code]
			AND		trg.[HashValue] = src.[HashValue]
			AND		trg.[IsCurrent] = 1
		)
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		UPDATE	old
		SET		IsCurrent = 0,
				UpdateAuditKey = @intAuditKey
		FROM	[amlg].[dimClaimDetail] old
		JOIN	[amlg].[dimClaimDetail] new ON old.[src_Code] = new.[src_Code] AND new.[InsertAuditKey] = @intAuditKey AND NOT old.[InsertAuditKey] = @intAuditKey AND old.[IsCurrent] = 1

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

