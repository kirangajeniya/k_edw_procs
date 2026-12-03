-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_FSLOPLCY



CREATE   PROCEDURE Vault.usp_FSLOPLCY  AS  

 
	SET NOCOUNT ON
	SET XACT_ABORT ON


	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	 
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
 
 IF OBJECT_ID('tempdb..#FSLOPLCY') IS NOT NULL
BEGIN
DROP TABLE #FSLOPLCY
END
 SELECT  t.PolicyNumber,a.InsuredName,'Vitaglione, Robert A' AS Agent,'D037755' AS LIC#,
 'VAULT CUSTOM RISK SOLUTIONS, LLC (L100006)' AS Agencey , t.Productcode,
  T.TransactionType,  
  T.PolicyEffectiveDate,T.PolicyExpirationDate  ,t.GenericTransactionID 
  INTO #FSLOPLCY
	 FROM AW_SRC.Vault.TRANSACTIONS T
	      INNER JOIN AW_SRC.Vault.Producer_Contact P ON P.GenericTransactionID=T.TransactionId AND  t.Row_Status=P.Row_Status
		    INNER JOIN AW_SRC.Vault.Account A ON a.GenericTransactionID=T.TransactionId AND  t.Row_Status=a.Row_Status
			INNER JOIN (SELECT  GenericTransactionID,StateProvince  FROM AW_SRC.Vault.Coveragetrx WHERE StateProvince ='Florida'
			GROUP BY GenericTransactionID, StateProvince )
			 ct  ON ct.GenericTransactionID=T.TransactionId 
	    AND  T.Row_Status='processed'
		 LEFT OUTER join [Vault].[FSLO_Transactions] F ON F.GenericTransactionID=T.TransactionId  WHERE  F.GenericTransactionID IS NULL  
		 AND IssuingCompany ='Vault E&S Insurance Company'
 
  


--		 TRANS	Transaction Type	Transaction Type Code
--New Business	New Business	1
--Premium/Non Premium > 0	Additional Premium	2
--Premium/Non Premium < 0	Return Premium	3
--Cancellation	Cancellation	4
--Renewal	Renewal	5
--Reinstatement	Reinstatement	6
INSERT INTO Vault.FSLO_Transactions(PolicyNumber, [Insured Name], Zip_Code,County, Agent, Lic#, Agency, CoverageCode, TaxStatus, EligibleforwindcoveragebyCitizens, [PrimaryAmount_Coverage_A)], Wind_coverage_provided_by_this_policy, [All Other Perils Deductible], [HurricaneDeductible%], [HurricaneDeductible$], Transaction_Type, Transaction_Type_Code, EffectiveDate, PolicyExpirationDate, BillingContact, Insurer, Premium, [Policy Fees], Inserted_date, FSLO_Process_date, FSLO_Status,GenericTransactionID)
 

 
		SELECT P.PolicyNumber, P.InsuredName, left(ISNULL(CP.ZIPCode,0),5),C.COUNTY,P.Agent, P.LIC#, P.Agencey,
		SUBSTRING(F.[VaultRatingHomeownersFormFLSO], CHARINDEX('(',  f.[VaultRatingHomeownersFormFLSO], 0) + 1, 4) AS CoverageCode,
		F.FLSOTaxStatus,
		F.FLSOWindCoverageForCitizens,
		F.PrimaryAmount_CoverageA,
		F.FLSOWindCoverage,
		F.AOPDeductible,
		F.HurricaneDeductible_percentage,
		f.HurricaneDeductible_value,   
		CASE WHEN p.TransactionType ='New Business'  THEN 'New Business'
		WHEN p.TransactionType ='New Business Rewrite'  THEN 'New Business'
		WHEN p.TransactionType ='Cancellation'  THEN 'Cancellation' 
		WHEN p.TransactionType ='Rewrite'  THEN 'New Business' 
		WHEN p.TransactionType ='Reinstatement'  THEN 'Reinstatement' 
		WHEN p.TransactionType ='Renewal'  THEN 'Renewal' 
		WHEN p.TransactionType ='Endorsement' AND Cp.Premium_amount > 0  THEN 'Additional Premium'
		WHEN p.TransactionType ='Endorsement' AND Cp.Premium_amount <0 THEN 'Return Premium'
		END AS TransactionType,
		CASE WHEN p.TransactionType ='New Business'  THEN 1
		WHEN p.TransactionType ='New Business Rewrite'  THEN 1
		WHEN p.TransactionType ='Cancellation'  THEN 4
		WHEN p.TransactionType ='Rewrite'  THEN 1
		WHEN p.TransactionType ='Reinstatement'  THEN 6
		WHEN p.TransactionType ='Renewal'  THEN 5
		WHEN p.TransactionType ='Endorsement' AND Cp.Premium_amount > 0  THEN 2
		WHEN p.TransactionType ='Endorsement' AND Cp.Premium_amount <0 THEN 3
		END AS TransactionTypecode,
		P.PolicyEffectiveDate,
		P.PolicyExpirationDate,
		'Bhuvnesh Kumar' AS Billing_contact,
		'VAULT E&S INSURANCE COMPANY  (16237)' AS Insurer,
		CP.Premium_amount, CT.Fee_amount,
		GETDATE(),NULL ,'Ready_for_FSLO',
		P.GenericTransactionID
		FROM #FSLOPLCY P
		LEFT OUTER  JOIN [Vault].[FLSOData] F ON P.GenericTransactionID =F.TransactionID
	 
		LEFT OUTER  JOIN(SELECT SUM(CoverageCurrentTermAmount) Premium_amount, TransactionID,ISNULL(ZIPCode,0) ZIPCode
				FROM Vault.Coveragetrx
				WHERE Chargetype='Premium'
				GROUP BY Chargetype, TransactionID,ISNULL(ZIPCode,0))CP ON CP.TransactionID=P.GenericTransactionID
		LEFT OUTER  JOIN(SELECT SUM(CoverageCurrentTermAmount) Fee_amount, TransactionID,ISNULL(ZIPCode,0) ZIPCode 
				FROM Vault.Coveragetrx
				WHERE Chargetype IN (N'Brokerage Fee', N'Inspection Fee')
				GROUP BY TransactionID,ISNULL(ZIPCode,0) )CT ON CT.TransactionID=P.GenericTransactionID
				
				 INNER JOIN EDW_PREPROD.dbo.DRG_MVD_DW_CITY_STATE_ZIP_COUNTY C
                           ON CP.ZIPCode = C.ZIP_CODE  COLLATE Latin1_General_CI_AI
		 

     

 
 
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

  




