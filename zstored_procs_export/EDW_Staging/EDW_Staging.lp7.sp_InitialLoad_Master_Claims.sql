-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_InitialLoad_Master_Claims


CREATE PROCEDURE [lp7].[sp_InitialLoad_Master_Claims]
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

	INSERT INTO	[lp7].[InitialLoad_Master_Claims]
		(
			[InsertDatetime],
			[UMR],
			[CRR],
			[UCR],
			[COR],
			[MCR],
			[OSND],
			[SYN],
			[LSYN],
			[TPM],
			[MOP],
			[CTT],
			[RIT],
			[LOD/RAD],
			[RCC-C],
			[CFIL],
			[CFIL1],
			[CFIL2],
			[CRRL],
			[YOA],
			[COCCY],
			[CSCCY],
			[SSS],
			[CND],
			[CP7T-I-O],
			[CP7T-F-O],
			[CPTD-I-O],
			[CPTD-F-O],
			[COS-I-O],
			[COS-F-O],
			[CIN-I-O],
			[CIN-F-O],
			[CRCH-O],
			[CED-O],
			[CROC-O],
			[CP7T-I-S],
			[CP7T-F-S],
			[CPTD-I-S],
			[CPTD-F-S],
			[COS-I-S],
			[COS-F-S],
			[CIN-I-S],
			[CIN-F-S],
			[CRCH-S],
			[CED-S],
			[CROC-S],
			[SSY],
			[RID],
			[CRI]
		)
	SELECT
		[InsertDatetime] = @dtGetDate,
		[UMR],
		[CRR],
		[UCR],
		[COR],
		[MCR],
		[OSND],
		[SYN],
		[LSYN],
		[TPM],
		[MOP],
		[CTT],
		[RIT],
		[LOD/RAD],
		[RCC-C],
		[CFIL],
		[CFIL1],
		[CFIL2],
		[CRRL],
		[YOA],
		[COCCY],
		[CSCCY],
		AVG([SSS]) [SSS],
		[CND],
		ISNULL(SUM(CASE WHEN [TD] <= @dtTransfer THEN [CPTT-I-O] ELSE 0 END), 0.0001) [CP7T-I-O],
		ISNULL(SUM(CASE WHEN [TD] <= @dtTransfer THEN [CPTT-F-O] ELSE 0 END), 0.0001) [CP7T-F-O],		
		ISNULL(SUM([CPTT-I-O]), 0.0001) [CPTD-I-O],
		ISNULL(SUM([CPTT-F-O]), 0.0001) [CPTD-F-O],
		ISNULL(SUM([COS-I-O]), 0.0001) [COS-I-O],
		ISNULL(SUM([COS-F-O]), 0.0001) [COS-F-O],
		ISNULL(SUM([CIN-I-O]), 0.0001) [CIN-I-O],
		ISNULL(SUM([CIN-F-O]), 0.0001) [CIN-F-O],
		ISNULL(SUM([CRCH-O]), 0.0001) [CRCH-O],
		ISNULL(SUM([CED-O]), 0.0001) [CED-O],
		ISNULL(SUM([CROC-O]), 0.0001) [CROC-O],
		ISNULL(SUM(CASE WHEN [TD] <= @dtTransfer THEN [CPTT-I-S] ELSE 0 END), 0.0001) [CP7T-I-S],
		ISNULL(SUM(CASE WHEN [TD] <= @dtTransfer THEN [CPTT-F-S] ELSE 0 END), 0.0001) [CP7T-F-S],
		ISNULL(SUM([CPTT-I-S]), 0.0001) [CPTD-I-S],
		ISNULL(SUM([CPTT-F-S]), 0.0001) [CPTD-F-S],
		ISNULL(SUM([COS-I-S]), 0.0001) [COS-I-S],
		ISNULL(SUM([COS-F-S]), 0.0001) [COS-F-S],
		ISNULL(SUM([CIN-I-S]), 0.0001) [CIN-I-S],
		ISNULL(SUM([CIN-F-S]), 0.0001) [CIN-F-S],
		ISNULL(SUM([CRCH-S]), 0.0001) [CRCH-S],
		ISNULL(SUM([CED-S]), 0.0001) [CED-S],
		ISNULL(SUM([CROC-S]), 0.0001) [CROC-S],
		[SSY],
		[RID] = --limited to 80 characters so lose superfluous key fields 
				--[UMR]+'&'+ --UCR always attaches to one UMR
				[UCR]+'&'+
				[COR]+'&'+
				--[MCR]+'&'+ --this is shortened version of COR
				[OSND]+'&'+
				--[SYN]+'&'+ --always 2232
				[RCC-C]+'&'+
				[CFIL1]+'&'+
				[CFIL2]+'&'+
				[CRRL]+'&'+
				[COCCY]+'&'+
				[CSCCY],

		[CRI] = 'S'
	FROM	[lp7].[Claims] clms
	WHERE	[IsTransferring] = 1
	AND		[IsActive] = 1
	AND		[TD] <= @dtTransactionsTo

	AND NOT EXISTS
		(
			SELECT	*
			FROM	[lp7].[InitialLoad_Master_Claims] ilmc
			WHERE	ilmc.[RID] =	--[UMR]+'&'+ --UCR always attaches to one UMR
									clms.[UCR]+'&'+
									clms.[COR]+'&'+
									--[MCR]+'&'+ --this is shortened version of COR
									clms.[OSND]+'&'+
									--[SYN]+'&'+ --always 2232
									clms.[RCC-C]+'&'+
									clms.[CFIL1]+'&'+
									clms.[CFIL2]+'&'+
									clms.[CRRL]+'&'+
									clms.[COCCY]+'&'+
									clms.[CSCCY]
		)
	GROUP BY
		[UMR],
		[CRR],
		[UCR],
		[COR],
		[MCR],
		[OSND],
		[SYN],
		[LSYN],
		[TPM],
		[MOP],
		[CTT],
		[RIT],
		[LOD/RAD],
		[RCC-C],
		[CFIL],
		[CFIL1],
		[CFIL2],
		[CRRL],
		[YOA],
		[COCCY],
		[CSCCY],
		[CND],
		[SSY]
		
	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

	UPDATE STATISTICS [lp7].[InitialLoad_Master_Claims]

	---------------Validation Errors------------------------------

	--block claims are often positive but fail validation

	UPDATE	clms
	SET		[COS-I-O] = 0,
			[CIN-I-O] = clms.[CIN-I-O] - clms.[COS-I-O]
	FROM	[lp7].[InitialLoad_Master_Claims] clms
	WHERE	[COS-I-O] > 0

	UPDATE	clms
	SET		[COS-F-O] = 0,
			[CIN-F-O] = clms.[CIN-F-O] - clms.[COS-F-O]
	FROM	[lp7].[InitialLoad_Master_Claims] clms
	WHERE	[COS-F-O] > 0

	UPDATE	clms
	SET		[CP7T-I-O] = clms.[CP7T-I-O] - clms.[CPTD-I-O],
			[CPTD-I-O] = 0,
			[CIN-I-O] = clms.[CIN-I-O] - clms.[CPTD-I-O]
	FROM	[lp7].[InitialLoad_Master_Claims] clms
	WHERE	[CPTD-I-O] > 0

	UPDATE	clms
	SET		[CP7T-F-O] = clms.[CP7T-F-O] - clms.[CPTD-F-O],
			[CPTD-F-O] = 0,
			[CIN-F-O] = clms.[CIN-F-O] - clms.[CPTD-F-O]
	FROM	[lp7].[InitialLoad_Master_Claims] clms
	WHERE	[CPTD-F-O] > 0


	UPDATE	clms
	SET		[COS-I-S] = 0,
			[CIN-I-S] = clms.[CIN-I-S] - clms.[COS-I-S]
	FROM	[lp7].[InitialLoad_Master_Claims] clms
	WHERE	[COS-I-S] > 0

	UPDATE	clms
	SET		[COS-F-S] = 0,
			[CIN-F-S] = clms.[CIN-F-S] - clms.[COS-F-S]
	FROM	[lp7].[InitialLoad_Master_Claims] clms
	WHERE	[COS-F-S] > 0

	UPDATE	clms
	SET		[CP7T-I-S] = clms.[CP7T-I-S] - clms.[CPTD-I-S],
			[CPTD-I-S] = 0,
			[CIN-I-S] = clms.[CIN-I-S] - clms.[CPTD-I-S]
	FROM	[lp7].[InitialLoad_Master_Claims] clms
	WHERE	[CPTD-I-S] > 0

	UPDATE	clms
	SET		[CP7T-F-S] = clms.[CP7T-F-S] - clms.[CPTD-F-S],
			[CPTD-F-S] = 0,
			[CIN-F-S] = clms.[CIN-F-S] - clms.[CPTD-F-S]
	FROM	[lp7].[InitialLoad_Master_Claims] clms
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

