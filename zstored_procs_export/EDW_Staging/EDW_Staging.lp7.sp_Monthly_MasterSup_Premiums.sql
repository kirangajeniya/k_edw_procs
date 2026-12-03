-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_Monthly_MasterSup_Premiums


CREATE PROCEDURE [lp7].[sp_Monthly_MasterSup_Premiums]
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
		
	DELETE	[lp7].[Monthly_MasterSup_Premiums]
	WHERE	[ReportingYear] = @intReportingYear
	AND		[ReportingMonth] =	@intReportingMonth

	INSERT INTO	[lp7].[Monthly_MasterSup_Premiums]
		(
			[InsertDatetime],
			[ReportingYear],
			[ReportingMonth],
			[UMR],
			[CRR],
			[CHP],
			[OSND],
			[SNAD],
			[SYN],
			[LBC],
			[LBP],
			[TPM],
			[MOP],
			[RCC-P],
			[PFIL1],
			[PFIL2],
			[PRRL],
			[TD],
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
			[ECF-O],
			[ECF-S],
			[SSY],
			[RID],
			[CRI]

		)
	SELECT DISTINCT
		[InsertDatetime] = @dtGetDate,
		[ReportingYear] = @intReportingYear,
		[ReportingMonth] = @intReportingMonth,
		[UMR],
		[CRR],
		[CHP],
		[OSND],
		[SNAD],
		[SYN],
		[LBC],
		[LBP],
		[TPM],
		[MOP],
		[RCC-P],
		[PFIL1],
		[PFIL2],
		[PRRL],
		[TD],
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
		[ECF-O],
		[ECF-S],
		[SSY],
		[RID] = [UMR]+'&'+
				[OSND]+'&'+
				[SNAD]+'&'+
				--[CTT]+'&'+
				--[RIT]+'&'+
				--[LOD/RAD]+'&'+
				[SYN]+'&'+
				[RCC-P]+'&'+
				--[PFIL]+'&'+
				[PFIL1]+'&'+
				[PFIL2]+'&'+
				[PRRL]+'&'+
				CONVERT(VARCHAR, [TD], 23)+'&'+
				[POCCY]+'&'+
				[PSCCY]+'&'+
				'S',

		[CRI] = 'S'
	FROM	[lp7].[Premiums] prems
	WHERE	prems.[TD] BETWEEN @dtTransactionsFrom AND @dtTransactionsTo
	AND		prems.[IsLead] = 1
	AND		prems.[IsTransferring] = 1
	
	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

	UPDATE STATISTICS [lp7].[Monthly_MasterSup_Premiums]
	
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

