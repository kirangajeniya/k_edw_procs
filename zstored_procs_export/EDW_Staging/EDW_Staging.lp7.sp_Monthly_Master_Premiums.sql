-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_Monthly_Master_Premiums


CREATE PROCEDURE [lp7].[sp_Monthly_Master_Premiums]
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
		@vdt_data_datetime = GETDATE()

BEGIN TRY 
	--------------------------------------------------------------------------------------------
	
	DELETE	[lp7].[Monthly_Master_Premiums]
	WHERE	[ReportingYear] = @intReportingYear
	AND		[ReportingMonth] =	@intReportingMonth
		
	INSERT INTO	[lp7].[Monthly_Master_Premiums]
		(
			[InsertDatetime],
			[ReportingYear],
			[ReportingMonth],
			[UMR],
			[CRR],
			[OSND],
			[SNAD],
			[SYN],
			[LSYN],
			[TPM],
			[MOP],
			[CTT],
			[RIT],
			[LOD/RAD],
			[RCC-P],
			[PFIL],
			[PFIL1],
			[PFIL2],
			[PRRL],
			[TD],
			[YOA],
			[INC],
			[EXP],
			[POCCY],
			[PSCCY],
			[PROE],
			[PMT],
			[EFD],
			[UWL],
			[SSS],
			[GPAR-O],
			[GP-O],
			[GPRTT-O],
			[GPRTD-O],
			[NPAR-O],
			[NWP-O],
			[NPRTT-O],
			[NPRTD-O],
			[BKP],
			[CCM],
			[ODAR-O],
			[OD-O],
			[ODPTT-O],
			[ODPTD-O],
			[PCRTT-O],
			[PCPTT-O],
			[PCPTD-O],
			[GPAR-S],
			[GP-S],
			[GPRTT-S],
			[GPRTD-S],
			[NPAR-S],
			[NWP-S],
			[NPRTT-S],
			[NPRTD-S],
			[ODAR-S],
			[OD-S],
			[ODPTT-S],
			[ODPTD-S],
			[ACSP],
			[PCRTT-S],
			[PCPTT-S],
			[PCPTD-S],
			[SSY],
			[RID],
			[CRI]
		)
	
SELECT
	[InsertDatetime] = @dtGetDate,
	[ReportingYear] = @intReportingYear,
	[ReportingMonth] = @intReportingMonth,
	[UMR],
	[CRR],
	[OSND],
	[SNAD],
	[SYN],
	[LSYN],
	[TPM],
	[MOP],
	[CTT],
	[RIT],
	[LOD/RAD],
	[RCC-P],
	[PFIL],
	[PFIL1],
	[PFIL2],
	[PRRL],
	[TD],
	[YOA],
	[INC],
	[EXP],
	[POCCY],
	[PSCCY],
	[PROE],
	[PMT],
	[EFD],
	[UWL],
	[SSS],
	[GPAR-O],
	[GP-O],
	[GPRTT-O],
	[GPRTD-O],
	[NPAR-O],
	[NWP-O],
	[NPRTT-O],
	[NPRTD-O],
	[BKP],
	[CCM],
	[ODAR-O],
	[OD-O],
	[ODPTT-O],
	[ODPTD-O],
	[PCRTT-O],
	[PCPTT-O],
	[PCPTD-O],
	[GPAR-S],
	[GP-S],
	[GPRTT-S],
	[GPRTD-S],
	[NPAR-S],
	[NWP-S],
	[NPRTT-S],
	[NPRTD-S],
	[ODAR-S],
	[OD-S],
	[ODPTT-S],
	[ODPTD-S],
	[ACSP],
	[PCRTT-S],
	[PCPTT-S],
	[PCPTD-S],
	[SSY],
	[RID] = [UMR]+'&'+
			[OSND]+'&'+
			[SNAD]+'&'+
			[SYN]+'&'+
			[RCC-P]+'&'+
			[PFIL1]+'&'+
			[PFIL2]+'&'+
			[PRRL]+'&'+
			CONVERT(VARCHAR, [TD], 23)+'&'+
			[POCCY]+'&'+
			[PSCCY],
	[CRI]
FROM
(
	SELECT  
		[UMR],
		[CRR],
		[OSND],
		[SNAD],
		[SYN],
		[LSYN],
		[TPM],
		[MOP],
		[CTT],
		[RIT],
		[LOD/RAD],
		[RCC-P],
		[PFIL],
		[PFIL1],
		[PFIL2],
		[PRRL],
		[TD],
		[YOA],
		[INC],
		[EXP],
		[POCCY],
		[PSCCY],
		[PROE],
		[PMT],
		[EFD],
		[UWL],
		[SSS],
		[GPAR-O]=		[GP-O] * [AP_RP_Multiplier],
		[GP-O]=			SUM([GP-O]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[GPRTT-O],
		[GPRTD-O]=		SUM([GPRTT-O]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[NPAR-O] =		[NWP-O] * [AP_RP_Multiplier],
		[NWP-O]=		SUM([NWP-O]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[NPRTT-O],
		[NPRTD-O]=		SUM([NPRTT-O]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[BKP],
		[CCM],
		[ODAR-O]=		[AP_RP_Multiplier] * [OD-O],
		[OD-O]=			SUM([OD-O]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[ODPTT-O],
		[ODPTD-O]=		SUM([ODPTT-O]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[PCRTT-O]=		SUM([PCRTT-O]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[PCPTT-O],
		[PCPTD-O]=		SUM([PCPTT-O]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),	
		[GPAR-S]=		[GP-S] * [AP_RP_Multiplier],
		[GP-S]=			SUM([GP-S]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[GPRTT-S],
		[GPRTD-S]=		SUM([GPRTT-S]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[NPAR-S] =		[NWP-S] * [AP_RP_Multiplier],
		[NWP-S]=		SUM([NWP-S]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[NPRTT-S],
		[NPRTD-S]=		SUM([NPRTT-S]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[ODAR-S]=		[AP_RP_Multiplier] * [OD-S],
		[OD-S]=			SUM([OD-S]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[ODPTT-S],
		[ODPTD-S]=		SUM([ODPTT-S]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[ACSP],
		[PCRTT-S]=		SUM([PCRTT-S]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[PCPTT-S],
		[PCPTD-S]=		SUM([PCPTT-S]) OVER (PARTITION BY [UMR],[OSND],[SYN],[CRR],[RCC-P],[PFIL1],[PFIL2],[PRRL],[POCCY],[PSCCY] ORDER BY [TD]),
		[SSY],
		[CRI]
	FROM 
	(
		SELECT 
			[UMR],
			[CRR],
			[OSND],
			[SNAD],
			[SYN],
			[LSYN],
			[TPM],
			[MOP],
			[CTT],
			[RIT],
			[LOD/RAD],
			[RCC-P],
			[PFIL],
			[PFIL1],
			[PFIL2],
			[PRRL],
			[TD],
			[YOA],
			[INC],
			[EXP],
			[POCCY],
			[PSCCY],
			[PROE],
			[PMT],
			[EFD],
			[UWL],
			[SSS] =			SUM((ISNULL([NWP-S],0) + ISNULL([NPRTT-S],0) + ISNULL([PCPTT-S],0)) * [SSS]) / SUM(ISNULL([NWP-S],0) + ISNULL([NPRTT-S],0) + ISNULL([PCPTT-S],0)),
			[GP-O]=			SUM([GP-O]),
			[GPRTT-O]=		SUM([GPRTT-O]),
			[NWP-O]=		SUM([NWP-O]),
			[NPRTT-O]=		SUM([NPRTT-O]),
			[BKP],
			[CCM],
			[OD-O]=			SUM([OD-O]),
			[ODPTT-O]=		SUM([ODPTT-O]),
			[PCRTT-O]=		SUM([PCRTT-O]),
			[PCPTT-O]=		SUM([PCPTT-O]),
			[GP-S]=			SUM([GP-S]),
			[GPRTT-S]=		SUM([GPRTT-S]),
			[NWP-S]=		SUM([NWP-S]),
			[NPRTT-S]=		SUM([NPRTT-S]),
			[OD-S]=			SUM([OD-S]),
			[ODPTT-S]=		SUM([ODPTT-S]),
			[ACSP]=			NULL,
			[PCRTT-S]=		SUM([PCRTT-S]),
			[PCPTT-S]=		SUM([PCPTT-S]),
			[SSY],
			[CRI] = 'S'
		FROM	[lp7].[Premiums] prems
		WHERE	prems.[IsTransferring] = 1
		GROUP BY 
			[UMR],
			[CRR],
			[OSND],
			[SNAD],
			[SYN],
			[LSYN],
			[TPM],
			[MOP],
			[CTT],
			[RIT],
			[LOD/RAD],
			[RCC-P],
			[PFIL],
			[PFIL1],
			[PFIL2],
			[PRRL],
			[TD],
			[YOA],
			[INC],
			[EXP],
			[POCCY],
			[PSCCY],
			[PROE],
			[PMT],
			[EFD],
			[UWL],
			[BKP],
			[CCM],
			[SSY],
			[CRI]
		HAVING	SUM([NWP-S]) <> 0 
		OR		SUM([NPRTT-S]) <> 0 
		OR		SUM([PCPTT-S]) <> 0 --in theory if they don't have value in these three then there will be none at all

		) agg_to_remove_multiple_lines_on_a_snad
		
		JOIN (
				SELECT 'OP' [sTypeOfTransaction], 1.0 [Multiplier], 0.0 [AP_RP_Multiplier]
				UNION ALL
				SELECT 'AP', 1.0, 1.0 
				UNION ALL
				SELECT 'RP', -1.0, -1.0
			) praprp ON praprp.[sTypeOfTransaction] = [PMT]

	) allow_window_functions_to_sum_from_previous_periods
	WHERE [TD] BETWEEN @dtTransactionsFrom AND @dtTransactionsTo 
	
	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

	UPDATE STATISTICS [lp7].[Monthly_Master_Premiums]
	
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

