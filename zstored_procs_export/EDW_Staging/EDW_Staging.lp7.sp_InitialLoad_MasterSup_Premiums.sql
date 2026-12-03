-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_InitialLoad_MasterSup_Premiums



CREATE PROCEDURE [lp7].[sp_InitialLoad_MasterSup_Premiums]
	(
		@dtTransactionsTo DATETIME, 
		@dtGetDate DATETIME
	)
AS		

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EDW_Staging.lp7 schema
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2020-12-08	Max Hill			Adding to dbo.etl_controller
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
		@vdt_data_datetime = @dtTransactionsTo

BEGIN TRY 
	--------------------------------------------------------------------------------------------

	INSERT INTO	[lp7].[InitialLoad_MasterSup_Premiums]
		(
			[InsertDatetime],
			[UMR],
			[CRR],
			[CHP],
			[OSND],
			[SYN],
			[LBC],
			[LBP],
			[TPM],
			[MOP],
			[RCC-P],
			[PFIL1],
			[PFIL2],
			[PRRL],
			[POCCY],
			[PSCCY],
			[INSN],
			[IDOB],
			[DMC],
			[INA],
			[INPC],
			[INN],
			[CRN],
			[DCCY],
			[DAMT],
			[LCY],
			[LMT],
			[SICCY],
			[SINS],
			[SSY],
			[RID],
			[CRI]
		)
	SELECT
		[InsertDatetime] = @dtGetDate,
		[UMR],
		[CRR],
		[CHP],
		[OSND],
		[SYN],
		[LBC],
		[LBP],
		[TPM],
		[MOP],
		[RCC-P],
		[PFIL1],
		[PFIL2],
		[PRRL],
		[POCCY],
		[PSCCY],
		[INSN],
		[IDOB],
		[DMC],
		[INA],
		[INPC],
		[INN],
		[CRN],
		[DCCY],
		[DAMT],
		[LCY],
		[LMT],
		[SICCY],
		[SINS],
		[SSY],
		[RID],
		[CRI]
	FROM 
		(
		SELECT
			[UMR],
			[CRR],
			[CHP],
			[OSND],
			[SYN],
			[LBC],
			[LBP],
			[TPM],
			[MOP],
			[RCC-P],
			[PFIL1],
			[PFIL2],
			[PRRL],
			[POCCY],
			[PSCCY],
			[INSN],
			[IDOB],
			[DMC],
			[INA],
			[INPC],
			[INN],
			[CRN],
			[DCCY],
			[DAMT],
			[LCY],
			[LMT],
			[SICCY],
			[SINS],
			[SSY],
			[RID] = [UMR]+'&'+
					[OSND]+'&'+
					[SYN]+'&'+
					[RCC-P]+'&'+
					[PFIL1]+'&'+
					[PFIL2]+'&'+
					[PRRL]+'&'+
					[POCCY]+'&'+
					[PSCCY],
			[CRI] = 'S',
			ROW_NUMBER() OVER (PARTITION BY [UMR], [OSND], [SYN], [RCC-P], [PFIL1],	[PFIL2], [PRRL], [POCCY], [PSCCY] ORDER BY SUM([GP-S] * Roe.[ExchangeRate]) DESC) [prdmnt]
		FROM	[lp7].[Premiums] prems
		JOIN	[EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] Roe ON Roe.[ISOCode] COLLATE DATABASE_DEFAULT = prems.[PSCCY] AND Roe.[ExchangeRateDate] = '*CURRENT'
		WHERE	[IsTransferring] = 1
		AND		[IsActive] = 1
		AND		[IsLead] = 1
		AND		[TD] <= @dtTransactionsTo
		GROUP BY 
			[UMR],
			[CRR],
			[CHP],
			[OSND],
			[SYN],
			[LBC],
			[LBP],
			[TPM],
			[MOP],
			[RCC-P],
			[PFIL1],
			[PFIL2],
			[PRRL],
			[POCCY],
			[PSCCY],
			[INSN],
			[IDOB],
			[DMC],
			[INA],
			[INPC],
			[INN],
			[CRN],
			[DCCY],
			[DAMT],
			[LCY],
			[LMT],
			[SICCY],
			[SINS],
			[SSY]
		HAVING SUM([GP-O]) <> 0
		) prems 
	WHERE [prdmnt] = 1
	
	AND NOT EXISTS
		(
			SELECT	*
			FROM	[lp7].[InitialLoad_MasterSup_Premiums] ilmp
			WHERE	ilmp.[RID] =	prems.[UMR]+'&'+
									prems.[OSND]+'&'+
									prems.[SYN]+'&'+
									prems.[RCC-P]+'&'+
									prems.[PFIL1]+'&'+
									prems.[PFIL2]+'&'+
									prems.[PRRL]+'&'+
									prems.[POCCY]+'&'+
									prems.[PSCCY]
		)

	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
		
	UPDATE STATISTICS [lp7].[InitialLoad_MasterSup_Premiums]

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
		@pn_max_external_event_id  = @vn_max_event_id
						
END TRY

BEGIN CATCH
        
    /*IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END
	*/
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
        @pn_max_processed_event_id = @vn_max_event_id
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

