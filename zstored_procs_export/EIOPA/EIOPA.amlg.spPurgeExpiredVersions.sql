-- Database: EIOPA
-- Schema: amlg
-- Procedure: spPurgeExpiredVersions


CREATE PROCEDURE [amlg].[spPurgeExpiredVersions]
	(
		@intChunkSize INT = 5000000
	)
AS
	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-11-26	Max Hill			Remove old minor versions of snapshot data
	**		2020-01-07	Max Hill			Add snapFinancials
	**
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
		@vdt_data_datetime = CURRENT_TIMESTAMP

BEGIN TRY 
	--------------------------------------------------------------------------------------------
	DECLARE @intChunk INT
	
	SET @intChunk = 1
	WHILE @intChunk != 0
	BEGIN
		DELETE TOP (@intChunkSize) snap
		FROM	[amlg].[snapFinancials] snap 
		JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = snap.[InsertAuditKey] 
		WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 0
		
		SET	@intChunk = ROWCOUNT_BIG()
		SET @vn_rows_processed = @vn_rows_processed + @intChunk
	END

	SET @intChunk = 1
	WHILE @intChunk != 0
	BEGIN
		DELETE TOP (@intChunkSize) snap
		FROM	[amlg].[snapFutureInceptedPremium] snap 
		JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = snap.[InsertAuditKey] 
		WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 0
		
		SET	@intChunk = ROWCOUNT_BIG()
		SET @vn_rows_processed = @vn_rows_processed + @intChunk
	END

	SET @intChunk = 1
	WHILE @intChunk != 0
	BEGIN
		DELETE TOP (@intChunkSize) snap
		FROM	[amlg].[snapBoundButNotIncepted] snap 
		JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = snap.[InsertAuditKey] 
		WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 0
		
		SET	@intChunk = ROWCOUNT_BIG()
		SET @vn_rows_processed = @vn_rows_processed + @intChunk
	END

	SET @intChunk = 1
	WHILE @intChunk != 0
	BEGIN
		DELETE TOP (@intChunkSize) snap
		FROM	[amlg].[snapLossPick] snap 
		JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = snap.[InsertAuditKey] 
		WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 0
		
		SET	@intChunk = ROWCOUNT_BIG()
		SET @vn_rows_processed = @vn_rows_processed + @intChunk
	END

	SET @intChunk = 1
	WHILE @intChunk != 0
	BEGIN
		DELETE TOP (@intChunkSize) snap
		FROM	[amlg].[snapTechnicalProvisions] snap 
		JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = snap.[InsertAuditKey] 
		WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 0
		
		SET	@intChunk = ROWCOUNT_BIG()
		SET @vn_rows_processed = @vn_rows_processed + @intChunk
	END

	SET @intChunk = 1
	WHILE @intChunk != 0
	BEGIN
		DELETE TOP (@intChunkSize) snap
		FROM	[amlg].[snapPrudenceMarginInReserves] snap 
		JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = snap.[InsertAuditKey] 
		WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 0
		
		SET	@intChunk = ROWCOUNT_BIG()
		SET @vn_rows_processed = @vn_rows_processed + @intChunk
	END

	SET @intChunk = 1
	WHILE @intChunk != 0
	BEGIN
		DELETE TOP (@intChunkSize) snap
		FROM	[amlg].[snapRIPremiumLODRenewal] snap 
		JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = snap.[InsertAuditKey] 
		WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 0
		
		SET	@intChunk = ROWCOUNT_BIG()
		SET @vn_rows_processed = @vn_rows_processed + @intChunk
	END

	SET @intChunk = 1
	WHILE @intChunk != 0
	BEGIN
		DELETE TOP (@intChunkSize) snap
		FROM	[amlg].[snapClaimDiscountFactor] snap 
		JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = snap.[InsertAuditKey] 
		WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 0
		
		SET	@intChunk = ROWCOUNT_BIG()
		SET @vn_rows_processed = @vn_rows_processed + @intChunk
	END

	SET @intChunk = 1
	WHILE @intChunk != 0
	BEGIN
		DELETE TOP (@intChunkSize) snap
		FROM	[amlg].[snapPremiumDiscountFactor] snap 
		JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = snap.[InsertAuditKey] 
		WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 0
		
		SET	@intChunk = ROWCOUNT_BIG()
		SET @vn_rows_processed = @vn_rows_processed + @intChunk
	END

	SET @intChunk = 1
	WHILE @intChunk != 0
	BEGIN
		DELETE TOP (@intChunkSize) snap
		FROM	[amlg].[snapEventNotInData] snap 
		JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = snap.[InsertAuditKey] 
		WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 0
		
		SET	@intChunk = ROWCOUNT_BIG()
		SET @vn_rows_processed = @vn_rows_processed + @intChunk
	END

	SET @intChunk = 1
	WHILE @intChunk != 0
	BEGIN
		DELETE TOP (@intChunkSize) snap
		FROM	[amlg].[snapGlobalVariable] snap 
		JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = snap.[InsertAuditKey] 
		WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 0
		
		SET	@intChunk = ROWCOUNT_BIG()
		SET @vn_rows_processed = @vn_rows_processed + @intChunk
	END

	SET @intChunk = 1
	WHILE @intChunk != 0
	BEGIN
		DELETE TOP (@intChunkSize) snap
		FROM	[amlg].[snapRiskMargin] snap 
		JOIN	[amlg].[dimAudit] aud ON aud.AuditKey = snap.[InsertAuditKey] 
		WHERE	(aud.[IsLatest] | aud.[IsMajorVersion]) = 0
		
		SET	@intChunk = ROWCOUNT_BIG()
		SET @vn_rows_processed = @vn_rows_processed + @intChunk
	END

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
        
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();
                
	/*Update etl_controller:*/
    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id
            
	/*Log error in error_log table */
    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'
			
	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

