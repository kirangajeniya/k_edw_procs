-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_ActiveTriage



CREATE PROCEDURE [lp7].[sp_ActiveTriage]
	(
		@dtTransfer DATETIME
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
	--------------------

	UPDATE	clms
	SET		[IsActive] =	CASE 
							WHEN	clms.[CST] <> 'Closed' THEN 1
							WHEN	os.[COR] IS NOT NULL THEN 1
							WHEN	post_p7.[COR] IS NOT NULL THEN 1
							ELSE	0
							END,
			[ActiveLogic]=	CASE
							WHEN	clms.[CST] <> 'Closed' THEN 'Open Status'
							WHEN	os.[COR] IS NOT NULL THEN 'OS reserve'
							WHEN	post_p7.[COR] IS NOT NULL THEN 'Movement after Part 7 transfer'
							END
	FROM	[lp7].[Claims] clms
	LEFT JOIN
	(
		SELECT	[COR]
		FROM	[lp7].[Claims] 
		GROUP BY [COR]
		HAVING	ISNULL(SUM([COS-F-O]), 0) <> 0 
			AND ISNULL(SUM([COS-I-O]), 0) <> 0
	) os ON os.[COR] = clms.[COR]
	LEFT JOIN
	(
		SELECT	[COR]
		FROM	[lp7].[Claims] 
		WHERE	[TD] >= @dtTransfer
		AND		[IsTransferring] = 1
		--Include any movement at all with no value filters
		GROUP BY [COR]
	) post_p7 ON post_p7.[COR] = clms.[COR]
	WHERE clms.[IsActive] IS NULL


	UPDATE	prems 
	SET		[IsActive] =	CASE
							WHEN	prems.[EXP] >= @dtTransfer	
								OR	ISNULL(decs.[MaxDecExp], '1800-01-01') >= @dtTransfer	
								OR	receivables.[OSND] IS NOT NULL
								OR	openclaims.[OSND] IS NOT NULL
								OR	defpc.[OSND] IS NOT NULL
								OR	post_p7.[OSND] IS NOT NULL
							THEN 1
							ELSE 0
							END,
			[ActiveLogic]=	CASE
							WHEN	prems.[EXP] >= @dtTransfer THEN 'Master Not Expired'
							WHEN	ISNULL(decs.[MaxDecExp], '1800-01-01') >= @dtTransfer THEN 'Decs Not Expired'	
							WHEN	receivables.[OSND] IS NOT NULL THEN 'Receivable Transferring Premium'
							WHEN	openclaims.[OSND] IS NOT NULL THEN 'Open Transferring Claim'
							WHEN	defpc.[OSND] IS NOT NULL THEN 'Deferred Profit Comission'
							WHEN	post_p7.[OSND] IS NOT NULL THEN 'Movement after Part 7 transfer'
							END
	FROM	[lp7].[Premiums] prems
	LEFT JOIN 
		(
			SELECT	[OSND]
			FROM	[lp7].[Premiums] 
			WHERE	[IsTransferring] = 1
			GROUP BY [OSND]
			HAVING SUM(ISNULL([GP-O], 0)) <> SUM(ISNULL([GPRTT-O], 0))
		) receivables ON receivables.[OSND] = prems.[OSND] 
	LEFT JOIN 
		(
			SELECT	[OSND], [CRR]
			FROM	[lp7].[Claims] 
			WHERE	[IsTransferring] = 1
			AND		[IsActive] = 1
			GROUP BY [OSND], [CRR]
			HAVING (SUM(ISNULL([COS-I-O],0)+ISNULL([COS-F-O],0)) <> 0) OR SUM(CASE WHEN [CST] = 'Open' THEN 1 ELSE 0 END) <> 0
		) openclaims ON openclaims.[OSND] = prems.[OSND] AND openclaims.[CRR] = prems.[CRR]
	LEFT JOIN 
		(
			SELECT	[UMR], MAX([EXP]) [MaxDecExp]
			FROM	[lp7].[Declaration_Premiums]
			WHERE	[IsTransferring] = 1
			GROUP BY [UMR]
		) decs ON decs.[UMR] = prems.[UMR] 
	LEFT JOIN
		(
			SELECT	[OSND]
			FROM	[lp7].[Premiums]
			WHERE	[IsTransferring] = 1
			GROUP BY [OSND]
			HAVING SUM([PCRTT-S]) <> 0
		) defpc ON defpc.[OSND] = prems.[OSND] 
	LEFT JOIN
	(
		SELECT	[OSND]
		FROM	[lp7].[Premiums] 
		WHERE	[TD] >= @dtTransfer
		AND		[IsTransferring] = 1
		--Include any movement at all with no value filters
		GROUP BY [OSND]
	) post_p7 ON post_p7.[OSND] = prems.[OSND]
	WHERE prems.[IsActive] IS NULL


	UPDATE	dec_prems
	SET		[IsActive] = 1,
			[ActiveLogic] = 'Active Master Level UMR'
	FROM	[lp7].[Declaration_Premiums] dec_prems
	WHERE	[UMR] IN
	(
		SELECT	[UMR]
		FROM	[lp7].[Premiums]
		WHERE	[IsTransferring] = 1
		AND		[IsActive] = 1
	)


	UPDATE	dec_clms
	SET		[IsActive] =	CASE 
							WHEN dec_clms.[CST] = 'Closed' AND NOT zero_os.[CHCR] IS NULL THEN 0 
							ELSE 1
							END,
			[ActiveLogic] = CASE 
							WHEN dec_clms.[CST] <> 'Closed' THEN 'Claim not closed'
							WHEN zero_os.[CHCR] IS NULL THEN 'Open reserve'
							END
	FROM	[lp7].[Declaration_Claims] dec_clms
	LEFT JOIN
	(
		SELECT	[CER],
				[CHCR]
		FROM	[lp7].[Declaration_Claims] 
		WHERE	[IsTransferring] = 1
		GROUP BY [CER],
				[CHCR]
		HAVING	ISNULL(SUM([COS-F-S]), 0) = 0 
			AND ISNULL(SUM([COS-I-S]), 0) = 0
	) zero_os ON zero_os.[CER] = dec_clms.[CER] AND zero_os.[CHCR] = dec_clms.[CHCR]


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

