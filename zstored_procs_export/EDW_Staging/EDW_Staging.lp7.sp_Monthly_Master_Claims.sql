-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_Monthly_Master_Claims


CREATE PROCEDURE [lp7].[sp_Monthly_Master_Claims]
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
		
	DELETE	[lp7].[Monthly_Master_Claims]
	WHERE	[ReportingYear] = @intReportingYear
	AND		[ReportingMonth] =	@intReportingMonth

	INSERT INTO	[lp7].[Monthly_Master_Claims]
		(
			[InsertDatetime],
			[ReportingYear],
			[ReportingMonth],
			[UMR],
			[CRR],
			[UCR],
			[COR],
			[MCR],
			[OSND],
			[SNAD],
			[SYN],
			[LSYN],
			[TPM],
			[MOP],
			[CTT],
			[RIT],
			[LOD/RAD],
			[RCC-C],
			[CFIL1],
			[CFIL2],
			[CRRL],
			[TD],
			[YOA],
			[COCCY],
			[CSCCY],
			[CROE],
			[SSS],
			[AFCP],
			[CND],
			[CPTT-I-O],
			[CPTT-F-O],
			[CPTT-FNLB-O],
			[CPTT-VAT-O],
			[CPTT-F-NOVAT-O],
			[CPTT-F-VATEX-O],
			[CPTD-I-O],
			[CPTD-F-O],
			[COS-I-O],
			[COS-F-O],
			[CIN-I-O],
			[CIN-F-O],
			[CRCHTT-O],
			[CRCH-O],
			[CEDTT-O],
			[CED-O],
			[CROCTT-O],
			[CROC-O],
			[CPTT-I-S],
			[CPTT-F-S],
			[CPTT-FNLB-S],
			[CPTT-VAT-S],
			[CPTT-F-NOVAT-S],
			[CPTT-F-VATEX-S],
			[CPTD-I-S],
			[CPTD-F-S],
			[COS-I-S],
			[COS-F-S],
			[CIN-I-S],
			[CIN-F-S],
			[CRCHTT-S],
			[CRCH-S],
			[CEDTT-S],
			[CED-S],
			[CROCTT-S],
			[CROC-S],
			[UNREC],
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
		[UCR],
		[COR],
		[MCR],
		[OSND],
		[SNAD],
		[SYN],
		[LSYN],
		[TPM],
		[MOP],
		[CTT],
		[RIT],
		[LOD/RAD],
		[RCC-C],
		[CFIL1],
		[CFIL2],
		[CRRL],
		[TD],
		[YOA],
		[COCCY],
		[CSCCY],
		[CROE],
		[SSS],
		[AFCP],
		[CND],
		[CPTT-I-O]=		ISNULL([CPTT-I-O], -.0001),
		[CPTT-F-O]=		ISNULL([CPTT-F-O], -.0001),
		[CPTT-FNLB-O]=	ISNULL([CPTT-FNLB-O], -.0001),
		[CPTT-VAT-O]=	ISNULL([CPTT-VAT-O], -.0001),
		[CPTT-F-NOVAT-O]=	ISNULL([CPTT-F-NOVAT-O], -.0001),
		[CPTT-F-VATEX-O]=	ISNULL([CPTT-F-VATEX-O], -.0001),
		[CPTD-I-O]=		ISNULL([CPTD-I-O], -.0001),
		[CPTD-F-O]=		ISNULL([CPTD-F-O], -.0001),
		[COS-I-O]=		ISNULL([COS-I-O], -.0001),
		[COS-F-O]=		ISNULL([COS-F-O], -.0001),
		[CIN-I-O]=		ISNULL([CIN-I-O], -.0001),
		[CIN-F-O]=		ISNULL([CIN-F-O], -.0001),
		[CRCHTT-O]=		ISNULL([CRCHTT-O], -.0001),
		[CRCH-O]=		ISNULL([CRCH-O], -.0001),
		[CEDTT-O]=		ISNULL([CEDTT-O], -.0001),
		[CED-O]=		ISNULL([CED-O], -.0001),
		[CROCTT-O]=		ISNULL([CROCTT-O], -.0001),
		[CROC-O]=		ISNULL([CROC-O], -.0001),
		[CPTT-I-S]=		ISNULL([CPTT-I-S], -.0001),
		[CPTT-F-S]=		ISNULL([CPTT-F-S], -.0001),
		[CPTT-FNLB-S]=	ISNULL([CPTT-FNLB-S], -.0001),
		[CPTT-VAT-S]=	ISNULL([CPTT-VAT-S], -.0001),
		[CPTT-F-NOVAT-S]=	ISNULL([CPTT-F-NOVAT-S], -.0001),
		[CPTT-F-VATEX-S]=	ISNULL([CPTT-F-VATEX-S], -.0001),
		[CPTD-I-S]=		ISNULL([CPTD-I-S], -.0001),
		[CPTD-F-S]=		ISNULL([CPTD-F-S], -.0001),
		[COS-I-S]=		ISNULL([COS-I-S], -.0001),
		[COS-F-S]=		ISNULL([COS-F-S], -.0001),
		[CIN-I-S]=		ISNULL([CIN-I-S], -.0001),
		[CIN-F-S]=		ISNULL([CIN-F-S], -.0001),
		[CRCHTT-S]=		ISNULL([CRCHTT-S], -.0001),
		[CRCH-S]=		ISNULL([CRCH-S], -.0001),
		[CEDTT-S]=		ISNULL([CEDTT-S], -.0001),
		[CED-S]=		ISNULL([CED-S], -.0001),
		[CROCTT-S]=		ISNULL([CROCTT-S], -.0001),
		[CROC-S]=		ISNULL([CROC-S], -.0001),
		[UNREC]=		0.0001,
		[SSY],
		[RID] = REPLACE(REPLACE(REPLACE(--limited to 80 characters so lose superfluous key fields 
				--[UMR]+'&'+ --UCR always attaches to one UMR
				[UCR]+'&'+
				[COR]+'&'+
				--[MCR]+'&'+ --this is shortened version of COR
				--[OSND]+'&'+ --SNAD always attaches to one OSND
				[SNAD]+'&'+
				--[SYN]+'&'+ --always 2232
				[RCC-C]+'&'+
				[CFIL1]+'&'+
				[CFIL2]+'&'+
				[CRRL]+'&'+
				CONVERT(VARCHAR, [TD], 23)+'&'+
				[COCCY]+'&'+
				[CSCCY],
				' ',''), '{',''),'}',''),

		[CRI] = 'S'
	FROM
	(
		SELECT  
			[UMR],
			[CRR],
			[UCR],
			[COR],
			[MCR],
			[OSND],
			[SNAD],
			[SYN],
			[LSYN],
			[TPM],
			[MOP],
			[CTT],
			[RIT],
			[LOD/RAD],
			[RCC-C],
			[CFIL1],
			[CFIL2],
			[CRRL],
			[TD],
			[YOA],
			[COCCY],
			[CSCCY],
			[CROE],
			[SSS],
			[AFCP],
			[CND],
			[CPTT-I-O],
			[CPTT-F-O],
			[CPTT-FNLB-O],
			[CPTT-VAT-O],
			[CPTT-F-NOVAT-O],
			[CPTT-F-VATEX-O],
			[CPTD-I-O]=		SUM([CPTT-I-O]) OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[CPTD-F-O]=		SUM([CPTT-F-O]) OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[COS-I-O]=		SUM([COS-I-O])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[COS-F-O]=		SUM([COS-F-O])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[CIN-I-O]=		SUM([CIN-I-O])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[CIN-F-O]=		SUM([CIN-F-O])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[CRCHTT-O],
			[CRCH-O]=		SUM([CRCH-O])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[CEDTT-O],
			[CED-O]=		SUM([CED-O])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[CROCTT-O],
			[CROC-O]=		SUM([CROC-O])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[CPTT-I-S],
			[CPTT-F-S],
			[CPTT-FNLB-S],
			[CPTT-VAT-S],
			[CPTT-F-NOVAT-S],
			[CPTT-F-VATEX-S],
			[CPTD-I-S]=		SUM([CPTT-I-S])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[CPTD-F-S]=		SUM([CPTT-F-S])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[COS-I-S]=		SUM([COS-I-S])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[COS-F-S]=		SUM([COS-F-S])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[CIN-I-S]=		SUM([CIN-I-S])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[CIN-F-S]=		SUM([CIN-F-S])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[CRCHTT-S],
			[CRCH-S]=		SUM([CRCH-S])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[CEDTT-S],
			[CED-S]=		SUM([CED-S])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[CROCTT-S],
			[CROC-S]=		SUM([CROC-S])	OVER (PARTITION BY [UMR],[UCR],[COR],[MCR],[OSND],[SYN],[CRR],[RCC-C],[CFIL1],[CFIL2],[CRRL],[COCCY],[CSCCY] ORDER BY [TD]),
			[SSY]
		FROM 
		(	
			SELECT
					[UMR],
					[CRR],
					[UCR],
					[COR],
					[MCR],
					[OSND],
					[SNAD],
					[SYN],
					[LSYN],
					[TPM],
					[MOP],
					[CTT],
					[RIT],
					[LOD/RAD],
					[RCC-C],
					[CFIL1],
					[CFIL2],
					[CRRL],
					[TD],
					[YOA],
					[COCCY],
					[CSCCY],
					[CROE]=			AVG([CROE]),
					[SSS]=			AVG([SSS]),
					[AFCP],
					[CND],
					[CPTT-I-O]=		SUM([CPTT-I-O]),
					[CPTT-F-O]=		SUM([CPTT-F-O]),
					[CPTT-FNLB-O]=	SUM([CPTT-FNLB-O]),
					[CPTT-VAT-O]=	SUM([CPTT-VAT-O]),
					[CPTT-F-NOVAT-O]=	SUM([CPTT-F-NOVAT-O]),
					[CPTT-F-VATEX-O]=	SUM([CPTT-F-VATEX-O]),
					[CPTD-I-O]=		SUM([CPTT-I-O]),
					[CPTD-F-O]=		SUM([CPTT-F-O]),
					[COS-I-O]=		SUM([COS-I-O]),
					[COS-F-O]=		SUM([COS-F-O]),
					[CIN-I-O]=		SUM([CIN-I-O]),
					[CIN-F-O]=		SUM([CIN-F-O]),
					[CRCHTT-O]=		SUM([CRCHTT-O]),
					[CRCH-O]=		SUM([CRCH-O]),
					[CEDTT-O]=		SUM([CEDTT-O]),
					[CED-O]=		SUM([CED-O]),
					[CROCTT-O]=		SUM([CROCTT-O]),
					[CROC-O]=		SUM([CROC-O]),
					[CPTT-I-S]=		SUM([CPTT-I-S]),
					[CPTT-F-S]=		SUM([CPTT-F-S]),
					[CPTT-FNLB-S]=	SUM([CPTT-FNLB-S]),
					[CPTT-VAT-S]=	SUM([CPTT-VAT-S]),
					[CPTT-F-NOVAT-S]=	SUM([CPTT-F-NOVAT-S]),
					[CPTT-F-VATEX-S]=	SUM([CPTT-F-VATEX-S]),
					[CPTD-I-S]=		SUM([CPTT-I-S]),
					[CPTD-F-S]=		SUM([CPTT-F-S]),
					[COS-I-S]=		SUM([COS-I-S]),
					[COS-F-S]=		SUM([COS-F-S]),
					[CIN-I-S]=		SUM([CIN-I-S]),
					[CIN-F-S]=		SUM([CIN-F-S]),
					[CRCHTT-S]=		SUM([CRCHTT-S]),
					[CRCH-S]=		SUM([CRCH-S]),
					[CEDTT-S]=		SUM([CEDTT-S]),
					[CED-S]=		SUM([CED-S]),
					[CROCTT-S]=		SUM([CROCTT-S]),
					[CROC-S]=		SUM([CROC-S]),
					[SSY]
				FROM	[lp7].[Claims] clms
				WHERE	[IsTransferring] = 1
				GROUP BY 
					[UMR],
					[CRR],
					[UCR],
					[COR],
					[MCR],
					[OSND],
					[SNAD],
					[SYN],
					[LSYN],
					[TPM],
					[MOP],
					[CTT],
					[RIT],
					[LOD/RAD],
					[RCC-C],
					[CFIL1],
					[CFIL2],
					[CRRL],
					[TD],
					[YOA],
					[COCCY],
					[CSCCY],
					[AFCP],
					[CND],
					[SSY]
				HAVING	SUM([CPTT-I-O]) <> 0
				OR		SUM([CPTT-F-O]) <> 0
				OR		SUM([COS-I-O]) <> 0
				OR		SUM([COS-F-O]) <> 0
	
			) agg_to_remove_multiple_lines_on_a_snad
		
	) allow_window_functions_to_sum_from_previous_periods
	WHERE [TD] BETWEEN @dtTransactionsFrom AND @dtTransactionsTo 
	
	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

	UPDATE STATISTICS [lp7].[Monthly_Master_Claims]

	---------------Validation Errors------------------------------

	--block claims are often positive but fail validation
	UPDATE	clms
	SET		[COS-I-O] = 0,
			[CIN-I-O] = clms.[CIN-I-O] - clms.[COS-I-O]
	FROM	[lp7].[Monthly_Master_Claims] clms
	WHERE	[COS-I-O] > 0

	UPDATE	clms
	SET		[COS-F-O] = 0,
			[CIN-F-O] = clms.[CIN-F-O] - clms.[COS-F-O]
	FROM	[lp7].[Monthly_Master_Claims] clms
	WHERE	[COS-F-O] > 0

	UPDATE	clms
	SET		[CPTD-I-O] = 0,
			[CIN-I-O] = clms.[CIN-I-O] - clms.[CPTD-I-O]
	FROM	[lp7].[Monthly_Master_Claims] clms
	WHERE	[CPTD-I-O] > 0

	UPDATE	clms
	SET		[CPTD-F-O] = 0,
			[CIN-F-O] = clms.[CIN-F-O] - clms.[CPTD-F-O]
	FROM	[lp7].[Monthly_Master_Claims] clms
	WHERE	[CPTD-F-O] > 0


	UPDATE	clms
	SET		[COS-I-S] = 0,
			[CIN-I-S] = clms.[CIN-I-S] - clms.[COS-I-S]
	FROM	[lp7].[Monthly_Master_Claims] clms
	WHERE	[COS-I-S] > 0

	UPDATE	clms
	SET		[COS-F-S] = 0,
			[CIN-F-S] = clms.[CIN-F-S] - clms.[COS-F-S]
	FROM	[lp7].[Monthly_Master_Claims] clms
	WHERE	[COS-F-S] > 0

	UPDATE	clms
	SET		[CPTD-I-S] = 0,
			[CIN-I-S] = clms.[CIN-I-S] - clms.[CPTD-I-S]
	FROM	[lp7].[Monthly_Master_Claims] clms
	WHERE	[CPTD-I-S] > 0

	UPDATE	clms
	SET		[CPTD-F-S] = 0,
			[CIN-F-S] = clms.[CIN-F-S] - clms.[CPTD-F-S]
	FROM	[lp7].[Monthly_Master_Claims] clms
	WHERE	[CPTD-F-S] > 0
	--block claims are often positive but fail validation


	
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

