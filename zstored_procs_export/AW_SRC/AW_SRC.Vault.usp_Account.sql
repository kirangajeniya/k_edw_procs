-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Account



 CREATE  PROC [VAULT].[usp_Account] @FileId BIGINT 
 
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
 
 
 IF OBJECT_ID('tempdb..#Plcy') IS NOT NULL
BEGIN
DROP TABLE #Plcy
END

 
   SELECT  
         x.n.value('(//BATCH_ID)[1]','varchar(250)') EDW_BATCH_ID, 
         X.n.value('(CDXFTransaction/GenericTransactionID)[1]', 'varchar(250)')  GenericTransactionID,
         X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyNumber)[1]', 'varchar(250)')   PolicyNumber,
         X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyNamedInsured/ReferencePrimaryEntityRef)[1]', 'varchar(250)')   ReferencePrimaryEntityRef,
         X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyNamedInsured/ReferencePrimaryEntityRef/PreferredPrimaryAddressEntityRef)[1]', 'varchar(250)')    PreferredPrimaryAddressEntityRef
		  INTO #Plcy
         FROM ##Vault_Message t WITH (NOLOCK) 
    CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet') AS X(n)
         WHERE X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyNamedInsured/ReferencePrimaryEntityRef)[1]', 'varchar(25)')   IS NOT NULL 
           And Type='Vault EDW PolicyTrx''s - Cron' AND pickupdate IS NULL  AND t.FileId =@FileId

		    IF OBJECT_ID('tempdb..#Delv') IS NOT NULL
BEGIN
DROP TABLE #Delv
END
 
    SELECT   
         x.n.value('(@osid)[1]','varchar(250)') CDXFDeliveryMethod_OSID 
        ,X.n.value('(AddressLine1)[1]', 'varchar(250)') AS  InsuredAddressLine1
        ,X.n.value('(AddressLine2)[1]', 'varchar(250)') AS  InsuredAddressLine2
        ,X.n.value('(AddressApartment)[1]', 'varchar(250)')AS  InsuredAddressLine3
        ,X.n.value('(AddressCity)[1]', 'varchar(250)')  AS  InsuredCity
        ,X.n.value('(AddressStateProvince/text)[1]', 'varchar(250)')  AS  InsuredSubdivision
        ,(ISNULL(X.n.value('(AddressPostalCode)[1]', 'varchar(250)'),''))+ISNULL(X.n.value('(AddressZIPCode)[1]', 'varchar(250)'),'')  AS  InsuredPostalCode
        ,X.n.value('(AddressCounty)[1]', 'varchar(250)')  AS  InsuredCounty
        ,X.n.value('(AddressCountry/text)[1]', 'varchar(250)')  AS  InsuredCountry
        ,X.n.value('(EmailAddress)[1]', 'varchar(250)')  AS  InsuredEmail
        ,ISNULL(X.n.value('(PhoneCountryCode)[1]', 'varchar(250)'),'') +'  '+X.n.value('(PhoneNumber)[1]', 'varchar(250)')  AS InsuredPhone       
        ,X.n.value('(GenericTransactionID)[1]', 'varchar(250)') GenericTransactionID
		  INTO #Delv
         FROM  ##Vault_Message t WITH (NOLOCK) 
  CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFDeliveryMethod') AS X(n)
         WHERE  Type='Vault EDW PolicyTrx''s - Cron' AND pickupdate IS NULL AND t.FileId =@FileId
   
   --------------------New Logic for Better Performance----------------

		IF OBJECT_ID('tempdb..#EntityID') IS NOT NULL
		BEGIN
		DROP TABLE #EntityID
		END
 
 
   SELECT    
             X.n.value('(EntityDisplayName)[1]', 'varchar(250)')  AS EntityDisplayName
            ,X.n.value('(IncludedBusinessBusinessIdentifierBusinessTaxIDTypeFEINSSN/text)[1]', 'varchar(250)')  AS  IncludedBusinessBusinessIdentifierBusinessTaxIDTypeFEINSSN
            ,CONVERT(DATETIME,STUFF(STUFF(STUFF(X.n.value('(Lastupdateddate)[1]', 'varchar(15)'),13,0,':'),11,0,':'),9,0,' '))  AS LastUpdatedDate 
            ,t.BatchID
			,X.n.value('(EntityID)[1]', 'varchar(250)')   AS EntityID
			,X.n.value('(GenericTransactionID)[1]', 'varchar(250)') AS  GenericTransactionID
			,X.n.value('(PreferredPrimaryAddressEntityRef)[1]', 'varchar(250)')   AS PreferredPrimaryAddressEntityRef
			,X.n.value('(PreferredPrimaryPhoneNumberEntityRef)[1]', 'varchar(250)') AS  PreferredPrimaryPhoneNumberEntityRef
			,X.n.value('(PreferredPrimaryEmailEntityRef)[1]', 'varchar(250)') AS PreferredPrimaryEmailEntityRef			
			,X.n.value('(EntityUTemplateID)[1]','varchar(250)') AS InsuredId
			,t.FileId
            ,t.FILEName
			
			INTO #EntityID     
            FROM ##Vault_Message t WITH (NOLOCK)  
        CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFEntity') AS X(n)
		 WHERE 
		 Type='Vault EDW PolicyTrx''s - Cron' AND pickupdate IS NULL AND t.FileId =@FileId



 


  INSERT INTO AW_SRC.Vault.Account
  (
        [FileId]
       ,[FileName]
	   ,GenericTransactionID
       ,[Row_Status]
       ,[InsuredId]
       ,[InsuredName] 
       ,[InsuredAddressLine1] 
       ,[InsuredAddressLine2]
	   ,[InsuredAddressLine3]
	   ,[InsuredSubdivision] 
       ,[InsuredCity]
       ,[InsuredPostalCode]
       ,[InsuredCounty]
       ,[InsuredCountry] 
       ,[InsuredEmail] 
       ,[InsuredPhone] 
	   ,[InsuredFEIN]
	   ,[Lastupdateddate]
	   ,inserted_date
	   ,EDW_BatchID
	   ) 
   
   
  	SELECT  
	         t.FileId
            ,t.FILEName
		    ,Plcy.GenericTransactionID
		    ,'Processed'
            ,t.InsuredID
            ,t.EntityDisplayName
            ,delv.InsuredAddressLine1
            ,delv.InsuredAddressLine2
            ,delv.InsuredAddressLine3
            ,delv.InsuredSubdivision
            ,delv.InsuredCity
            ,delv.InsuredPostalCode
            ,delv.InsuredCounty
            ,delv.InsuredCountry
            ,delv3.InsuredEmail
            ,delv2.InsuredPhone
            ,t.IncludedBusinessBusinessIdentifierBusinessTaxIDTypeFEINSSN
            ,t.LastUpdatedDate 
            ,GETDATE()
            ,t.BatchID

			
			FROM #EntityID  t
			INNER JOIN #Plcy as Plcy ON SUBSTRING(Plcy.ReferencePrimaryEntityRef,CHARINDEX('_',Plcy.ReferencePrimaryEntityRef,0)+ 1,len(Plcy.ReferencePrimaryEntityRef)) = t.EntityID
               AND Plcy.GenericTransactionID =t.GenericTransactionID
        INNER JOIN #Delv AS  Delv ON Delv.CDXFDeliveryMethod_OSID =t.PreferredPrimaryAddressEntityRef
        AND Delv.GenericTransactionID =t.GenericTransactionID
        LEFT OUTER JOIN #Delv delv2 ON delv2.CDXFDeliveryMethod_OSID =t.PreferredPrimaryPhoneNumberEntityRef
               AND Delv2.GenericTransactionID =t.GenericTransactionID
         LEFT OUTER JOIN #Delv delv3 ON delv3.CDXFDeliveryMethod_OSID = t.PreferredPrimaryEmailEntityRef      
       AND Delv3.GenericTransactionID =t.GenericTransactionID 
   
   
   
     
 
      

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

  






