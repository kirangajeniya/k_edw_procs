-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_InitialLoad_Master_Premiums


--EXEC [lp7].[sp_InitialLoad_Master_Premiums] @dtPeriod = '2020-12-21', @dtTransfer = '2020-12-30', @dtGetDate= '2020-12-31'

CREATE PROCEDURE [lp7].[sp_InitialLoad_Master_Premiums]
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

	INSERT INTO	[lp7].[InitialLoad_Master_Premiums]
		(
			[InsertDatetime],
			[UMR],
			[CRR],
			[OSND],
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
			[YOA],
			[INC],
			[EXP],
			[POCCY],
			[PSCCY],
			[UWL],
			[SSS],
			[GP7T-O],
			[GP-O],
			[GPR7-O],
			[GPRTD-O],
			[NP7T-O],
			[NWP-O],
			[NPR7-O],
			[NPRTD-O],
			[BKP],
			[CCM],
			[OD7T-O],
			[OD-O],
			[ODP7T-O],
			[ODPTD-O],
			[PCR7T-O],
			[PCRTT-O],
			[PCP7T-O],
			[PCPTD-O],
			[GP7T-S],
			[GP-S],
			[GPR7-S],
			[GPRTD-S],
			[NP7T-S],
			[NWP-S],
			[NPR7-S],
			[NPRTD-S],
			[OD7T-S],
			[OD-S],
			[ODP7T-S],
			[ODPTD-S],
			[ACSP],
			[PCR7T-S],
			[PCRTT-S],
			[PCP7T-S],
			[PCPTD-S],
			[SSY],
			[RID],
			[CRI]
		)
	SELECT
		[InsertDatetime] = @dtGetDate,
		[UMR],
		MIN([CRR]),
		[OSND],
		[SYN],
		MAX([LSYN]),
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
		[YOA],
		MIN([INC]) [INC],
		MAX([EXP]) [EXP],
		[POCCY],
		[PSCCY],
		[UWL],
		AVG([SSS]) [SSS],
		SUM(CASE WHEN [TD] <= @dtTransfer THEN [GP-O] ELSE 0 END) [GP7T-O],
		SUM([GP-O]) [GP-O],
		SUM(CASE WHEN [TD] <= @dtTransfer THEN [GPRTT-O] ELSE 0 END) [GPR7-O],
		SUM([GPRTT-O]) [GPRTD-O],
		SUM(CASE WHEN [TD] <= @dtTransfer THEN [NWP-O] ELSE 0 END) [NP7T-O],
		SUM([NWP-O]) [NWP-O],
		SUM(CASE WHEN [TD] <= @dtTransfer THEN [NPRTT-O] ELSE 0 END) [NPR7-O],
		SUM([NPRTT-O]) [NPRTD-O],
		AVG([BKP]) [BKP],
		AVG([CCM]) [CCM],
		SUM(CASE WHEN [TD] <= @dtTransfer THEN [OD-O] ELSE 0 END) [OD7T-O],
		SUM([OD-O]) [OD-O],
		SUM(CASE WHEN [TD] <= @dtTransfer THEN [ODPTT-O] ELSE 0 END) [ODP7T-O],
		SUM([ODPTT-O]) [ODPTD-O],
		ISNULL(SUM(CASE WHEN [TD] <= @dtTransfer THEN [PCRTT-O] ELSE 0 END), 0.0001) [PCR7T-O],
		ISNULL(SUM([PCRTT-O]), 0.0001) [PCRTT-O],
		ISNULL(SUM(CASE WHEN [TD] <= @dtTransfer THEN [PCPTT-O] ELSE 0 END), 0.0001) [PCP7T-O],
		ISNULL(SUM([PCPTT-O]), 0.0001) [PCPTD-O],
		SUM(CASE WHEN [TD] <= @dtTransfer THEN [GP-S] ELSE 0 END) [GP7T-S],
		SUM([GP-S]) [GP-S],
		SUM(CASE WHEN [TD] <= @dtTransfer THEN [GPRTT-S] ELSE 0 END) [GPR7-S],
		SUM([GPRTT-S]) [GPRTD-S],
		SUM(CASE WHEN [TD] <= @dtTransfer THEN [NWP-S] ELSE 0 END) [NP7T-S],
		SUM([NWP-S]) [NWP-S],
		SUM(CASE WHEN [TD] <= @dtTransfer THEN [NPRTT-S] ELSE 0 END) [NPR7-S],
		SUM([NPRTT-S]) [NPRTD-S],
		SUM(CASE WHEN [TD] <= @dtTransfer THEN [OD-S] ELSE 0 END) [OD7T-S],
		SUM([OD-S]) [OD-S],
		SUM(CASE WHEN [TD] <= @dtTransfer THEN [ODPTT-S] ELSE 0 END) [ODP7T-S],
		SUM([ODPTT-S]) [ODPTD-S],
		ISNULL(SUM([ACSP]), 0.0001) [ACSP],
		ISNULL(SUM(CASE WHEN [TD] <= @dtTransfer THEN [PCRTT-S] ELSE 0 END), 0.0001) [PCR7T-S],
		ISNULL(SUM([PCRTT-S]), 0.0001) [PCRTT-S],
		ISNULL(SUM(CASE WHEN [TD] <= @dtTransfer THEN [PCPTT-S] ELSE 0 END), 0.0001) [PCP7T-S],
		ISNULL(SUM([PCPTT-S]), 0.0001) [PCPTD-S],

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

		[CRI] = 'S'
	FROM	[lp7].[Premiums] prems
	WHERE	[IsTransferring] = 1
	AND		[IsActive] = 1
	AND		[TD] <= @dtTransactionsTo

	AND NOT EXISTS
		(
			SELECT	*
			FROM	[lp7].[InitialLoad_Master_Premiums] ilmp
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

	GROUP BY /*
		[UMR],
		[OSND],
		[CTT],
		[RIT],
		[LOD/RAD],
		[SYN],
		[RCC],
		[PFIL],
		[PFIL1],
		[PFIL2],
		[UWL],
		[POCCY],
		[PSCCY]*/
		[UMR],
		--[CRR],
		[OSND],
		[SYN],
		--[LSYN],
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
		[YOA],
		--[INC],
		--[EXP],
		[POCCY],
		[PSCCY],
		[UWL],
		[SSY],
		[CRI]
	HAVING SUM([GP-O]) <> 0

	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

	UPDATE STATISTICS [lp7].[InitialLoad_Master_Premiums]

	---------------Validation Errors------------------------------

	--block claims are often positive but fail validation

	UPDATE	prems
	SET		[PCR7T-O] = CASE WHEN [PCR7T-O] < 0 THEN 0 ELSE [PCR7T-O] END,
			[PCRTT-O] = CASE WHEN [PCRTT-O] < 0 THEN 0 ELSE [PCRTT-O] END,
			[PCR7T-S] = CASE WHEN [PCR7T-S] < 0 THEN 0 ELSE [PCR7T-S] END,
			[PCRTT-S] = CASE WHEN [PCRTT-S] < 0 THEN 0 ELSE [PCRTT-S] END
	FROM	[lp7].[InitialLoad_Master_Premiums] prems

	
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

