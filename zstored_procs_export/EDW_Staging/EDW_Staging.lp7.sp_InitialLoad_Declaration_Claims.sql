-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_InitialLoad_Declaration_Claims


--exec [lp7].[sp_InitialLoad_Declaration_Claims] '2021-03-31', '2020-12-20', '2021-04-03'
CREATE PROCEDURE [lp7].[sp_InitialLoad_Declaration_Claims]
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
		@vdt_data_datetime = @dtTransactionsTo

BEGIN TRY 
	--------------------------------------------------------------------------------------------

	SET NOCOUNT ON
	SET ANSI_WARNINGS OFF

	
	DELETE	[lp7].[InitialLoad_Declaration_Claims]
	WHERE	[InsertDatetime] = @dtGetDate
	
	UPDATE  [lp7].[InitialLoad_Declaration_Claims]
	SET		[IsLatest] = 1
	WHERE	[ID] IN 
		(
			SELECT MAX(ID)
			FROM [lp7].[InitialLoad_Declaration_Claims]
			GROUP BY [RID]
		)
	
	SELECT	[UMR],
			[CER],
			[CHCR],
			[SYN],
			[CTT],
			[RCC-C],
			[CRRL],
			[COCCY],
			[CSCCY],
			[DMC],
			[CLI],
			[DOL],
			[CND],
			[CAT],
			[CLL],
			[CLN],
			[CDOB],
			[CLMC],
			[CLA],
			[CST],
			[CP7T-I-S],
			[CP7T-F-S],
			[CPTD-I-S],
			[CPTD-F-S],
			[COS-I-S],
			[COS-F-S],
			[CIN-I-S],
			[CIN-F-S],
			[SSY],
			[RID],
			[LDL],
			[IsActive]
	INTO	#currentDecClaims
	FROM
	(
		SELECT
			[UMR],
			[CER],
			[CHCR],
			[SYN],
			[CTT],
			[RCC-C],
			[CRRL],
			[COCCY],
			[CSCCY],
			[DMC],
			[CLI],
			[DOL],
			[CND],
			[CAT],
			[CLL],
			[CLN],
			[CDOB],
			[CLMC],
			[CLA],
			[CST],
			[CP7T-I-S]=		SUM(CASE WHEN dt.[MonthPeriodStart] <= @dtTransfer THEN [CPTD-I-S] ELSE 0 END) OVER (PARTITION BY [UMR], [CER], [CHCR], [SYN], [RCC-C], [CRRL], [COCCY], [CSCCY]),
			[CP7T-F-S]=		SUM(CASE WHEN dt.[MonthPeriodStart] <= @dtTransfer THEN [CPTD-F-S] ELSE 0 END) OVER (PARTITION BY [UMR], [CER], [CHCR], [SYN], [RCC-C], [CRRL], [COCCY], [CSCCY]),
			[CPTD-I-S]=		SUM([CPTD-I-S]) OVER (PARTITION BY [UMR], [CER], [CHCR], [SYN], [RCC-C], [CRRL], [COCCY], [CSCCY]),
			[CPTD-F-S]=		SUM([CPTD-F-S]) OVER (PARTITION BY [UMR], [CER], [CHCR], [SYN], [RCC-C], [CRRL], [COCCY], [CSCCY]),
			[COS-I-S]=		SUM([COS-I-S]) OVER (PARTITION BY [UMR], [CER], [CHCR], [SYN], [RCC-C], [CRRL], [COCCY], [CSCCY]),
			[COS-F-S]=		SUM([COS-F-S]) OVER (PARTITION BY [UMR], [CER], [CHCR], [SYN], [RCC-C], [CRRL], [COCCY], [CSCCY]),
			[CIN-I-S]=		SUM([CIN-I-S]) OVER (PARTITION BY [UMR], [CER], [CHCR], [SYN], [RCC-C], [CRRL], [COCCY], [CSCCY]),
			[CIN-F-S]=		SUM([CIN-F-S]) OVER (PARTITION BY [UMR], [CER], [CHCR], [SYN], [RCC-C], [CRRL], [COCCY], [CSCCY]),
			[SSY],
			[RID] = [UMR]+'&'+
					[CER]+'&'+
					[CHCR]+'&'+
					[SYN]+'&'+
					[RCC-C]+'&'+
					[CRRL]+'&'+
					[COCCY]+'&'+
					[CSCCY]+'&',
			[LDL],
			ROW_NUMBER() OVER (PARTITION BY [UMR], [CER], [CHCR], [SYN], [RCC-C], [CRRL], [COCCY], [CSCCY] ORDER BY [TD] DESC) [latest],
			[IsActive]
		FROM	[lp7].[Declaration_Claims] dc
		JOIN	[EIOPA].[amlg].[dimDate] dt ON dc.[TD] = dt.[Date]
		LEFT JOIN	[EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] Roe ON Roe.[ISOCode] COLLATE DATABASE_DEFAULT = dc.[COCCY] AND Roe.[ExchangeRateDate] = '*CURRENT'
		WHERE	[IsTransferring] = 1
		AND		[IsLead] = 1
		AND		[TD] <= @dtTransactionsTo
	) dc
	WHERE [latest] = 1
	
	--Corrections
	INSERT INTO	[lp7].[InitialLoad_Declaration_Claims]
		(
			[InsertDatetime],
			[UMR],
			[CER],
			[CHCR],
			[SYN],
			[CTT],
			[RCC-C],
			[CRRL],
			[COCCY],
			[CSCCY],
			[DMC],
			[CLI],
			[DOL],
			[CND],
			[CAT],
			[CLL],
			[CLN],
			[CDOB],
			[CLMC],
			[CLA],
			[CST],
			[CP7T-I-S],
			[CP7T-F-S],
			[CPTD-I-S],
			[CPTD-F-S],
			[COS-I-S],
			[COS-F-S],
			[CIN-I-S],
			[CIN-F-S],
			[SSY],
			[RID],
			[LDL],
			[CRI]
		)
	SELECT	[InsertDatetime] = @dtGetDate,
			[UMR],
			[CER],
			[CHCR],
			[SYN],
			[CTT],
			[RCC-C],
			[CRRL],
			[COCCY],
			[CSCCY],
			[DMC],
			[CLI],
			[DOL],
			[CND],
			[CAT],
			[CLL],
			[CLN],
			[CDOB],
			[CLMC],
			[CLA],
			[CST],
			0 [CP7T-I-S],
			0 [CP7T-F-S],
			0 [CPTD-I-S],
			0 [CPTD-F-S],
			0 [COS-I-S],
			0 [COS-F-S],
			0 [CIN-I-S],
			0 [CIN-F-S],
			[SSY],
			[RID],
			[LDL],
			'C' [CRI]
	FROM	[lp7].[InitialLoad_Declaration_Claims] ildc
	WHERE	[IsLatest] = 1
	AND NOT EXISTS 
	(
		SELECT	*
		FROM	#currentDecClaims	dc
		WHERE	dc.[RID] =	ildc.[RID] /*ildc.[UMR]+'&'+
							ildc.[CER]+'&'+
							ildc.[CHCR]+'&'+
							ildc.[SYN]+'&'+
							ildc.[RCC-C]+'&'+
							ildc.[CRRL]+'&'+
							ildc.[COCCY]+'&'+
							ildc.[CSCCY]+'&'*/
							/*+
							'S'*/
	)
	
	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

	--Standard and Replacements
	INSERT INTO	[lp7].[InitialLoad_Declaration_Claims]
		(
			[InsertDatetime],
			[UMR],
			[CER],
			[CHCR],
			[SYN],
			[CTT],
			[RCC-C],
			[CRRL],
			[COCCY],
			[CSCCY],
			[DMC],
			[CLI],
			[DOL],
			[CND],
			[CAT],
			[CLL],
			[CLN],
			[CDOB],
			[CLMC],
			[CLA],
			[CST],
			[CP7T-I-S],
			[CP7T-F-S],
			[CPTD-I-S],
			[CPTD-F-S],
			[COS-I-S],
			[COS-F-S],
			[CIN-I-S],
			[CIN-F-S],
			[SSY],
			[RID],
			[LDL],
			[CRI]
		)
	SELECT	[InsertDatetime] = @dtGetDate,
			dc.[UMR],
			dc.[CER],
			dc.[CHCR],
			dc.[SYN],
			dc.[CTT],
			dc.[RCC-C],
			dc.[CRRL],
			dc.[COCCY],
			dc.[CSCCY],
			dc.[DMC],
			dc.[CLI],
			dc.[DOL],
			dc.[CND],
			dc.[CAT],
			dc.[CLL],
			dc.[CLN],
			dc.[CDOB],
			dc.[CLMC],
			dc.[CLA],
			dc.[CST],
			dc.[CP7T-I-S],
			dc.[CP7T-F-S],
			dc.[CPTD-I-S],
			dc.[CPTD-F-S],
			dc.[COS-I-S],
			dc.[COS-F-S],
			dc.[CIN-I-S],
			dc.[CIN-F-S],
			dc.[SSY],
			dc.[RID],
			dc.[LDL],
			CASE WHEN ildc.[CRI] IS NULL THEN 'S' ELSE 'R' END [CRI]
	FROM	#currentDecClaims dc
	LEFT JOIN [lp7].[InitialLoad_Declaration_Claims] ildc ON ildc.[IsLatest] = 1
														AND dc.[UMR] = ildc.[UMR]
														AND	dc.[CER] = ildc.[CER]
														AND	dc.[CHCR] = ildc.[CHCR]
														AND	dc.[SYN] = ildc.[SYN]
														AND	dc.[COCCY] = ildc.[COCCY]
	WHERE	dc.[IsActive] = 1
	AND NOT	ildc.[CRI] = 'C'
	AND		(ISNULL(dc.[COS-I-S], 0) <> 0 OR ISNULL(dc.[COS-F-S], 0) <> 0 OR dc.[CST] = 'Open')
	AND NOT ISNULL(ildc.[RID], '') = dc.[RID]

	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

	UPDATE	ildc
	SET		[IsLatest] = 0
	FROM	[lp7].[InitialLoad_Declaration_Claims] ildc
	WHERE	[IsLatest] = 1
	AND NOT EXISTS 
	(
		SELECT	*
		FROM	#currentDecClaims	dc
		WHERE	dc.[RID] =	ildc.[RID] /*ildc.[UMR]+'&'+
							ildc.[CER]+'&'+
							ildc.[CHCR]+'&'+
							ildc.[SYN]+'&'+
							ildc.[RCC-C]+'&'+
							ildc.[CRRL]+'&'+
							ildc.[COCCY]+'&'+
							ildc.[CSCCY]+'&'*/
							/*+
							'S'*/
	)
	
	UPDATE STATISTICS [lp7].[InitialLoad_Declaration_Claims]

	---------------Validation Errors------------------------------

	-- claims may not be positive 

	UPDATE	clms
	SET		[COS-I-S] = 0,
			[CIN-I-S] = clms.[CIN-I-S] - clms.[COS-I-S]
	FROM	[lp7].[InitialLoad_Declaration_Claims] clms
	WHERE	[COS-I-S] > 0

	UPDATE	clms
	SET		[COS-F-S] = 0,
			[CIN-F-S] = clms.[CIN-F-S] - clms.[COS-F-S]
	FROM	[lp7].[InitialLoad_Declaration_Claims] clms
	WHERE	[COS-F-S] > 0


		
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

