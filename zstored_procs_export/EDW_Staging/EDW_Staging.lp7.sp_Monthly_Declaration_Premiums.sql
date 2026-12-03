-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_Monthly_Declaration_Premiums


CREATE PROCEDURE [lp7].[sp_Monthly_Declaration_Premiums]
	(
		@intReportingYear INT,
		@intReportingMonth INT,
		@dtTransactionsFrom DATETIME, 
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
		@vdt_data_datetime = @dtGetDate

BEGIN TRY 
	--------------------------------------------------------------------------------------------
		
	DELETE	[lp7].[Monthly_Declaration_Premiums]
	WHERE	[ReportingYear] = @intReportingYear
	AND		[ReportingMonth] =	@intReportingMonth

	INSERT INTO	[lp7].[Monthly_Declaration_Premiums]
		(
			[InsertDatetime],
			[ReportingYear],
			[ReportingMonth],
			[UMR],
			[CER],
			[SYN],
			[CTT],
			[RCC-P],
			[PRRL],
			[TD],
			[YOA],
			[INC],
			[EXP],
			[POCCY],
			[PSCCY],
			[PMT],
			[EFD],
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
			[GPAR-O],
			[GP-O],
			[NPAR-O],
			[SSY],
			[RID],
			[CRI]
		)
	SELECT
		[InsertDatetime] = @dtGetDate,
		[ReportingYear] = @intReportingYear,
		[ReportingMonth] = @intReportingMonth,
		[UMR],
		[CER],
		[SYN],
		[CTT],
		[RCC-P],
		[PRRL],
		[TD],
		[YOA],
		MIN([INC]) [INC],
		MAX([EXP]) [EXP],
		[POCCY],
		[PSCCY],
		[PMT],
		[EFD],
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
		[GPAR-O]=		SUM([AP_RP_Multiplier] * [GPAR-O]),
		[GP-O]=			SUM([Multiplier] * [GP-O]),
		[NPAR-O]=		SUM([AP_RP_Multiplier] * [NPAR-O]),
		[SSY],		
		[RID] = [UMR]+'&'+
				[CER]+'&'+
				[SYN]+'&'+
				[RCC-P]+'&'+
				[PRRL]+'&'+
				CONVERT(VARCHAR, [TD], 23)+'&'+
				[POCCY]+'&'+
				[PSCCY]+'&'+
				'S',
		[CRI] = 'S'
	FROM	[lp7].[Declaration_Premiums] prems
	JOIN (
			SELECT 'OP' [sTypeOfTransaction], 1.0 [Multiplier], 0.0 [AP_RP_Multiplier]
			UNION ALL
			SELECT 'AP', 1.0, 1.0 
			UNION ALL
			SELECT 'RP', -1.0, -1.0
		) praprp ON praprp.[sTypeOfTransaction] = prems.[PMT]
	WHERE	[IsTransferring] = 1
	AND		[IsLead] = 1
	AND		prems.[TD] BETWEEN @dtTransactionsFrom AND @dtTransactionsTo
	GROUP BY  /* This would be the proper granularity - but rather than arbitrarily picking a value/line we are preferring to pass through any duplication in other fields
		[UMR],
		[CER],
		[SYN],
		[RCC-P],
		[PRRL],
		[TD],
		[POCCY],
		[PSCCY]*/

		[UMR],
		[CER],
		[SYN],
		[CTT],
		[RCC-P],
		[PRRL],
		[TD],
		[YOA],
		[POCCY],
		[PSCCY],
		[PMT],
		[EFD],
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
		[SSY]

	HAVING SUM(CASE WHEN prems.[TD] BETWEEN @dtTransactionsFrom AND @dtTransactionsTo THEN [GP-O] ELSE 0 END) <> 0

	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

	UPDATE STATISTICS [lp7].[Monthly_Declaration_Premiums]
	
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

