-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_FDR_AuditNumber


CREATE   PROCEDURE [dbo].[usp_update_FDR_AuditNumber]
AS
/*************************************************************************************************
**
** 2024/10/10 Iryna Deina, Vladimir Savchuk 
** The proc populated FDR_AuditNumber for existing records
** 
*************************************************************************************************/
SET NOCOUNT ON
SET XACT_ABORT ON

-- variable declarations for ETL Controller logging
DECLARE @vs_process_name			VARCHAR(100) ,
		@vn_last_processed_event_id BIGINT ,
		@vn_max_event_id			BIGINT ,
		@vdt_process_start_datetime	DATETIME ,
		@vdt_process_end_datetime	DATETIME ,
		@vn_rows_processed			BIGINT ,
		@vdt_data_datetime			DATETIME ,
		@vs_user_message			VARCHAR(8000) ,
		@vn_error					INT ,
		@vn_error_severity			INT ,
		@vn_error_state				INT ,
		@vs_object_name				VARCHAR(50)

SET @vn_error                   = 0
SET @vs_process_name            = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
SET @vn_rows_processed          = 0
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
-- main processing logic
DECLARE @StartExec_datetime DATETIME =  GETDATE()
DECLARE @EndExec_datetime	DATETIME =  GETDATE()
DECLARE @vdt_partition_date DATETIME = (SELECT  current_partition_date
										  FROM  EDW_PREPROD.dbo.partition_manager
										 WHERE  table_name = 'ALL' )
DECLARE @Curr					CURSOR
DECLARE @accounting_period_date	DATE
DECLARE @MAX_FDR_AuditNumber	BIGINT
DECLARE @Dates					TABLE (accounting_period_date DATE)
DECLARE @PrintText				VARCHAR(MAX)

-------------------------------------------------------------------------------
DROP TABLE IF EXISTS ##accounting_period_date_list

SELECT DISTINCT accounting_period_date = CONVERT(DATE,accounting_period_date)
  INTO ##accounting_period_date_list
  FROM (
		SELECT DISTINCT accounting_period_date FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT		with (nolock)	WHERE FDR_AuditNumber IS NULL UNION
		SELECT DISTINCT accounting_period_date FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_IN		with (nolock)	WHERE FDR_AuditNumber IS NULL UNION
		SELECT DISTINCT accounting_period_date FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_OUT	with (nolock)	WHERE FDR_AuditNumber IS NULL UNION
		------
		SELECT DISTINCT accounting_period_date FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM			with (nolock)	WHERE FDR_AuditNumber IS NULL UNION
		SELECT DISTINCT accounting_period_date FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN		with (nolock)	WHERE FDR_AuditNumber IS NULL UNION
		SELECT DISTINCT accounting_period_date FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_OUT		with (nolock)	WHERE FDR_AuditNumber IS NULL UNION
		------
		SELECT DISTINCT accounting_period_date FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING		with (nolock)	WHERE FDR_AuditNumber IS NULL UNION
		SELECT DISTINCT accounting_period_date FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN	with (nolock)	WHERE FDR_AuditNumber IS NULL UNION
		SELECT DISTINCT accounting_period_date FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_OUT	with (nolock)	WHERE FDR_AuditNumber IS NULL
		) as l

-------------------------------------------------------------------------------
SET @Curr = CURSOR FOR
			SELECT accounting_period_date
			  FROM ##accounting_period_date_list
			 ORDER BY accounting_period_date

 OPEN @Curr
FETCH NEXT
 FROM @Curr INTO @accounting_period_date
WHILE @@FETCH_STATUS = 0
BEGIN
	IF DATEDIFF(MINUTE,@StartExec_datetime, @EndExec_datetime) >= 120
	BEGIN
	-------------------------------------------------------
	-- Gather info for etl_controller logging
		SELECT  @vdt_data_datetime		= (SELECT sql_date FROM ETL.dbo.day WHERE today = 1);
		SET @vn_rows_processed			= @@ROWCOUNT
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime   = CURRENT_TIMESTAMP
		SET @vn_max_event_id            = ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
   
		-- Update etl_controller, flag SUCCESS
		EXEC etl.dbo.update_etl_controller 
		@ps_process_name            = @vs_process_name,
		@pn_rows_processed          = @vn_rows_processed,
		@pdt_data_datetime          = @vdt_data_datetime,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_process_end_datetime   = @vdt_process_end_datetime,
		@pn_error_number            = @vn_error,
		@ps_comment                 = NULL,
		@pn_max_processed_event_id  = @vn_max_event_id
		-------------------------------------------------------
		SET @PrintText = (SELECT TXT=LEFT(CONCAT('accounting_period_date: ',min_calc_period,' between ',max_calc_period,' , periods_count= ',cnt),255)
						  FROM (
							   SELECT min_calc_period=CONVERT(NVARCHAR(10),MIN(accounting_period_date),23)
									 ,max_calc_period=CONVERT(NVARCHAR(10),MAX(accounting_period_date),23)
									 ,cnt=CONVERT(NVARCHAR(10),COUNT(*)) 
								 FROM @Dates 
							    WHERE accounting_period_date < @accounting_period_date
								) AS s
						 );
		PRINT @PrintText + ' !!STOP RUNNING : '+convert(nvarchar(10),@accounting_period_date,23)+'!!'
		RETURN
	END

	BEGIN TRANSACTION
	--------------------------------------------------------------------------------------------------
	 UPDATE rsda
		SET FDR_AuditNumber = rsda.FDR_AuditNumber_NEW
	   FROM (
		SELECT	FDR_AuditNumber,
				FDR_AuditNumber_NEW = CONCAT(FORMAT(CONVERT(DATE,accounting_period_date),'yyyyMMdd')
											,1
											,FORMAT(ROW_NUMBER() OVER (PARTITION BY CONVERT(DATE,accounting_period_date) ORDER BY source_key, transaction_date),'0000000000'))
 	      FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
	     WHERE  CONVERT(DATE,accounting_period_date) = @accounting_period_date
		) AS rsda
		OPTION (RECOMPILE)


		SET @MAX_FDR_AuditNumber = (SELECT MAX(FDR_AuditNumber) 
									  FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
									 WHERE accounting_period_date >= @vdt_partition_date 
										AND CONVERT(DATE,accounting_period_date) = @accounting_period_date
										AND LEFT(FDR_AuditNumber,8) = FORMAT(@accounting_period_date,'yyyyMMdd') )
		IF  @MAX_FDR_AuditNumber IS NULL
		BEGIN
			SET @MAX_FDR_AuditNumber = CONVERT(BIGINT,CONCAT(FORMAT(CONVERT(DATE,getdate()),'yyyyMMdd') ,1 ,'0000000000'))
		END

	 UPDATE rsda_in
		SET FDR_AuditNumber = ISNULL(FDR_AuditNumber, rsda_in.FDR_AuditNumber_NEW)
	   FROM (
		SELECT	FDR_AuditNumber,
				FDR_AuditNumber_NEW = @MAX_FDR_AuditNumber +
									  ROW_NUMBER() OVER (PARTITION BY CONVERT(DATE,accounting_period_date) ORDER BY source_key, transaction_date)
 	      FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_IN
	     WHERE  CONVERT(DATE,accounting_period_date) = @accounting_period_date
		) AS rsda_in
		OPTION (RECOMPILE)

		SET @MAX_FDR_AuditNumber = @MAX_FDR_AuditNumber + @@ROWCOUNT

	 UPDATE rsda_out
		SET FDR_AuditNumber = ISNULL(FDR_AuditNumber, rsda_out.FDR_AuditNumber_NEW)
	   FROM (
		SELECT	FDR_AuditNumber,
				FDR_AuditNumber_NEW = @MAX_FDR_AuditNumber +
									  ROW_NUMBER() OVER (PARTITION BY CONVERT(DATE,accounting_period_date) ORDER BY source_key, transaction_date)
 	      FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_OUT
	     WHERE  CONVERT(DATE,accounting_period_date) = @accounting_period_date
		) AS rsda_out
		OPTION (RECOMPILE)	
	
	--------------------------------------------------------------------------------------------------
	 UPDATE rsdc
		SET FDR_AuditNumber = rsdc.FDR_AuditNumber_NEW
	   FROM (
		SELECT	FDR_AuditNumber,
				FDR_AuditNumber_NEW = CONCAT(FORMAT(CONVERT(DATE,accounting_period_date),'yyyyMMdd')
											,2
											,FORMAT(ROW_NUMBER() OVER (PARTITION BY CONVERT(DATE,accounting_period_date) ORDER BY source_key, transaction_date),'0000000000'))
 	      FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
	     WHERE  CONVERT(DATE,accounting_period_date) = @accounting_period_date
		) AS rsdc
		OPTION (RECOMPILE)
	

		SET @MAX_FDR_AuditNumber = (SELECT MAX(FDR_AuditNumber) 
									  FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
									 WHERE accounting_period_date >= @vdt_partition_date 
									   AND CONVERT(DATE,accounting_period_date) = @accounting_period_date
									   AND LEFT(FDR_AuditNumber,8) = FORMAT(@accounting_period_date,'yyyyMMdd') )
		IF  @MAX_FDR_AuditNumber IS NULL
		BEGIN
			SET @MAX_FDR_AuditNumber = CONVERT(BIGINT,CONCAT(FORMAT(CONVERT(DATE,getdate()),'yyyyMMdd') ,2 ,'0000000000'))
		END		

	 UPDATE rsdc_in
		SET FDR_AuditNumber = ISNULL(FDR_AuditNumber, rsdc_in.FDR_AuditNumber_NEW)
	   FROM (
		SELECT	FDR_AuditNumber,
				FDR_AuditNumber_NEW = @MAX_FDR_AuditNumber +
									  ROW_NUMBER() OVER (PARTITION BY CONVERT(DATE,accounting_period_date) ORDER BY source_key, transaction_date)
 	      FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN
	     WHERE  CONVERT(DATE,accounting_period_date) = @accounting_period_date
		) AS rsdc_in
		OPTION (RECOMPILE)

		SET @MAX_FDR_AuditNumber = @MAX_FDR_AuditNumber + @@ROWCOUNT
		
	 UPDATE rsdc_out
		SET FDR_AuditNumber = ISNULL(FDR_AuditNumber, rsdc_out.FDR_AuditNumber_NEW)
	   FROM (
		SELECT	FDR_AuditNumber,
				FDR_AuditNumber_NEW = @MAX_FDR_AuditNumber +
									  ROW_NUMBER() OVER (PARTITION BY CONVERT(DATE,accounting_period_date) ORDER BY source_key, transaction_date)
 	      FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_OUT
	     WHERE  CONVERT(DATE,accounting_period_date) = @accounting_period_date
		) AS rsdc_out
		OPTION (RECOMPILE)

	--------------------------------------------------------------------------------------------------
	 UPDATE rsdu
		SET FDR_AuditNumber = rsdu.FDR_AuditNumber_NEW
	   FROM (
		SELECT  FDR_AuditNumber,
				FDR_AuditNumber_NEW = CONCAT(FORMAT(CONVERT(DATE,accounting_period_date),'yyyyMMdd')
											,3
											,FORMAT(ROW_NUMBER() OVER (PARTITION BY CONVERT(DATE,accounting_period_date) ORDER BY source_key, transaction_date),'0000000000'))
 	      FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
	     WHERE  CONVERT(DATE,accounting_period_date) = @accounting_period_date
		) AS rsdu
		OPTION (RECOMPILE)
	

		SET @MAX_FDR_AuditNumber = (SELECT MAX(FDR_AuditNumber) 
									  FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
									 WHERE accounting_period_date >= @vdt_partition_date 
										AND CONVERT(DATE,accounting_period_date) = @accounting_period_date 
										AND LEFT(FDR_AuditNumber,8) = FORMAT(@accounting_period_date,'yyyyMMdd') )
		IF  @MAX_FDR_AuditNumber IS NULL
		BEGIN
			SET @MAX_FDR_AuditNumber = CONVERT(BIGINT,CONCAT(FORMAT(CONVERT(DATE,getdate()),'yyyyMMdd') ,3 ,'0000000000'))
		END		

	 UPDATE rsdu_in
		SET FDR_AuditNumber = ISNULL(FDR_AuditNumber, rsdu_in.FDR_AuditNumber_NEW)
	   FROM (
		SELECT	FDR_AuditNumber,
				FDR_AuditNumber_NEW = @MAX_FDR_AuditNumber +
									  ROW_NUMBER() OVER (PARTITION BY CONVERT(DATE,accounting_period_date) ORDER BY source_key, transaction_date)
 	      FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN
	     WHERE  CONVERT(DATE,accounting_period_date) = @accounting_period_date
		) AS rsdu_in
		OPTION (RECOMPILE)

		SET @MAX_FDR_AuditNumber = @MAX_FDR_AuditNumber + @@ROWCOUNT
		
	 UPDATE rsdu_out
		SET FDR_AuditNumber = ISNULL(FDR_AuditNumber, rsdu_out.FDR_AuditNumber_NEW)
	   FROM (
		SELECT	FDR_AuditNumber,
				FDR_AuditNumber_NEW = @MAX_FDR_AuditNumber +
									  ROW_NUMBER() OVER (PARTITION BY CONVERT(DATE,accounting_period_date) ORDER BY source_key, transaction_date)
 	      FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_OUT
	     WHERE  CONVERT(DATE,accounting_period_date) = @accounting_period_date
		) AS rsdu_out
		OPTION (RECOMPILE)

	--------------------------------------------------------------------------------------------------
	COMMIT

	SET @EndExec_datetime = GETDATE()
	INSERT INTO @Dates (accounting_period_date) VALUES(@accounting_period_date)
    FETCH  NEXT FROM @Curr INTO @accounting_period_date
END
CLOSE @Curr
DEALLOCATE @Curr

SET @PrintText = (SELECT TXT=LEFT(CONCAT('accounting_period_date: ',min_calc_period,' between ',max_calc_period,' , periods_count= ',cnt),255)
				    FROM (
						SELECT min_calc_period=CONVERT(NVARCHAR(10),MIN(accounting_period_date),23)
							  ,max_calc_period=CONVERT(NVARCHAR(10),MAX(accounting_period_date),23)
							  ,cnt=CONVERT(NVARCHAR(10),COUNT(*)) 
						  FROM @Dates
						) AS s
					);
PRINT @PrintText;
-- end main processing

	-- Gather info for etl_controller logging
	SET @vn_rows_processed			= @@ROWCOUNT
	SET @vn_last_processed_event_id = SCOPE_IDENTITY()
	SET @vdt_process_end_datetime   = CURRENT_TIMESTAMP
	SET @vn_max_event_id            = ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
	SELECT  @vdt_data_datetime		= (SELECT sql_date FROM ETL.dbo.day WHERE today = 1);	

	-- Update etl_controller, flag SUCCESS
	EXEC etl.dbo.update_etl_controller 
	@ps_process_name            = @vs_process_name,
	@pn_rows_processed          = @vn_rows_processed,
	@pdt_data_datetime          = @vdt_data_datetime,
	@pdt_process_start_datetime = @vdt_process_start_datetime,
	@pdt_process_end_datetime   = @vdt_process_end_datetime,
	@pn_error_number            = @vn_error,
	@ps_comment                 = NULL,
	@pn_max_processed_event_id  = @vn_max_event_id
END TRY

BEGIN CATCH
	IF @@TRANCOUNT > 0
	BEGIN
	ROLLBACK TRANSACTION;
	END
	
	-- Gather info for etl_controller logging
	SET @vn_error                 = ERROR_NUMBER()
	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message          = ERROR_MESSAGE()

	-- Update etl_controller, flag FAILURE
	EXEC etl.dbo.update_etl_controller 
	@ps_process_name            = @vs_process_name,
	@pn_rows_processed          = @vn_rows_processed,
	@pdt_process_start_datetime = @vdt_process_start_datetime,
	@pdt_data_datetime          = @vdt_data_datetime,
	@pdt_process_end_datetime   = @vdt_process_end_datetime,
	@pn_error_number            = @vn_error,
	@ps_comment                 = @vs_user_message,
	@pn_max_processed_event_id  = @vn_max_event_id

	-- Log FAILURE in error_log table
	EXEC etl.dbo.insert_error_log 
	@process_name = @vs_process_name,
	@object_name  = @vs_object_name,
	@user_message = @vs_user_message,
	@status       = 0,
	@remedy       = 'Contact EDW2 team'

	SET @PrintText = (SELECT TXT=LEFT(CONCAT('accounting_period_date: ',min_calc_period,' between ',max_calc_period,' , periods_count= ',cnt),255)
						FROM (
							SELECT min_calc_period=CONVERT(NVARCHAR(10),MIN(accounting_period_date),23)
								  ,max_calc_period=CONVERT(NVARCHAR(10),MAX(accounting_period_date),23)
								  ,cnt=CONVERT(NVARCHAR(10),COUNT(*)) 
							  FROM @Dates 
							 WHERE accounting_period_date < @accounting_period_date
							) AS s
					 );
	PRINT @PrintText;

	-- Raise error to SQL Agent
	SET @vn_error_severity	= ERROR_SEVERITY()
	SET @vn_error_state		= ERROR_STATE()
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
END CATCH