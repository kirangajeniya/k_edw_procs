-- Database: AW_SRC
-- Schema: Vault
-- Procedure: USP_load_vltAdditionalFields


CREATE   PROC [Vault].[USP_load_vltAdditionalFields] @FileId BIGINT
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
IF OBJECT_ID('tempdb..#vltAdditionalFields') IS NOT NULL
BEGIN
    DROP TABLE #vltAdditionalFields;
END;
 SELECT   * 
INTO #vltAdditionalFields
FROM
(
  SELECT  @FileId AS  FileId,
		X.n.value('(../../../../../../TransactionID)[1]', 'varchar(250)') AS TransactionID,
		X.n.value('(VaultRatingHomeownersForm/text)[1]', 'varchar(250)') AS HOUSETYPE,
		
		X.n.value('(VaultDwellingReplacementValue)[1]', 'varchar(250)') AS DWELLING,
		X.n.value('(VaultOtherStructureLimitEntered)[1]', 'varchar(250)') AS OTHERPERMANENTSTRUCTURES,
		X.n.value('(VaultPersonalPropertyLimitEntered)[1]', 'varchar(250)') AS CONTENTS,				 
		X.n.value('(VaultLossofuselimitEntered)[1]', 'varchar(250)') AS LOSSOFUSE ,
		X.n.value('(VaultRatingHomeownersForm/text)[1]', 'varchar(250)') AS RESIDENCE_TYPE ,		
		X.n.value('(ReferenceCoveredAssetVaultConstructionType/text)[1]', 'varchar(250)') AS CONSTRUCTION ,		 
		X.n.value('(VaultUsageUsageType/text)[1]', 'varchar(250)') AS OCCUPANCY , 
		X.n.value('(ReferenceCoveredBuildingVaultRoofShape/text)[1]', 'varchar(250)') AS ROOFSHAPE,
		X.n.value('(VaultBuildingHurricaneDeductible/text)[1]', 'varchar(250)') AS [Hurricane/WindDeductible] ,
		X.n.value('(VaultAllPerilDeductible/text)[1]', 'varchar(250)') AS AOPDEDUCTIBLE,
		X.n.value('(HomeSystemsProtectionandServiceLineEndorsementLimit/text)[1]', 'varchar(250)') AS HSP_INCL,
		X.n.value('(OptionalCoverageServiceLineProtectionEndorsementIndicator/text)[1]', 'varchar(250)') AS SERVICELINE, 
		X.n.value('(OptionalCoverageHomeSystemsProtectionandServiceLineEndorsementIndicator/text)[1]', 'varchar(250)') AS HOMESYSTEMSLIMIT,
		X.n.value('(VaultProtectionClassfromISO/text)[1]', 'varchar(250)') AS Protectionclass,
		X.n.value('(PercentageofWindMitigationCredit)[1]', 'varchar(250)') AS WindMitigationCredits, 
		X.n.value('(../PolicyPHOLocationUTemplateID)[1]', 'varchar(250)') AS LocationCoverageID_New, 
		X.n.value('(ReferenceCoveredBuildingVaultConstructionWhattypeofHurricaneImpactShutters/text)[1]', 'varchar(250)') AS Openingprotection ,
			CAST(''AS VARCHAR(250)) AS  LuxPropertyid,CAST(''AS VARCHAR(250)) AS  LocationCoverageID,
				CAST(''AS VARCHAR(250))AS ArticleType , 
				CAST(''AS VARCHAR(250)) AS BlanketCoverage ,  
				CAST(''AS VARCHAR(250)) AS BlanketSingleAricleLimit ,
				CAST(''AS VARCHAR(250)) AS BlanketHighestValueItem,
				CAST(''AS VARCHAR(250))  AS ScheduleCovergae,
			CAST(''AS VARCHAR(250))  AS  RatingVTLLuxClassSchedHVIAmount
		 
			 	
    FROM ##Vault_Message t
        CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/CDXFPolicyPHO/PolicyPHOJurisdiction/PolicyPHOLocationCoverage/PolicyPHOBuildingCoverage') AS X(n)
    
    WHERE t.Type = 'Vault EDW PolicyTrx''s - Cron'
           
         AND t.FileId = @FileId
          AND PickupDate IS NULL
		  ) x

--INSERT INTO  Vault.AdditionalFields(FileId,   TransactionId,   HouseType, Occupancy, Dwelling, OtherPermanentstruc, Contents, LossOfUse,   ResidenceType,   RoofShape, HurricaneDeductible, AopDeductible, HomeSystemsLimit,  HspIncl, ServiceLine, WindMitigationCredits,LocationCoverageID_New, Inserted_Date,GenericInstanceNumber,OpeningProtection)
--SELECT  @FileId Fileid,
--Lux.TransactionID, HOUSETYPE, OCCUPANCY,DWELLING, OTHERPERMANENTSTRUCTURES, CONTENTS, LOSSOFUSE, RESIDENCE_TYPE,  ROOFSHAPE, HURRICANEDEDUCTIBLE, AOPDEDUCTIBLE,HOMESYSTEMSLIMIT, HSP_INCL, SERVICELINE,    WindMitigationCredits,    Lux.LocationCoverageID_New,
 
--  getdate() inserted_date ,
--		CAST( DENSE_RANK() OVER( PARTITION BY Lux.TransactionID ORDER BY Lux.LocationCoverageID_New,Lux.TransactionID) AS  VARCHAR(10))  
--		AS  GenericInstanceNumber,Openingprotection 
--FROM #vltAdditionalFields Lux INNER JOIN (SELECT TransactionID,FileId FROM Vault.Coveragetrx WHERE Row_Status ='processed' GROUP BY TransactionID,FileId) ctrx ON ctrx.TransactionID = Lux.TransactionID AND ctrx.FileId = @FileId
 



  INSERT INTO #vltAdditionalFields (Fileid,TransactionID,LocationCoverageID,LocationCoverageID_New,LuxPropertyid,ArticleType,BlanketCoverage,BlanketSingleAricleLimit,BlanketHighestValueItem,ScheduleCovergae,RatingVTLLuxClassSchedHVIAmount)  
 SELECT  @FileId Fileid, * 
 
FROM
		(SELECT  X.n.value('(../../../../TransactionID)[1]', 'varchar(250)') AS TransactionID , 

		 X.n.value('(ReferenceHomePackageRateLocatedRef)[1]', 'varchar(250)') LocationCoverageID,
           X.n.value('(PolicyPHOLocationUTemplateID)[1]', 'varchar(250)') LocationCoverageID_New,
		X.n.value('(PAJScheduledPropertyUTemplate)[1]', 'varchar(250)') LuxPropertyid,
		X.n.value('(ReferenceVaultAssociatedSchedulePropertyVaultValuableArticleType/text)[1]', 'varchar(250)') AS ArticleType , 
		X.n.value('(ReferenceVaultAssociatedSchedulePropertyVaultBlanketValuableArticleTotalCoverageAmount)[1]', 'varchar(250)') AS BlanketCoverage ,  
		X.n.value('(ReferenceVaultAssociatedSchedulePropertyVaultBlanketValuableArticleSingleArticleLimit)[1]', 'varchar(250)') AS BlanketSingleAricleLimit ,
		X.n.value('(ReferenceVaultAssociatedSchedulePropertyVaultBlanketValuableArticleHighestValuedArticleAmount)[1]', 'varchar(250)') AS BlanketHighestValueItem,
		X.n.value('(ReferenceVaultAssociatedSchedulePropertyVaultScheduledPropertyTotalCoverageAmount)[1]', 'varchar(250)') AS ScheduleCovergae,
		X.n.value('(RatingVTLLuxClassSchedHVIAmount)[1]', 'varchar(250)') AS RatingVTLLuxClassSchedHVIAmount
		FROM ##Vault_Message t
		CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/CDXFPolicyPAJ/PolicyPAJScheduledProperty') AS X(n)
    
		WHERE t.Type = 'Vault EDW PolicyTrx''s - Cron'
           
           AND t.FileId = @FileId
          AND PickupDate IS NULL
			 )LUX
  IF OBJECT_ID('tempdb..#vltAdditionalLUX_loc') IS NOT NULL
BEGIN
    DROP TABLE #vltAdditionalLUX_loc;
END;
  SELECT    X.n.value('(../../../../../TransactionID)[1]', 'varchar(250)') AS TransactionID ,
		   
		    X.n.value('(PolicyPhoLocationCoverageID)[1]', 'varchar(250)') LocationCoverageID,
           X.n.value('(PolicyPHOLocationUTemplateID)[1]', 'varchar(250)') LocationCoverageID_New
		  INTO #vltAdditionalLUX_loc
		   	FROM ##Vault_Message t
		CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/CDXFPolicyPHO/PolicyPHOJurisdiction/PolicyPHOLocationCoverage') AS X(n)
    
		WHERE t.Type = 'Vault EDW PolicyTrx''s - Cron'
		
		AND t.FileId = @FileId
          AND PickupDate IS NULL
 
UPDATE L SET LocationCoverageID_New =loc.LocationCoverageID_New FROM #vltAdditionalFields L INNER JOIN #vltAdditionalLUX_loc Loc ON Loc.TransactionID = L.TransactionID AND Loc.LocationCoverageID = SUBSTRING(L.LocationCoverageID, CHARINDEX('_', L.LocationCoverageID, 0) + 1, LEN(L.LocationCoverageID)) 

 

 INSERT INTO Vault.AdditionalFields(FileId,   TransactionId, HouseType,   Dwelling,OtherPermanentstruc,Contents,LossOfUse,ResidenceType, 
		 Occupancy, RoofShape,[Hurricane/WindDeductible],AopDeductible,HspIncl,ServiceLine,HomeSystemsLimit, WindMitigationCredits,LocationCoverageID_New,
		 OpeningProtection,LuxPropertyId,ArticleType,BlanketCoverage,BlanketSingleArticleLimit ,BlanketHighestValueItem,ScheduleCoverage ,ScheduledHighestValueLimit,GenericInstanceNumber,Inserted_Date,Row_Status)
		SELECT  @FileId, Lux.TransactionID, HOUSETYPE, DWELLING, OTHERPERMANENTSTRUCTURES, CONTENTS, LOSSOFUSE, RESIDENCE_TYPE,   OCCUPANCY,  
		ROOFSHAPE, [Hurricane/WindDeductible], AOPDEDUCTIBLE, HSP_INCL, SERVICELINE, HOMESYSTEMSLIMIT,   WindMitigationCredits, Lux.LocationCoverageID_New,
		 Openingprotection, lux.LuxPropertyid, ArticleType, BlanketCoverage, BlanketSingleAricleLimit, BlanketHighestValueItem, ScheduleCovergae,
		  RatingVTLLuxClassSchedHVIAmount
		  ,		 CASE  WHEN NULLIF(Lux.LuxPropertyid,'') IS NULL THEN 

		CAST( DENSE_RANK() OVER( PARTITION BY Lux.TransactionID ORDER BY Lux.LocationCoverageID_New,Lux.TransactionID) AS  VARCHAR(10)) 
		ELSE 
		
		CAST( DENSE_RANK() OVER( PARTITION BY Lux.TransactionID ORDER BY Lux.LocationCoverageID_New,Lux.TransactionID) AS  VARCHAR(10)) +'_' +
		CAST( DENSE_RANK() OVER( PARTITION BY Lux.LocationCoverageID_New,Lux.TransactionID  ORDER BY Lux.LuxPropertyid,Lux.LocationCoverageID_New,Lux.TransactionID) AS  VARCHAR(10)) END AS GenericInstanceNumber ,GETDATE(),'processed'
		  
		   FROM #vltAdditionalFields Lux iNNER JOIN (SELECT TransactionID,FileId FROM Vault.Coveragetrx WHERE Row_Status ='processed' GROUP BY TransactionID,FileId) ctrx ON ctrx.TransactionID = Lux.TransactionID AND ctrx.FileId = @FileId
 

 
  


 IF OBJECT_ID('tempdb..#vltAdditionalPLMEDICAL') IS NOT NULL
BEGIN
    DROP TABLE #vltAdditionalPLMEDICAL;
END;
 SELECT  @FileId Fileid, * 
INTO #vltAdditionalPLMEDICAL
FROM
(
		  SELECT X.n.value('(../../../../TransactionID)[1]', 'varchar(250)') AS TransactionID ,  
		   X.n.value('(VaultPersonalLiability/text)[1]', 'varchar(250)') AS PERSONALLIABILITY ,  
		    X.n.value('(VaultVaultMedicalPayments/text)[1]', 'varchar(250)') AS MEDICAL  
		   FROM ##Vault_Message t
        CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/CDXFPolicyPHO/PolicyPHOLiability') AS X(n)
    
    WHERE t.Type = 'Vault EDW PolicyTrx''s - Cron'
           
           AND t.FileId = @FileId
          AND PickupDate IS NULL
            ) PL

			UPDATE A SET A.PersonalLiability =p.PERSONALLIABILITY ,A.Medical =P.MEDICAL  FROM Vault.AdditionalFields  A INNER JOIN #vltAdditionalPLMEDICAL P ON A.TransactionId  =p.TransactionID AND a.FileId =p.Fileid
 
			  IF OBJECT_ID('tempdb..#vltAdditionalPEL') IS NOT NULL
BEGIN
    DROP TABLE #vltAdditionalPEL;
END;
 SELECT  @FileId Fileid, * 
INTO #vltAdditionalPEL
FROM
(SELECT X.n.value('(../../../TransactionID)[1]', 'varchar(250)') AS TransactionID , 
        X.n.value('(ExcessLiabilityCoverage)[1]', 'varchar(250)') AS ExcessLiabilityCoverage , 
		   X.n.value('(VaultUninsuredUnderinsuredLiability)[1]', 'varchar(250)') AS UninsuredUnderinsuredLiability ,  
		    X.n.value('(EmploymentPracticesLiabilityLimit)[1]', 'varchar(250)') AS EmploymentPracticesLiability ,
			  X.n.value('(VaultNotForProfitDirectorsAndOfficersLiability)[1]', 'varchar(250)') AS DirectorsAndOfficersLiability,
			   X.n.value('(VaultUninsuredUnderinsuredMotoristLiability)[1]', 'varchar(250)') AS UninsuredUnderinsuredMotoristLiability
			
		   FROM ##Vault_Message t
        CROSS APPLY t.data.nodes('/EDW_Feed/CDXFTransactionSet/CDXFTransaction/CDXFPolicyTransaction/CDXFPolicyTransactionPolicy/PolicyPersonal/PolicyPPU') AS X(n)
    

	 

    WHERE t.Type = 'Vault EDW PolicyTrx''s - Cron'
           
           AND t.FileId = @FileId
          AND PickupDate IS NULL
			 )PEL


			 
INSERT INTO  Vault.AdditionalFields(FileId,   TransactionId,UninsuredUnderinsuredLiability,EmploymentPracticesLiability,DirectorsAndOfficersLiability,UninsuredUnderinsuredMotoristLiability,ExcessLiabilityCoverage,GenericInstanceNumber,Inserted_Date,Row_Status)
SELECT @FileId,Lux.TransactionID,UninsuredUnderinsuredLiability,EmploymentPracticesLiability,DirectorsAndOfficersLiability,UninsuredUnderinsuredMotoristLiability,ExcessLiabilityCoverage ,1,GETDATE(),'processed' FROM
#vltAdditionalPEL Lux INNER JOIN (SELECT TransactionID,FileId FROM Vault.Coveragetrx WHERE Row_Status ='processed' GROUP BY TransactionID,FileId) ctrx ON ctrx.TransactionID = Lux.TransactionID AND ctrx.FileId =   @FileId
 

 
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





