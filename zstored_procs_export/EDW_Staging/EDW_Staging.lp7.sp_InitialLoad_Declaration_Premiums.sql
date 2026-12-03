-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_InitialLoad_Declaration_Premiums


--exec [lp7].[sp_InitialLoad_Declaration_Premiums] '2021-03-31', '2020-12-20', '2021-04-03'

CREATE PROCEDURE [lp7].[sp_InitialLoad_Declaration_Premiums]
	(
		@dtTransactionsTo DATETIME, 
		@dtTransfer DATETIME,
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
		@vdt_data_datetime = GETDATE()

BEGIN TRY 
	--------------------------------------------------------------------------------------------

	
	DELETE	[lp7].[InitialLoad_Declaration_Premiums]
	WHERE	[InsertDatetime] = @dtGetDate
	
	UPDATE  [lp7].[InitialLoad_Declaration_Premiums]
	SET		[IsLatest] = 1
	WHERE	[ID] IN 
		(
			SELECT MAX(ID)
			FROM [lp7].[InitialLoad_Declaration_Premiums]
			GROUP BY [RID]
		)

	SELECT 
		[UMR],
		[CER],
		[SYN],
		[CTT],
		[RCC-P],
		[PRRL],
		[INC],
		[EXP],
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
		[SICCY],
		[SINS],
		[GP7T-O],
		[GP-O],
		[SSY],
		[RID],
		[IsActive]
	INTO	#currentDecPremiums
	FROM
		(
		SELECT
			[UMR],
			[CER],
			[SYN],
			[CTT],
			[RCC-P],
			[PRRL],
			[INC],
			[EXP],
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
			[SICCY],
			[SINS],
			SUM(CASE WHEN [TD] <= @dtTransfer THEN [GP-O] ELSE 0 END) OVER (PARTITION BY [UMR], [CER], [SYN], [RCC-P], [PRRL], [POCCY], [PSCCY]) [GP7T-O],
			SUM([GP-O]) OVER (PARTITION BY [UMR], [CER], [SYN], [RCC-P], [PRRL], [POCCY], [PSCCY]) [GP-O],
			[SSY],		
			[RID] = [UMR]+'&'+
					[CER]+'&'+
					[SYN]+'&'+
					[RCC-P]+'&'+
					[PRRL]+'&'+
					[POCCY]+'&'+
					[PSCCY]+'&',
			ROW_NUMBER() OVER (PARTITION BY [UMR], [CER], [SYN], [RCC-P], [PRRL], [POCCY], [PSCCY] ORDER BY [GP-O] * Roe.[ExchangeRate] DESC) [prdmnt],
			[IsActive]
		FROM	[lp7].[Declaration_Premiums] dp
		LEFT JOIN	[EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] Roe ON Roe.[ISOCode] COLLATE DATABASE_DEFAULT = dp.[POCCY] AND Roe.[ExchangeRateDate] = '*CURRENT'
		WHERE	[IsTransferring] = 1
		AND		[IsLead] = 1
		AND		[TD] <= @dtTransactionsTo
	) dp 
	WHERE [prdmnt] = 1
	
	--Corrections
	INSERT INTO	[lp7].[InitialLoad_Declaration_Premiums]
		(
			[InsertDatetime],
			[UMR],
			[CER],
			[SYN],
			[CTT],
			[RCC-P],
			[PRRL],
			[INC],
			[EXP],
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
			[SICCY],
			[SINS],
			[GP7T-O],
			[GP-O],
			[SSY],
			[RID],
			[CRI]
		)
	SELECT 
		[InsertDatetime] = @dtGetDate,
		[UMR],
		[CER],
		[SYN],
		[CTT],
		[RCC-P],
		[PRRL],
		[INC],
		[EXP],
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
		0 [DAMT],
		[SICCY],
		0 [SINS],
		0 [GP7T-O],
		0 [GP-O],
		[SSY],
		[RID],
		'C' [CRI]
	FROM	[lp7].[InitialLoad_Declaration_Premiums] ildp
	WHERE	[IsLatest] = 1
	AND NOT EXISTS 
	(
		SELECT	*
		FROM	#currentDecPremiums	dp
		WHERE	dp.[RID] =	ildp.[RID]
	)
	
	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
	
	--Standard and Replacements
	INSERT INTO	[lp7].[InitialLoad_Declaration_Premiums]
		(
			[InsertDatetime],
			[UMR],
			[CER],
			[SYN],
			[CTT],
			[RCC-P],
			[PRRL],
			[INC],
			[EXP],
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
			[SICCY],
			[SINS],
			[GP7T-O],
			[GP-O],
			[SSY],
			[RID],
			[CRI]
		)
	SELECT 
		[InsertDatetime] = @dtGetDate,
		dp.[UMR],
		dp.[CER],
		dp.[SYN],
		dp.[CTT],
		dp.[RCC-P],
		dp.[PRRL],
		dp.[INC],
		dp.[EXP],
		dp.[POCCY],
		dp.[PSCCY],
		dp.[INSN],
		dp.[IDOB],
		dp.[DMC],
		dp.[INA],
		dp.[INPC],
		dp.[INN],
		dp.[CRN],
		dp.[DCCY],
		dp.[DAMT],
		dp.[SICCY],
		dp.[SINS],
		dp.[GP7T-O],
		dp.[GP-O],
		dp.[SSY],
		dp.[RID],
		CASE WHEN ildp.[CRI] IS NULL THEN 'S' ELSE 'R' END [CRI]
	FROM	#currentDecPremiums dp
	LEFT JOIN [lp7].[InitialLoad_Declaration_Premiums] ildp ON ildp.[IsLatest] = 1
														AND dp.[UMR] = ildp.[UMR]
														AND	dp.[CER] = ildp.[CER]
														AND	dp.[SYN] = ildp.[SYN]
														AND dp.[RCC-P] = ildp.[RCC-P]
														AND dp.[PRRL] = ildp.[PRRL]
														AND	dp.[POCCY] = ildp.[POCCY]
	WHERE	dp.[IsActive] = 1
	AND NOT	ildp.[CRI] = 'C'
	AND NOT ISNULL(ildp.[RID], '') = dp.[RID]

	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
	
	
	UPDATE	ildp
	SET		[IsLatest] = 0
	FROM	[lp7].[InitialLoad_Declaration_Premiums] ildp
	WHERE	[IsLatest] = 1
	AND NOT EXISTS 
	(
		SELECT	*
		FROM	#currentDecPremiums	dp
		WHERE	dp.[RID] =	ildp.[RID]
	)

	UPDATE STATISTICS [lp7].[InitialLoad_Declaration_Premiums]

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

