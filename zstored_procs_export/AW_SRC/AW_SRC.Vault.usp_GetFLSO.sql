-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_GetFLSO



 
 
CREATE  PROC [VAULT].[usp_GetFLSO] @FileId BIGINT 
 
AS

	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@v_source_name VARCHAR(75) , -- source of data
	@v_last_processed_audit_key BIGINT ,
	@v_max_audit_key BIGINT ,
	@v_max_external_event_id BIGINT,
	@v_checkpoint BIGINT ,
	@v_process_start_datetime DATETIME , -- run start time
	@v_process_end_datetime DATETIME , -- run end time
	@v_rows_processed BIGINT , -- rows inserted
	@v_data_datetime DATETIME , -- data processed up to
	@v_user_message VARCHAR(8000) ,
	@v_error INT ,
	@v_error_severity INT ,
	
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) 

	SET @v_error = 0
	SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'        + OBJECT_NAME(@@PROCID)

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY
	BEGIN TRANSACTION
 
 

   
 ------------------------------------Account---------------------------
 
 
 IF OBJECT_ID('tempdb..#FSLOCOVIDS') IS NOT NULL
BEGIN
DROP TABLE #FSLOCOVIDS
END

 
		SELECT  * INTO #FSLOCOVIDS  FROM (SELECT  'PrimaryAmount_CoverageA' AS Cov_name,496124 AS Cov_ID
		UNION ALL 
		SELECT  'AOPDeductible' AS Cov_name,496524 AS Cov_ID
		UNION ALL
		SELECT  'HurricaneDeductible' AS Cov_name,496624 AS Cov_ID) x

		   
 IF OBJECT_ID('tempdb..#FSLOCOVrages') IS NOT NULL
BEGIN
DROP TABLE #FSLOCOVrages
END
 
   	SELECT 
			  CAST(X.n.value('(CoverageNetChangeAmount)[1]', 'varchar(250)') AS DECIMAL(18, 5)) CoverageNetChangeAmount,
			C.Cov_name,
			X.n.value('(../../../../../../../TransactionID)[1]', 'varchar(250)') AS TransactionID
			INTO #FSLOCOVrages 
			FROM ##Vault_Message t
			CROSS APPLY t.data.nodes('CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/CDXFPolicyPHO/PolicyPHOJurisdiction/PolicyPHOLocationCoverage/PolicyPHOBuildingCoverage/PolicyPHOBuildingCoverageObjectCoverageInformation') AS X(n)
            INNER JOIN #FSLOCOVIDS C  ON X.n.value('(CoverageID)[1]', 'varchar(250)') = C.[Cov_ID]
			WHERE t.Type = 'Vault EDW PolicyTrx''s - Cron'  
			AND t.PickupDate IS NULL  AND    t.FileId =@FileId


 IF OBJECT_ID('tempdb..#FSLOCOVrages_Pivot') IS NOT NULL
BEGIN
DROP TABLE #FSLOCOVrages_Pivot
END
			SELECT TransactionID, 
                   PrimaryAmount_CoverageA,
                   AOPDeductible,
                   HurricaneDeductible
				   INTO #FSLOCOVrages_Pivot
				   FROM #FSLOCOVrages  
				  PIVOT(Sum(CoverageNetChangeAmount) FOR Cov_name IN (PrimaryAmount_CoverageA,AOPDeductible,
                   HurricaneDeductible)
				   )
				   AS P
 
   

   INSERT INTO Vault.FLSOData(VaultRatingHomeownersFormFLSO, HurricaneDeductible_value, FLSOWindCoverage, FLSOTaxStatus, 
   FLSOWindCoverageForCitizens, TransactionID, PrimaryAmount_CoverageA, AOPDeductible, HurricaneDeductible_percentage, 
   FileId,   Inserted_Date)
 
  SELECT 
		X.n.value('(VaultRatingHomeownersFormFLSO)[1]', 'varchar(250)') AS VaultRatingHomeownersFormFLSO,  
		X.n.value('(DwellingLimit)[1]', 'varchar(250)') AS HurricaneDeductible ,
		X.n.value('(FLSOWindCoverage)[1]', 'varchar(250)') AS FLSOWindCoverage,
		X.n.value('(../../../../../FLSOTaxStatus)[1]', 'varchar(250)') As FLSOTaxStatus,
		X.n.value('(../../../../../FLSOWindCoverageForCitizens)[1]', 'varchar(250)') AS FLSOWindCoverageForCitizens,
		X.n.value('(../../../../../../TransactionID)[1]', 'varchar(250)') AS TransactionID,F.PrimaryAmount_CoverageA,F.AOPDeductible,f.HurricaneDeductible,
		@FileId,GETDATE()
		FROM ##Vault_Message t
		CROSS APPLY t.data.nodes('/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/CDXFPolicyPHO/PolicyPHOJurisdiction/PolicyPHOLocationCoverage/PolicyPHOBuildingCoverage') AS X(n)
	  INNER JOIN #FSLOCOVrages_Pivot F ON  X.n.value('(../../../../../../TransactionID)[1]', 'varchar(250)') = F.TransactionID
         
		WHERE t.Type = 'Vault EDW PolicyTrx''s - Cron'
		AND t.PickupDate IS NULL     AND t.FileId =@FileId
      
	 

	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	SET @v_process_end_datetime = CURRENT_TIMESTAMP

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key, 
	@ps_parameter=''

		COMMIT TRANSACTION
	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION ;

		SET @v_process_end_datetime = CURRENT_TIMESTAMP
		SET @v_error = ERROR_NUMBER()
		SET @v_error_severity = ERROR_SEVERITY() ;
		SET @v_error_state = ERROR_STATE() ;

	SET @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ ISNULL(CAST(@v_from AS VARCHAR), 'NULL') + ' and '
		+ ISNULL(CAST(@v_to AS VARCHAR), 'NULL') + ' .'

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key,
	@ps_parameter=''
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH

  







