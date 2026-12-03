-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Producer_CONTACT



CREATE PROC [VAULT].[usp_Producer_Contact]  @FileId BIGINT 
 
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
 
 
  
  ---------------------------------------VAULT PRODUCER CONTact-------------------------------------------------

		IF OBJECT_ID('tempdb..#Plcy') IS NOT NULL
		BEGIN
		DROP TABLE #Plcy
		END
  
     SELECT  
           x.n.value('(//BATCH_ID)[1]','varchar(250)') EDW_BATCH_ID,
           X.n.value('(CDXFTransaction/GenericTransactionID)[1]', 'varchar(250)')  GenericTransactionID,
           X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyNumber)[1]', 'varchar(250)')   PolicyNumber,
           X.n.value('(CDXFTransaction/CDXFPolicyTransaction/ProducingAgencyContactRef)[1]', 'varchar(250)')   ProducingAgencyContactRef
     
          INTO #Plcy
        FROM ##Vault_Message t WITH (NOLOCK)
   CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet') AS X(n)
        WHERE X.n.value('(CDXFTransaction/CDXFPolicyTransaction/ProducingAgencyContactRef)[1]', 'varchar(250)') IS NOT NULL 
		AND Type='Vault EDW PolicyTrx''s - Cron'     AND pickupdate IS NULL  AND  t.FileId =@FileId   





        IF OBJECT_ID('tempdb..#Delv_Producer') IS NOT NULL
		BEGIN
		DROP TABLE #Delv_Producer
		END

 
      SELECT   
	         x.n.value('(@osid)[1]','varchar(250)') CDXFDeliveryMethod_OSID 
            ,X.n.value('(AddressLine1)[1]', 'varchar(250)') AS  InsuredAddressLine1
            ,X.n.value('(AddressLine2)[1]', 'varchar(250)') AS  InsuredAddressLine2
            ,CONVERT(VARCHAR(250),'wating for mapping ') InsuredAddressLine3
            ,X.n.value('(AddressCity)[1]', 'varchar(250)')  AS  InsuredCity
            ,X.n.value('(AddressStateProvince/text)[1]', 'varchar(250)')  AS  ProducerState
            ,(ISNULL(X.n.value('(AddressPostalCode)[1]', 'varchar(250)'),''))+ISNULL(X.n.value('(AddressZIPCode)[1]', 'varchar(250)'),'')  AS  InsuredPostalCode
            ,X.n.value('(AddressCounty)[1]', 'varchar(250)')  AS  InsuredCounty
            ,X.n.value('(AddressCountry/text)[1]', 'varchar(250)')  AS  InsuredCountry
            ,CONVERT(VARCHAR(250),'wating for mapping ') AS InsuredNAICS ----wating for mapping
            ,CONVERT(VARCHAR(250),'wating for mapping ') AS InsuredSIC ----wating for mapping
            ,CONVERT(VARCHAR(250),'wating for mapping ') AS InsuredDandBNumber ----wating for mapping
            ,CONVERT(VARCHAR(250),'wating for mapping ') AS InsuredWebSite ----wating for mapping
            ,X.n.value('(EmailAddress)[1]', 'varchar(250)')  AS  InsuredEmail
            ,CONVERT(VARCHAR(250),'wating for mapping ')InsuredFax ----wating for mapping
            ,(ISNULL(X.n.value('(PhoneCountryCode)[1]', 'varchar(250)'),'')+ISNULL(X.n.value('(PhoneNumber)[1]', 'varchar(250)'),'')) AS InsuredPhone
            ,X.n.value('(GenericTransactionID)[1]', 'varchar(250)') GenericTransactionID
            
            INTO #Delv_Producer
            FROM ##Vault_Message t
        CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFDeliveryMethod') AS X(n)
             WHERE  type='Vault EDW PolicyTrx''s - Cron' AND pickupdate IS NULL  AND  t.FileId =@FileId   



        IF OBJECT_ID('tempdb..#EntityID') IS NOT NULL
        BEGIN
        DROP TABLE #EntityID
        END
 
 
       SELECT    
             X.n.value('(EntityDisplayName)[1]', 'varchar(250)')  AS ProducerName
            ,CONVERT(DATETIME,STUFF(STUFF(STUFF(X.n.value('(Lastupdateddate)[1]', 'varchar(15)'),13,0,':'),11,0,':'),9,0,' '))  AS LastUpdatedDate 
            ,t.BatchID
            ,X.n.value('(EntityID)[1]', 'varchar(250)')   AS EntityID
            ,X.n.value('(GenericTransactionID)[1]', 'varchar(250)') AS  GenericTransactionID
            ,X.n.value('(PreferredPrimaryAddressUserRef)[1]', 'varchar(250)')   AS PreferredPrimaryAddressEntityRef
            ,X.n.value('(PreferredPrimaryPhoneNumberUserRef)[1]', 'varchar(250)') AS  PreferredPrimaryPhoneNumberEntityRef
            ,X.n.value('(PreferredPrimaryEmailPartnerRef)[1]', 'varchar(250)') AS PreferredPrimaryEmailEntityRef
            ,t.FileId
            ,t.FILEName
			--,X.n.value('(..//CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/BrokerLicenseNumber)[1]', 'varchar(250)')  AS  Agency_SL_License
			,CAST(X.n.value('(EntityID)[1]', 'varchar(350)')AS BIGINT) AS ProducerId               
			,X.n.value('(BusinessLegalEntity/text)[1]', 'varchar(250)')  AS Partner_Type
            ,X.n.value('(EntityRole/text)[1]', 'varchar(250)')  AS ProducerType  
			,ISNULL( X.n.value('(PartnerRelationshipManager)[1]', 'varchar(250)'),'')  AS ProducerManager
          
		    INTO #EntityID     
            FROM ##Vault_Message t WITH (NOLOCK)  
        CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFEntity') AS X(n)
            WHERE  Type='Vault EDW PolicyTrx''s - Cron'   AND pickupdate IS NULL  AND  t.FileId =@FileId   



        IF OBJECT_ID('tempdb..#InsuredID') IS NOT NULL
        BEGIN
        DROP TABLE #InsuredID
        END


       SELECT    
             X.n.value('(CDXFTransaction/GenericTransactionID)[1]', 'varchar(250)') AS GenericTransactionID
            ,X.n.value('(CDXFTransaction/CDXFEntity[EntityRole/text=''Partner Representative'']/EntityUTemplateID)[1]','varchar(250)') AS InsuredId
            ,X.n.value('(CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/BrokerLicenseNumber)[1]', 'varchar(250)')  AS  Agency_SL_License
            INTO #InsuredID     
            FROM ##Vault_Message t WITH (NOLOCK)   
            CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet') AS X(n)
            WHERE  Type='Vault EDW PolicyTrx''s - Cron'  AND pickupdate IS NULL  AND  t.FileId =@FileId   



        IF OBJECT_ID('tempdb..#Final') IS NOT NULL
        BEGIN
        DROP TABLE #Final
        END
        
            SELECT A.*,B.InsuredId,B.Agency_SL_License
             
            INTO #Final
            FROM #EntityID A
            INNER JOIN #InsuredID B
            ON A.GenericTransactionID=B.GenericTransactionID

 
 INSERT INTO AW_SRC.Vault.Producer_Contact
 (
 
     [FileId]
    ,[FileName]
	,GenericTransactionID
     ,[Row_Status],
      ProducerId,
      ProducerName,
      ProducerNameGroup,
      ProducerAddressLine1,
      ProducerAddressLine2,
      ProducerCity,
      ProducerState,
      ProducerZipCode,
      ProducerZip4Code,
      ProducerPhone,
      ProducerFax,
      ProducerEmail,
      ProducerType,
      Producer_dist_Designation,
      Agency_SL_License,
      Partner_Type,
      ProducerInternalName,
      ProducerZone,
      ProducerCountry,
      ProducerManager,
      LastUpdatedDate,
	  Inserted_Date,
	  EDW_BatchID
   )
 
         select 
			     t.FileId
				,t.FILEName
				,t.GenericTransactionID
				,'Processed'
               ,t.ProducerId               
			  , ProducerName
              ,NULL AS ProducerNameGroup
              ,Delv.InsuredAddressLine1
              ,Delv.InsuredAddressLine2
              ,Delv.InsuredCity
              ,Delv.ProducerState
              ,Delv.InsuredPostalCode
              ,NULL  AS Producer4ZipCode
              ,Delv2.InsuredPhone
              ,null AS ProducerFax
              ,delv3.InsuredEmail                
		      ,ProducerType
              ,NULL  AS Producer_dist_Designation 
              ,Agency_SL_License
              ,Partner_Type     
              ,null AS ProducerInternalName
              ,null AS ProducerZone
              ,delv.InsuredCountry
              ,ProducerManager
              ,LastUpdatedDate 
		      ,Getdate()
			  ,t.BatchID
						
			
			 from #Final t
            INNER JOIN #Plcy as Plcy  ON SUBSTRING(ProducingAgencyContactRef,CHARINDEX('_',ProducingAgencyContactRef,0)+ 1,len(ProducingAgencyContactRef))=t.EntityID
			
			--  ProducingAgencyContactRef= t.EntityID
               AND Plcy.GenericTransactionID =t.GenericTransactionID
               INNER JOIN #Delv_Producer AS  Delv ON Delv.CDXFDeliveryMethod_OSID =t.PreferredPrimaryAddressEntityRef
        AND Delv.GenericTransactionID =t.GenericTransactionID
        LEFT OUTER JOIN #Delv_Producer delv2 ON delv2.CDXFDeliveryMethod_OSID =t.PreferredPrimaryPhoneNumberEntityRef
               AND Delv2.GenericTransactionID =t.GenericTransactionID
         LEFT OUTER JOIN #Delv_Producer delv3 ON delv3.CDXFDeliveryMethod_OSID = t.PreferredPrimaryEmailEntityRef      
       AND Delv3.GenericTransactionID =t.GenericTransactionID 


   


 /*----------------------> fail trx missing in producer contact in trx table--------------------------------------
 
  ;WITH Fail_Trx AS (
              Select 
                    Trx.GenericTransactionID,trx.FileName
                    from vault.TRANSACTIONS TRX
                   where TRX.GenericTransactionID NOT  IN ( Select GenericTransactionID from vault.Producer_Contact where Proccessed_Flag=0)
			         and TRX.Proccessed_Flag=0 )

			   UPDATE TRA
			   set TRA.Row_Status='Processed'
			   ,Error_Message='TRX mssng in ProdCon'
			   
			   from vault.TRANSACTIONS TRA
			   inner join Fail_Trx b 
			         on TRA.GenericTransactionID=b.GenericTransactionID
					and TRA.FileName=b.FileName
			   Where TRA.Proccessed_Flag=0

			   
----------------------> END (fail trx missing in producer contact in trx table)--------------------------------------*/

      

   

			   
----------------------> END (fail trx missing in producer contact in trx table)--------------------------------------*/

      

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

  





