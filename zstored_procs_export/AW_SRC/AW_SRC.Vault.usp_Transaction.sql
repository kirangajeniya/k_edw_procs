-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Transaction


CREATE PROC [VAULT].[usp_Transaction]  @FileId BIGINT 
 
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
 
  
 IF OBJECT_ID('tempdb..#Coverage_Pivot') IS NOT NULL
BEGIN
DROP TABLE #Coverage_Pivot
END



 IF OBJECT_ID('tempdb..#Coverage') IS NOT NULL
BEGIN
DROP TABLE #Coverage
END


 


 ---------------------------------------VAULT TRANSACTION-------------------------------------------------

  SELECT * INTO #Coverage FROM   (
         SELECT
				 X.n.value('(../../@osid)[1]','varchar(250)' ) CDXFPolicyPHO,
				 CAST(X.n.value('(CoverageNetChangeAmount)[1]', 'varchar(250)') AS DECIMAL(18, 5)) CoverageNetChangeAmount,
				 C.Ammount_type, 
				CAST(NULL as varchar(250)) GenericTransactionID
				,X.n.value('(../../GenericTransactionID)[1]', 'varchar(250)') AS TransactionID  
                 FROM ##Vault_Message t
          CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/CDXFPolicyPHO/PolicyPHOJurisdiction/PolicyPHOJurisdictionObjectCoverageInformation') AS X(n)
          INNER JOIN vault.CovaragetoPremium C
                  ON X.n.value('(CoverageID)[1]', 'varchar(250)') = C.Cov_ID
                  WHERE type = 'Vault EDW PolicyTrx''s - Cron'
                   AND pickupdate IS NULL AND t.FileId =@FileId
   
    UNION ALL 

        SELECT 
	          X.n.value('(../../@osid)[1]','varchar(250)' ) CDXFPolicyPHO,
              CAST(X.n.value('(CoverageCurrentTermAmount)[1]', 'varchar(250)') AS DECIMAL(18, 5)) CoverageNetChangeAmount,
              C.Ammount_type, 
				CAST(NULL as varchar(250)) GenericTransactionID
            ,X.n.value('(../GenericTransactionID)[1]', 'varchar(250)') AS TransactionID  
              FROM ##Vault_Message t
       CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/PolicyPersonalObjectCoverageInformation') AS X(n)
       INNER JOIN  vault.CovaragetoPremium C
               ON X.n.value('(CoverageID)[1]', 'varchar(250)') = C.Cov_ID
               WHERE type ='Vault EDW PolicyTrx''s - Cron'

          AND pickupdate IS NULL AND t.FileId =@FileId
		  
		  
		  UNION ALL 
		  
		  SELECT
                     X.n.value('(../../@osid)[1]','varchar(250)' ) CDXFPolicyPHO,
               CAST(X.n.value('(CoverageNetChangeAmount)[1]', 'varchar(250)') AS DECIMAL(18, 5)) CoverageNetChangeAmount,
               C.Ammount_type,
               -- X.n.value('(../../../../../../GenericTransactionID)[1]', 'varchar(250)') GenericTransactionID
			CAST(NULL as varchar(250)) GenericTransactionID
                         ,X.n.value('(../../GenericTransactionID)[1]', 'varchar(250)') AS TransactionID  
              FROM ##Vault_Message t
        CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/PolicyPPU/PolicyPPUObjectCoverageInformation') AS X(n)
        INNER JOIN vault.CovaragetoPremium C
                
				 ON X.n.value('(CoverageID)[1]', 'varchar(250)') = C.Cov_ID
            WHERE type = 'Vault EDW PolicyTrx''s - Cron'
             AND pickupdate IS NULL AND t.FileId =@FileId
			 			   ) c

			UPDATE #Coverage SET GenericTransactionID =TransactionID    
SELECT CDXFPolicyPHO,
TransactionID,
       GenericTransactionID,
       PremiumAllocationSurcharges,
       Surplus_Contribution,
       PrgmAdmCommissionAmount,
       FSLSO_FEE,
       PremiumAllocationAmount,
       GrossPremiumAmount,
       PremiumAllocationMiscTaxes,
       Brokerage_FEE,
       Inspection_FEE,[MGA Fee]
          ,PremiumAllocationPolicyFees,PremiumAllocationMiscFee into #Coverage_Pivot
FROM #Coverage 
    PIVOT
    (
        SUM(CoverageNetChangeAmount)
        FOR Ammount_type IN (PremiumAllocationSurcharges, Surplus_Contribution, PrgmAdmCommissionAmount, FSLSO_FEE,
                             PremiumAllocationAmount, GrossPremiumAmount, PremiumAllocationMiscTaxes, Brokerage_FEE,
                             Inspection_FEE,[MGA Fee],PremiumAllocationPolicyFees,PremiumAllocationMiscFee
                            )
    ) AS P 
	 




 IF OBJECT_ID('tempdb..#Plcy') IS NOT NULL
BEGIN
DROP TABLE #Plcy
END

 
   SELECT  
         x.n.value('(//BATCH_ID)[1]','varchar(250)') EDW_BATCH_ID, 
         X.n.value('(CDXFTransaction/GenericTransactionID)[1]', 'varchar(250)')  GenericTransactionID, 
         X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyNamedInsured/ReferencePrimaryEntityRef)[1]', 'varchar(250)')   ReferencePrimaryEntityRef 
		  INTO #Plcy
         FROM ##Vault_Message t
    CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet') AS X(n)
         WHERE X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyNamedInsured/ReferencePrimaryEntityRef)[1]', 'varchar(25)')   IS NOT NULL 
           And Type='Vault EDW PolicyTrx''s - Cron' AND pickupdate IS NULL  AND t.FileId =@FileId


		   IF OBJECT_ID('tempdb..#InsuredID') IS NOT NULL
		BEGIN
		DROP TABLE #InsuredID
		END

	   SELECT    
			X.n.value('(GenericTransactionID)[1]', 'varchar(250)') AS  GenericTransactionID,
			 
			
			X.n.value('(@osid)[1]', 'varchar(250)')   AS EntityID
			, X.n.value('(EntityUTemplateID)[1]', 'varchar(250)')   AS EntityUTemplateID
			
			
			INTO #InsuredID     
            FROM ##Vault_Message t WITH (NOLOCK)   
            CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFEntity') AS X(n)
			WHERE  Type='Vault EDW PolicyTrx''s - Cron' AND pickupdate IS NULL  AND t.FileId =@FileId



SELECT I.GenericTransactionID,I.EntityUTemplateID INTO #insuerd FROM #Plcy P INNER
 JOIN #InsuredID I  ON I.GenericTransactionID = P.GenericTransactionID
 AND i.EntityID=p.ReferencePrimaryEntityRef
 

   
 INSERT INTO AW_SRC.Vault.[TRANSACTIONS]
(
					[FileId]
					,[FileName]
					,GenericTransactionID
					,[Row_Status]
   
                     ,PolicyNumber
                     ,Productcode
                     ,TransactionId
                     ,SubmissionID
                     ,PolicyEffectiveDate
                     ,PolicyExpirationDate
                     ,BillingFrequency
                     ,BillingMethod
                     ,InsuredId
                     ,Branch
                     ,BusinessType
                     ,TransactionType
                     ,TransactionEffectiveDate
                     ,TransactionProcessedDate
                     ,TransactionIssueDate
                     ,AssumedIndicator
                     ,ProducerId
                     ,IssuingCompany
                     ,GrossPremiumCurrency
                     ,GrossPremiumAmount
                     ,CoverageType
                     ,PremiumCountry
                     ,PremiumSubdivision
                     ,PremiumPostalCode
                     ,PremiumAllocationCurrency
                     ,PremiumAllocationAmount
                     ,PrgmAdmCommissionAmount
                     ,PremiumAllocationSurcharges
                     ,PremiumAllocationMiscTaxes
                     ,PremiumAllocationPolicyFees
                     ,PremiumAllocationMiscFees
                     ,Surplus_Contribution
                     ,FSLSO_FEE
                     ,Brokerage_FEE
                     ,Inspection_FEE
                     ,MGA_Fee
                     ,ReinsuranceDesignation
                     ,inserted_date
                     ,EDW_BatchID

) 


         
SELECT  
 t.FileId
,t.FILEName
,X.n.value('(CDXFTransaction/GenericTransactionID)[1]', 'varchar(250)') GenericTransactionID
,'Processed'

  ,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyNumber)[1]', 'varchar(250)')   PolicyNumber
,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyProduct/text)[1]', 'varchar(250)')   Productcode

,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/TransactionID)[1]', 'varchar(250)') AS TransactionID  
 ,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/MasterPolicyID)[1]', 'varchar(250)')  AS SubmissionID
,CONVERT(DATETIME,STUFF(STUFF(STUFF(X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyEffectiveDate)[1]', 'varchar(15)'),13,0,':'),11,0,':'),9,0,' ')) PolicyEffectiveDate
,CONVERT(DATETIME,STUFF(STUFF(STUFF(X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyExpirationDate)[1]', 'varchar(15)'),13,0,':'),11,0,':'),9,0,' ')) PolicyExpirationDate


,X.n.value('(CDXFTransaction/CDXFPaymentPlan/PaymentPlanName)[1]', 'varchar(250)') BillingFrequency 
,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyBillingMethod/text)[1]', 'varchar(250)')  BillingMethod
--,X.n.value('(CDXFTransaction/CDXFEntity[EntityRole/text=''Primary Entity/Customer'']/EntityUTemplateID)[1]', 'varchar(250)' ) AS  InsuredId 
,i.EntityUTemplateID AS    InsuredId 
,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/BranchName)[1]', 'varchar(250)')Branch 
,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/BusinessType)[1]', 'varchar(250)')BusinessType 
,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyTransactionTypeCurrent/text)[1]', 'varchar(250)')  TransactionType
,CONVERT(DATETIME,STUFF(STUFF(STUFF(X.n.value('(CDXFTransaction/CDXFPolicyTransaction/PolicyTranEffectiveDate)[1]', 'varchar(15)'),13,0,':'),11,0,':'),9,0,' '))  TransactionEffectiveDate 
,CONVERT(DATETIME,STUFF(STUFF(STUFF(X.n.value('(CDXFTransaction/CDXFPolicyTransaction/PolicyTranProcessedDate)[1]', 'varchar(15)') ,13,0,':'),11,0,':'),9,0,' ')) TransactionProcessedDate  
,CONVERT(DATETIME,STUFF(STUFF(STUFF(X.n.value('(CDXFTransaction/CDXFPolicyTransaction/PolicyTranProcessedDate)[1]', 'varchar(15 )') ,13,0,':'),11,0,':'),9,0,' ')) AS TransactionIssueDate 
,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/VaultProgramType/text)[1]', 'varchar(250)')AssumedIndicator
,cast(x.n.value('(CDXFTransaction/CDXFEntity[EntityRole/text=''Producer'']/BrokerNumber)[1]', 'varchar(250)') as int)ProducerId 
,x.n.value('(CDXFTransaction/CDXFEntity/EntityBusinessName)[1]', 'varchar(250)')IssuingCompany --  need to look into 
,'USD' GrossPremiumCurrency 
,x.n.value('(CDXFTransaction/CDXFPolicyTransaction/TrxnActualCostChangetoCustomer)[1]', 'varchar(250)')GrossPremiumAmount


,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/CDXFPolicyPHO/PolicyPHOObjectCoverageInformation/CoverageName)[1]', 'varchar(250)')CoverageType  

,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/CDXFPolicyPHO/PolicyPHOJurisdiction/ReferenceCoveredJurisdictionJurisdictionCountry/text)[1]', 'varchar(250)') PremiumCountry 

,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/CDXFPolicyPHO/PolicyPHOJurisdiction/ReferenceCoveredJurisdictionStateCodeLongName)[1]', 'varchar(250)') PremiumSubdivision 
,NULL PremiumPostalCode 
,'USD' PremiumAllocationCurrency 
    ,C.PremiumAllocationAmount
    ,C.PrgmAdmCommissionAmount
    ,C.PremiumAllocationSurcharges
    ,C.PremiumAllocationMiscTaxes
       ,PremiumAllocationPolicyFees
       ,PremiumAllocationMiscFee
       ,Surplus_Contribution
       ,FSLSO_FEE
       ,Brokerage_FEE
       ,Inspection_FEE
       ,[MGA Fee]
       
,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyReinsurance/ReinsuranceDesignation/text)[1]', 'varchar(250)') ReinsuranceDesignation 
,Getdate() 
,t.BatchID EDW_BatchID
--,X.n.value('(CDXFTransaction/GenericTransactionID)[1]', 'varchar(250)') GenericTransactionID
--,c.CoverageID,c.CoverageName,c.CoverageNetChangeAmount
--,c.*
FROM ##Vault_Message t
CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet') AS X(n) 
INNER JOIN  #insuerd I ON I.GenericTransactionID =X.n.value('(CDXFTransaction/CDXFPolicyTransaction/TransactionID)[1]', 'varchar(250)') 
LEFT OUTER JOIN #Coverage_Pivot C on C.TransactionID=X.n.value('(CDXFTransaction/CDXFPolicyTransaction/TransactionID)[1]', 'varchar(250)')
WHERE t.type='Vault EDW PolicyTrx''s - Cron' and PickupDate IS NULL AND t.FileId =@FileId




	--UPDATE  vault.transactions
	--   SET Row_Status='Failed'
	--     ,[Error_Message]='Invld TransType'
 --     where transactiontype NOT IN ('Cancellation - Insured','Cancellation','Endorsement','New Business','New Business Rewrite','Reinstatement','Rewrite','Renewal')






  
  
      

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

  







